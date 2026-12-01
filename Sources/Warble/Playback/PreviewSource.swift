import Foundation
import WarbleCore

@MainActor
final class PreviewSource: NowPlayingSource {
    let states: AsyncStream<PlaybackState?>
    private let continuation: AsyncStream<PlaybackState?>.Continuation
    private let current: () -> PlaybackState?
    private var track = 1

    init(current: @escaping () -> PlaybackState?) {
        (states, continuation) = AsyncStream.makeStream()
        self.current = current
        continuation.yield(PlaybackState(
            bundleIdentifier: "com.apple.Music",
            title: "Preview track with a title long enough to scroll",
            artist: "Preview artist",
            album: "Preview album",
            duration: 240,
            elapsed: 60,
            elapsedTimestamp: .now,
            rate: 1,
            shuffle: .off,
            repeatMode: .off
        ))
    }

    func send(_ command: PlaybackCommand) async {
        guard var playback = current() else { return }
        switch command {
        case .nextTrack: track += 1
        case .previousTrack: track = max(track - 1, 1)
        default: return
        }
        playback.title = "Preview track \(track) with a title long enough to scroll"
        continuation.yield(playback)
    }
}
