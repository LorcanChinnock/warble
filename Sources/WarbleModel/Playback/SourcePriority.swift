import Foundation

public struct SourcePriority: Equatable, Sendable {
    public static let defaultIgnored: Set<String> = [
        "us.zoom.xos",
        "com.microsoft.teams2",
        "com.microsoft.teams",
        "com.apple.FaceTime",
    ]

    public var pinned: String?
    public var ignored: Set<String>

    private struct Source: Equatable, Sendable {
        var isPlaying: Bool
        var started: Date
        var stopped: Date
    }

    private var sources: [String: Source] = [:]

    public init(pinned: String? = nil, ignored: Set<String> = Self.defaultIgnored) {
        self.pinned = pinned
        self.ignored = ignored
    }

    public mutating func update(_ source: String, isPlaying: Bool, at date: Date) {
        guard var known = sources[source] else {
            sources[source] = Source(isPlaying: isPlaying, started: date, stopped: date)
            return
        }
        if isPlaying, !known.isPlaying {
            known.started = date
        } else if !isPlaying, known.isPlaying {
            known.stopped = date
        }
        known.isPlaying = isPlaying
        sources[source] = known
    }

    public mutating func remove(_ source: String) {
        sources[source] = nil
    }

    public var followed: String? {
        ranked.first
    }

    public var ranked: [String] {
        sources
            .filter { !ignored.contains($0.key) }
            .sorted { lhs, rhs in
                let (left, right) = (lhs.value, rhs.value)
                if (lhs.key == pinned) != (rhs.key == pinned) { return lhs.key == pinned }
                if left.isPlaying != right.isPlaying { return left.isPlaying }
                let (leftDate, rightDate) = left.isPlaying ? (left.started, right.started) : (left.stopped, right.stopped)
                return leftDate != rightDate ? leftDate > rightDate : lhs.key < rhs.key
            }
            .map(\.key)
    }
}
