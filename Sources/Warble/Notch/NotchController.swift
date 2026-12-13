import AppKit
import os
import SwiftUI
import WarbleCore

private let log = Logger.warble("notch")

@MainActor
final class NotchController {
    var playback: PlaybackState? { store.state.playback }

    private let environment: AppEnvironment
    private var store: Store { environment.store }
    private var player: PlayerModel { environment.player }
    private var volume: SystemVolume { environment.volume }
    private var gesture = ScrollGesture()
    private var heldVolume = HeldVolume()
    private var surfaces: [String: NotchSurface] = [:]
    private var layingOut = false
    private let keyboard = NotchKeyboard()
    private var observers: [NSObjectProtocol] = []

    init(environment: AppEnvironment) {
        self.environment = environment
        let store = environment.store
        player.notchFont = store.state.notchFont
        store.onChange = { [weak self] old, new, action in self?.stateChanged(from: old, to: new, by: action) }
        environment.displays.onChange = { [weak self] in self?.layOut() }
        observers.append(NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.readFullScreen() }
        })
        layOut()
    }

    private func readFullScreen() {
        let displays = FullScreenSpaces.displays()
        if displays != store.state.fullScreen {
            log.notice("Full screen on \(displays.count, privacy: .public) displays")
            store.dispatch(.fullScreenChanged(displays))
        }
    }

    private func layOut() {
        let housings = environment.displays.housings
        let kept = Set(housings.map(\.display))
        for (display, surface) in surfaces where !kept.contains(display) {
            keyboard.release(heldBy: surface.panel)
            surface.remove()
            surfaces[display] = nil
        }
        for housing in housings {
            let surface = surfaces[housing.display] ?? makeSurface(housing)
            surfaces[housing.display] = surface
            surface.housing = housing.frame
            surface.shape = housing.shape
            surface.replace()
        }
        layingOut = true
        store.dispatch(.housingsChanged(housings))
        readFullScreen()
        layingOut = false
        log.notice("Notches over \(housings.map { NSStringFromRect($0.frame) }.joined(separator: ", "), privacy: .public)")
    }

    private func makeSurface(_ housing: NotchHousing) -> NotchSurface {
        let store = store
        let surface = NotchSurface(
            display: housing.display, housing: housing.frame, player: player,
            dispatch: { [weak store] in store?.dispatch($0) }
        ) { [weak self] in self?.scroll($0) }
        surface.panel.onKey = { [weak store] key in
            guard let store, let action = key.action(volume: store.state.volume, isMuted: store.state.isMuted) else { return }
            store.dispatch(action)
        }
        surface.makeMenu = { [weak self] in
            guard let self else { return nil }
            let state = self.store.state
            let shown = state.showsPlayback ? state.playback : nil
            return NotchMenu.make(
                source: self.playback?.bundleIdentifier,
                copyText: shown.flatMap { TrackTitle.copyText(title: $0.title, artist: $0.artist) },
                updater: self.environment.updater, settingsWindow: self.environment.settingsWindow
            ) { [weak self] in
                self?.store.dispatch(.openApp)
            }
        }
        return surface
    }

    private func stateChanged(from old: AppState, to new: AppState, by action: AppAction) {
        if new.playback != old.playback {
            player.playback = new.playback
        }
        if new.lastPlayed != old.lastPlayed {
            player.lastPlayed = new.lastPlayed
        }
        if new.notchFont != old.notchFont {
            player.notchFont = new.notchFont
        }
        if new.volume != old.volume || new.isMuted != old.isMuted {
            player.volume = new.volume
            player.isMuted = new.isMuted
        }
        if new.outputs != old.outputs || new.currentOutput != old.currentOutput {
            player.outputs = new.outputs
            player.currentOutput = new.currentOutput
        }
        if new.favourite != old.favourite {
            player.favourite = new.favourite
        }
        if new.outputSwitch != old.outputSwitch || new.outputs != old.outputs {
            player.keptOutput = new.keptOutputName
        }
        if action.isPlayPause, old.hideAt == nil, old.playback != nil {
            let input = Perf.input
            Perf.untilNextFrame("Play/pause", on: NSApp.currentEvent?.window?.screen ?? NSScreen.main, cause: input?.cause ?? "shortcut", since: input?.timestamp)
        }
        if new.showsPlayback != old.showsPlayback {
            player.showsPlayback = new.showsPlayback
            log.notice("Playback \(new.showsPlayback ? "shown" : "idle", privacy: .public)")
        }
        if new.keyboardDisplay == nil {
            keyboard.release()
        }
        for (display, surface) in surfaces {
            surface.render(new, animated: !layingOut)
            guard old.notchState(display) != .expanded, new.notchState(display) == .expanded else { continue }
            switch action {
            case .tick:
                let due = store.tickDeadline.map { ProcessInfo.processInfo.systemUptime + $0.timeIntervalSinceNow }
                surface.measureExpand(cause: "hover", since: due)
            default:
                break
            }
        }
        if new.keyboardDisplay != old.keyboardDisplay, let panel = new.keyboardDisplay.flatMap({ surfaces[$0]?.panel }) {
            keyboard.move(to: panel)
        }
    }

    func openWithKeyboard() {
        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) }
        let display = surfaces.first { _, surface in screen.map { $0.frame.intersects(surface.housing) } ?? false }?.key
        store.dispatch(.openWithKeyboard(pointerOn: display))
    }

    private func scroll(_ event: NSEvent) {
        let phase = ScrollGesture.Phase(
            coasting: !event.momentumPhase.isEmpty, began: event.phase.contains(.began),
            endedOrCancelled: event.phase.contains(.ended) || event.phase.contains(.cancelled)
        )
        let inverted = event.isDirectionInvertedFromDevice
        let precise = event.hasPreciseScrollingDeltas
        switch gesture.handle(dx: event.scrollingDeltaX, dy: event.scrollingDeltaY, precise: precise, inverted: inverted, phase: phase, at: event.timestamp) {
        case .volume(let delta)?:
            let isMuted = volume.isMuted
            let current = heldVolume.start(delta: delta, device: { volume.volume }, isMuted: isMuted, precise: precise, inverted: inverted, at: event.timestamp)
            store.dispatch(.scrolled(delta: delta, precise: precise, inverted: inverted, volume: current, isMuted: isMuted))
        case .scrub(let seconds)?:
            store.dispatch(.scrubbed(by: seconds))
        case .skip(let next)?:
            store.dispatch(.flicked(next: next))
        default:
            break
        }
    }
}
