import Foundation

public enum PlaybackCommand: Equatable, Sendable {
    case play
    case pause
    case togglePlayPause
    case nextTrack
    case previousTrack
    case seek(to: TimeInterval)
    case setShuffle(ShuffleMode)
    case setRepeat(RepeatMode)
}

public protocol NowPlayingSource: Sendable {
    var states: AsyncStream<PlaybackState?> { get }

    func send(_ command: PlaybackCommand) async
}
