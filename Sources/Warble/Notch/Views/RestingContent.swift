import AppKit
import Carbon.HIToolbox
import SwiftUI
import WarbleCore

struct RestingContent: View {
    let playback: PlaybackState?
    let artwork: NSImage?
    let notch: CGRect
    let model: NotchModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        let wing = NotchLayout.wing(notch: notch)
        let art = wing - 2 * NotchLayout.inset(notch: notch)
        let isIn = appeared && model.state == .resting
        HStack(spacing: 0) {
            Group {
                if let playback {
                    Artwork(image: artwork, radius: art / 4, symbolSize: art / 2)
                        .frame(width: art, height: art)
                        .scaleEffect(isIn || reduceMotion ? 1 : NotchMotion.artScale)
                        .animation(isIn ? Native.artIn : Native.contentOut, value: isIn)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(nowPlaying(playback))
                        .accessibilityAddTraits(.isStaticText)
                        .accessibilityValue(playback.isPlaying ? Text("Playing") : Text("Paused"))
                        .accessibilityAction(named: Text("Open the Notch"), model.openWithKeyboard)
                }
            }
            .frame(width: wing)
            if model.showsTitle, let playback {
                VirtualTitle(playback: playback, notch: notch, face: model.player.notchFont, tint: model.player.tint)
            } else {
                Spacer(minLength: 0)
            }
            Group {
                if let playback {
                    PlayStateBars(isPlaying: playback.isPlaying, isShown: isIn, reduceMotion: reduceMotion, colour: model.player.tint ?? .white)
                        .frame(width: min(18, art), height: art * 0.6)
                        .accessibilityHidden(true)
                }
            }
            .frame(width: wing)
        }
        .frame(height: notch.height)
        .onAppear { appeared = true }
    }
}
