import SwiftUI

extension View {
    func yellowDefaultButton() -> some View {
        modifier(YellowDefaultButton())
    }
}

private struct YellowDefaultButton: ViewModifier {
    @Environment(\.controlActiveState) private var activeState

    func body(content: Content) -> some View {
        content
            .buttonStyle(.borderedProminent)
            .tint(Color.warbleYellow)
            .foregroundStyle(activeState == .key ? AnyShapeStyle(Color.black.opacity(0.85)) : AnyShapeStyle(.primary))
            .keyboardShortcut(.defaultAction)
    }
}
