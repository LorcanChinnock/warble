import Foundation

public enum NotchKey: Sendable {
    case space
    case left
    case right
    case up
    case down

    public static let seekStep: TimeInterval = 10
    public static let volumeStep = 1.0 / 16

    public func action(volume: Double?, isMuted: Bool) -> AppAction? {
        switch self {
        case .space: .command(.togglePlayPause)
        case .left: .scrubbed(by: -Self.seekStep)
        case .right: .scrubbed(by: Self.seekStep)
        case .up: Self.change(volume, isMuted: isMuted, by: Self.volumeStep)
        case .down: Self.change(volume, isMuted: isMuted, by: -Self.volumeStep)
        }
    }

    private static func change(_ volume: Double?, isMuted: Bool, by step: Double) -> AppAction? {
        volume.map { .setVolume(min(max((isMuted ? 0 : $0) + step, 0), 1)) }
    }
}
