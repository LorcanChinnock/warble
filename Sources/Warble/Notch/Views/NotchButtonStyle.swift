import AppKit
import Carbon.HIToolbox
import SwiftUI
import WarbleCore
import WarbleModel

struct NotchButtonStyle: PrimitiveButtonStyle {
    var pressNudge: CGFloat?

    func makeBody(configuration: Configuration) -> some View {
        Button(action: configuration.trigger) { configuration.label }
            .buttonStyle(PressFeedback(nudge: pressNudge))
            .modifier(TabFocus())
            .pressedByKeyboard(configuration.trigger)
    }
}

private struct TabFocus: ViewModifier {
    @Environment(\.notchHasKeyboard) private var hasKeyboard
    @FocusState private var isFocused: Bool

    func body(content: Content) -> some View {
        if hasKeyboard {
            outlined(content)
        } else {
            content
        }
    }

    private func outlined(_ content: Content) -> some View {
        content
            .focusable(false)
            .overlay {
                RoundedRectangle(cornerRadius: NotchFocus.radius, style: .continuous)
                    .strokeBorder(.white, lineWidth: NotchFocus.width)
                    .opacity(isFocused ? 1 : 0)
                    .allowsHitTesting(false)
            }
            .focusable(interactions: .edit)
            .focused($isFocused)
            .focusEffectDisabled()
    }
}

extension EnvironmentValues {
    @Entry var notchHasKeyboard = false
}

enum NotchFocus {
    static let radius: CGFloat = 8
    static let width: CGFloat = 2
}

private struct PressFeedback: ButtonStyle {
    let nudge: CGFloat?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && nudge != nil
        configuration.label
            .scaleEffect(pressed && !reduceMotion ? NotchMotion.pressScale : 1)
            .offset(x: pressed && !reduceMotion ? nudge ?? 0 : 0)
            .opacity(pressed && reduceMotion ? 0.7 : 1)
            .animation(pressed ? Native.pressDown : (reduceMotion ? Native.fade : Native.pressRelease), value: pressed)
    }
}

extension PrimitiveButtonStyle where Self == NotchButtonStyle {
    static var notch: NotchButtonStyle { NotchButtonStyle(pressNudge: nil) }
    static func notchPress(nudge: CGFloat = 0) -> NotchButtonStyle { NotchButtonStyle(pressNudge: nudge) }
}

extension View {
    func pressedByKeyboard(_ action: @escaping () -> Void) -> some View {
        onKeyPress(keys: [.space, .return]) { _ in
            action()
            return .handled
        }
    }
}

private struct HoverWash<S: Shape>: ViewModifier {
    let shape: S
    @State private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay { shape.fill(.white.opacity(hovering ? 0.14 : 0)).allowsHitTesting(false) }
            .onHover { inside in
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.12)) { hovering = inside }
            }
    }
}

extension View {
    func hoverWash<S: Shape>(_ shape: S) -> some View {
        modifier(HoverWash(shape: shape))
    }
}
