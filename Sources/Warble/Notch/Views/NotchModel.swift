import AppKit
import Carbon.HIToolbox
import SwiftUI
import WarbleCore

@MainActor
@Observable
final class NotchModel {
    var state = NotchState.hidden
    var notch = CGRect.zero
    var shape = HousingShape.notch
    let player: PlayerModel
    var isPlaying = false
    var showsTitle = false
    var cardSize = CardSize.standard
    var hasKeyboard = false
    @ObservationIgnored var openWithKeyboard: () -> Void = {}
    @ObservationIgnored var onMenu: (Bool) -> Void = { _ in }

    init(player: PlayerModel) {
        self.player = player
    }

    func size(_ state: NotchState) -> CGSize {
        NotchLayout.frame(state, notch: notch, cardSize: cardSize)?.size ?? notch.size
    }
}
