import Foundation

public enum IdleEvent: Sendable {
    case playback(PlaybackState?)
    case hoverStarted
    case hoverEnded
}

public enum PauseDelay: String, CaseIterable, Sendable {
    case tenSeconds
    case oneMinute
    case always

    public static let standard = PauseDelay.always

    public var seconds: TimeInterval? {
        switch self {
        case .tenSeconds: 10
        case .oneMinute: 60
        case .always: nil
        }
    }
}

public struct IdleAfterPause: Equatable, Sendable {
    public static let delay: TimeInterval = PauseDelay.tenSeconds.seconds ?? 10

    public var pauseDelay = PauseDelay.standard

    public private(set) var isIdle = true
    public var deadline: Date? {
        guard !isIdle, !held, let seconds = pauseDelay.seconds else { return nil }
        return countdownFrom.map { $0 + seconds }
    }

    private var track: Track?
    private var playing = false
    private var held = false
    private var countdownFrom: Date?

    public init() {}

    public mutating func handle(_ event: IdleEvent, at date: Date) {
        advance(to: date)
        switch event {
        case .playback(nil):
            isIdle = true
            track = nil
            playing = false
            countdownFrom = nil
        case .playback(let state?):
            let current = Track(state)
            let changed = current != track || state.isPlaying != playing
            track = current
            playing = state.isPlaying
            guard changed else { return }
            isIdle = false
            countdownFrom = playing ? nil : date
        case .hoverStarted:
            held = true
        case .hoverEnded:
            guard held else { return }
            held = false
            if countdownFrom != nil { countdownFrom = date }
        }
    }

    public mutating func advance(to date: Date) {
        guard let due = deadline, due <= date else { return }
        isIdle = true
        countdownFrom = nil
    }

    private struct Track: Equatable, Sendable {
        var bundleIdentifier: String
        var title: String
        var artist: String?
        var album: String?

        init(_ state: PlaybackState) {
            bundleIdentifier = state.bundleIdentifier
            title = state.title
            artist = state.artist
            album = state.album
        }
    }
}
