import Foundation

public enum AppAction: Equatable, Sendable {
    case playbackReported(PlaybackState?)
    case housingsChanged([NotchHousing])
    case fullScreenChanged(Set<String>)
    case pointer(display: String, inside: Bool)
    case hover(display: String, HoverEvent)
    case openWithKeyboard(pointerOn: String?)
    case menu(display: String, open: Bool)
    case dismiss(except: String?)
    case command(PlaybackCommand)
    case resumeLast
    case openApp
    case notchClicked
    case openArtist
    case setVolume(Double)
    case toggleMute
    case scrolled(delta: Double, precise: Bool, inverted: Bool, volume: Double?, isMuted: Bool)
    case scrubbed(by: TimeInterval)
    case flicked(next: Bool)
    case volumeRead(Double?, isMuted: Bool)
    case selectOutput(UInt32)
    case outputsRead([AudioOutput], current: UInt32?)
    case virtualTitleChanged(Bool)
    case virtualVisibilityChanged(VirtualNotchVisibility)
    case pauseDelayChanged(PauseDelay)
    case cardSizeChanged(CardSize)
    case fontChanged(NotchFont)
    case toggleFavourite
    case favouriteAnswered(Bool?, Favourite.Ask)
    case tick
}

extension AppAction {
    public var isPlayPause: Bool {
        switch self {
        case .command(.togglePlayPause), .command(.play), .command(.pause): true
        default: false
        }
    }
}
