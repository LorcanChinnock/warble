import Foundation

public struct PlaybackState: Equatable, Sendable {
    public var bundleIdentifier: String
    public var title: String
    public var artist: String?
    public var album: String?
    public var duration: TimeInterval?
    public var elapsed: TimeInterval
    public var elapsedTimestamp: Date
    public var rate: Double
    public var artwork: Data?
    public var shuffle: ShuffleMode?
    public var repeatMode: RepeatMode?

    public init(
        bundleIdentifier: String,
        title: String,
        artist: String? = nil,
        album: String? = nil,
        duration: TimeInterval? = nil,
        elapsed: TimeInterval = 0,
        elapsedTimestamp: Date,
        rate: Double = 0,
        artwork: Data? = nil,
        shuffle: ShuffleMode? = nil,
        repeatMode: RepeatMode? = nil
    ) {
        self.bundleIdentifier = bundleIdentifier
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
        self.elapsed = elapsed
        self.elapsedTimestamp = elapsedTimestamp
        self.rate = rate
        self.artwork = artwork
        self.shuffle = shuffle
        self.repeatMode = repeatMode
    }

    public var isPlaying: Bool { rate != 0 }

    public static func positionLabel(_ seconds: TimeInterval) -> String {
        let total = Int(max(seconds, 0).rounded(.down))
        let (hours, minutes, rest) = (total / 3600, total / 60 % 60, total % 60)
        let twoDigits = { (value: Int) in value < 10 ? "0\(value)" : "\(value)" }
        return hours > 0 ? "\(hours):\(twoDigits(minutes)):\(twoDigits(rest))" : "\(minutes):\(twoDigits(rest))"
    }

    public func elapsed(at date: Date) -> TimeInterval {
        clamped(elapsed + rate * date.timeIntervalSince(elapsedTimestamp))
    }

    public func seeked(to position: TimeInterval, at date: Date) -> PlaybackState {
        var state = self
        state.elapsed = clamped(position)
        state.elapsedTimestamp = date
        return state
    }

    public func playing(_ isPlaying: Bool, at date: Date) -> PlaybackState {
        guard isPlaying != self.isPlaying else { return self }
        var state = seeked(to: elapsed(at: date), at: date)
        state.rate = isPlaying ? 1 : 0
        return state
    }

    private func clamped(_ position: TimeInterval) -> TimeInterval {
        min(max(position, 0), duration ?? .infinity)
    }
}

public enum ShuffleMode: String, CaseIterable, Sendable {
    case off, albums, songs

    public var next: ShuffleMode {
        self == .off ? .songs : .off
    }
}

public enum RepeatMode: String, CaseIterable, Sendable {
    case off, one, all

    public var next: RepeatMode {
        switch self {
        case .off: .all
        case .all: .one
        case .one: .off
        }
    }
}
