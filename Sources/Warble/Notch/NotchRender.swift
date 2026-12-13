import AppKit
import WarbleCore

struct NotchRender: Equatable {
    var state: NotchState
    var isPlaying: Bool
    var cardSize: CardSize
    var showsTitle: Bool
    var ignoresMouseEvents: Bool
    var hasKeyboard: Bool

    init?(_ app: AppState, display: String) {
        guard let surface = app.surfaces[display], let state = app.notchState(display) else { return nil }
        self.state = state
        isPlaying = app.showsPlayback
        cardSize = app.cardSize
        showsTitle = app.titleInNotch(display)
        ignoresMouseEvents = surface.isFullScreen
        hasKeyboard = app.keyboardDisplay == display
    }
}
