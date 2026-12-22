import AppKit
import MediaPlayer

let songList = CommandLine.arguments.firstIndex(of: "--songs").map { CommandLine.arguments[$0 + 1] }
let songs = try songList.map(Track.load) ?? Track.all

@MainActor
final class Player {
    private let tracks: [Track]
    private let previousRestarts: Bool
    private var index = 0
    private var position: TimeInterval = 0
    private var playing = true
    private var startedAt = Date()
    private var artwork: [MPMediaItemArtwork]

    init(tracks: [Track], previousRestarts: Bool) {
        self.tracks = tracks
        self.previousRestarts = previousRestarts
        artwork = tracks.map(Player.makeArtwork)
    }

    private nonisolated static func makeArtwork(_ track: Track) -> MPMediaItemArtwork {
        let image = track.artwork()
        return MPMediaItemArtwork(boundsSize: image.size) { _ in image }
    }

    func start(paused: Bool, track: Int) {
        index = min(max(track, 0), tracks.count - 1)
        playing = !paused
        publish()
        let commands = MPRemoteCommandCenter.shared()
        commands.playCommand.addTarget { _ in Player.run { $0.playing = true } }
        commands.pauseCommand.addTarget { _ in Player.run { $0.playing = false } }
        commands.togglePlayPauseCommand.addTarget { _ in Player.run { $0.playing.toggle() } }
        commands.nextTrackCommand.addTarget { _ in Player.run { $0.move(1) } }
        commands.previousTrackCommand.addTarget { _ in Player.run { $0.previous() } }
        commands.changePlaybackPositionCommand.addTarget { event in
            let time = (event as? MPChangePlaybackPositionCommandEvent)?.positionTime ?? 0
            return Player.run { $0.position = time }
        }
    }

    static let shared = Player(tracks: songs, previousRestarts: songList != nil)

    private nonisolated static func run(_ change: @MainActor (Player) -> Void) -> MPRemoteCommandHandlerStatus {
        MainActor.assumeIsolated {
            shared.settle()
            change(shared)
            shared.publish()
        }
        return .success
    }

    private func settle() {
        if playing { position += Date().timeIntervalSince(startedAt) }
        startedAt = Date()
    }

    private func previous() {
        if previousRestarts { position = 0 } else { move(-1) }
    }

    private func move(_ step: Int) {
        index = (index + step + tracks.count) % tracks.count
        position = 0
    }

    private func publish() {
        startedAt = Date()
        let track = tracks[index]
        let center = MPNowPlayingInfoCenter.default()
        center.nowPlayingInfo = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyAlbumTitle: track.album,
            MPMediaItemPropertyPlaybackDuration: track.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: position,
            MPNowPlayingInfoPropertyPlaybackRate: playing ? 1.0 : 0.0,
            MPMediaItemPropertyArtwork: artwork[index],
        ]
        center.playbackState = playing ? .playing : .paused
    }
}

let arguments = CommandLine.arguments
let track = arguments.firstIndex(of: "--track").flatMap { Int(arguments[$0 + 1]) } ?? 1
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
Player.shared.start(paused: arguments.contains("--paused"), track: track - 1)
app.run()
