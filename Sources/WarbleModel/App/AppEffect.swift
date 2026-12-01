import Foundation

public enum AppEffect: Equatable, Sendable {
    case watchClicksOutside(Bool)
    case takeEscape(Bool)
    case followVolume(Bool)
    case send(PlaybackCommand)
    case openApp(bundleIdentifier: String, title: String)
    case openArtist(bundleIdentifier: String, title: String)
    case setVolume(Double)
    case setMuted(Bool)
    case haptic
    case selectOutput(UInt32)
    case readFavourite(Favourite.Ask)
    case setFavourite(Bool, Favourite.Ask)
}
