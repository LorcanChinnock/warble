import SwiftUI
import WarbleCore

func nowPlaying(_ playback: PlaybackState) -> Text {
    playback.artist.map { Text("Now playing: \(playback.title) by \($0)") } ?? Text("Now playing: \(playback.title)")
}
