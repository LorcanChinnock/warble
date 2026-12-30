import SwiftUI

extension View {
    func accentDefaultButton() -> some View {
        modifier(AccentDefaultButton())
    }
}

private struct AccentDefaultButton: ViewModifier {
    @Environment(\.controlActiveState) private var activeState

    func body(content: Content) -> some View {
        content
            .buttonStyle(.borderedProminent)
            .tint(Color.warbleViolet)
            .foregroundStyle(activeState == .key ? AnyShapeStyle(Color.white) : AnyShapeStyle(.primary))
            .keyboardShortcut(.defaultAction)
    }
}
