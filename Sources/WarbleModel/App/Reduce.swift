import Foundation

public func reduce(_ state: inout AppState, _ action: AppAction, now: Date) -> [AppEffect] {
    let old = state
    var effects: [AppEffect] = []
    switch action {
    case .playbackReported(let playback):
        if playback == nil, state.playback != nil {
            state.hideAt = now + AppState.hideDelay
        } else {
            show(playback, in: &state, at: now)
        }
    case .command(let command):
        if state.hideAt == nil, let current = state.playback {
            let guess = current.guessing(command, at: now)
            if guess != current {
                show(guess, in: &state, at: now)
            }
        }
        effects.append(.send(command))
    case .resumeLast:
        if !state.showsPlayback, state.lastPlayed != nil {
            effects.append(.send(.play))
        }
    case .openApp:
        if let playback = state.playback {
            effects.append(.openApp(bundleIdentifier: playback.bundleIdentifier, title: playback.title))
        }
    case .notchClicked:
        guard state.showsPlayback, let playback = state.playback else { break }
        effects.append(.openApp(bundleIdentifier: playback.bundleIdentifier, title: playback.title))
    case .openArtist:
        if let playback = state.playback {
            effects.append(.openArtist(bundleIdentifier: playback.bundleIdentifier, title: playback.title))
        }
    case .setVolume(let volume):
        effects.append(.setVolume(volume))
    case .toggleMute:
        state.isMuted.toggle()
        effects.append(.setMuted(state.isMuted))
    case .scrolled(let delta, let precise, let inverted, let volume, let isMuted):
        guard state.showsPlayback else { break }
        effects += VolumeScroll.effects(delta, precise: precise, inverted: inverted, volume: volume, isMuted: isMuted)
    case .scrubbed(let seconds):
        guard state.showsPlayback, state.hideAt == nil, let current = state.playback, current.duration != nil else { break }
        let moved = current.seeked(to: current.elapsed(at: now) + seconds, at: now)
        show(moved, in: &state, at: now)
        effects.append(.send(.seek(to: moved.elapsed)))
    case .flicked(let next):
        guard state.showsPlayback else { break }
        effects.append(.send(next ? .nextTrack : .previousTrack))
    case .volumeRead(let volume, let isMuted):
        state.volume = volume
        state.isMuted = isMuted
    case .selectOutput(let id):
        state.outputSwitch.select(id, from: state.currentOutput, at: now)
        effects.append(.selectOutput(id))
    case .outputsRead(let outputs, let current):
        state.outputs = outputs
        state.currentOutput = current
        let hadNote = state.outputSwitch.kept != nil
        state.outputSwitch.observe(current: current, at: now)
        if !hadNote, state.outputSwitch.kept != nil {
            state.notches.keepOpen(until: now + OutputSwitch.holdDuration, state.shared, at: now)
        }
    case .cardSizeChanged(let size):
        state.cardSize = size
    case .fontChanged(let font):
        state.notchFont = font
    case .pauseDelayChanged(let delay):
        state.idle.pauseDelay = delay
    case .toggleFavourite, .favouriteAnswered:
        effects += state.favourites.reduce(action, shared: state.shared, at: now)
    case .housingsChanged, .fullScreenChanged, .pointer, .hover, .openWithKeyboard, .menu, .dismiss, .virtualTitleChanged, .virtualVisibilityChanged:
        effects += state.notches.reduce(action, shared: state.shared, at: now)
    case .tick:
        if let hideAt = state.hideAt, hideAt <= now {
            show(nil, in: &state, at: now)
        }
        state.idle.advance(to: now)
        state.outputSwitch.advance(to: now)
        effects += state.notches.reduce(action, shared: state.shared, at: now)
    }
    effects += settle(&state, from: old, at: now)
    return effects
}

extension PlaybackState {
    func guessing(_ command: PlaybackCommand, at date: Date) -> PlaybackState {
        var guess = self
        switch command {
        case .play: guess = playing(true, at: date)
        case .pause: guess = playing(false, at: date)
        case .togglePlayPause: guess = playing(!isPlaying, at: date)
        case .seek(let position): guess = seeked(to: position, at: date)
        case .setShuffle(let mode): guess.shuffle = mode
        case .setRepeat(let mode): guess.repeatMode = mode
        case .nextTrack, .previousTrack: break
        }
        return guess
    }
}

private func show(_ playback: PlaybackState?, in state: inout AppState, at now: Date) {
    state.hideAt = nil
    state.playback = playback
    if let playback {
        if !playback.title.isEmpty { state.lastPlayed = playback }
    } else {
        state.lastPlayed = nil
    }
    state.idle.handle(.playback(playback), at: now)
}

private func settle(_ state: inout AppState, from old: AppState, at now: Date) -> [AppEffect] {
    let oldShared = old.shared
    var shared = state.shared
    for _ in 0..<4 {
        shared = state.shared
        state.notches.settle(from: old.notches, oldShared: oldShared, shared: shared)
        let hovering = state.notches.isHovered(shared)
        guard hovering != state.hovering else { break }
        state.hovering = hovering
        state.idle.handle(hovering ? .hoverStarted : .hoverEnded, at: now)
    }
    shared = state.shared
    return state.notches.follow(shared, at: now)
        + state.favourites.follow(shared, cardOpen: state.notches.showsCard(shared))
}
