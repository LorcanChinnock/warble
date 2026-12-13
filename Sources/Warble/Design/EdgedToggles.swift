import SwiftUI

struct AccentToggle: View {
    let title: Text
    var detail: Text?
    @Binding var isOn: Bool

    var body: some View {
        LabeledContent {
            Toggle(isOn: $isOn) { title }
                .accentSwitch(isOn: $isOn)
                .described(title, detail)
        } label: {
            title
            detail
        }
    }
}

struct EdgedCheckbox: View {
    let title: Text
    @Binding var isOn: Bool
    private static let radius: CGFloat = 5

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Toggle(isOn: $isOn) { title }
                .labelsHidden()
                .toggleStyle(.checkbox)
                .overlay { OffEdge(shape: RoundedRectangle(cornerRadius: Self.radius, style: .continuous), isOn: isOn) }
            title
                .accessibilityHidden(true)
                .onTapGesture { isOn.toggle() }
        }
    }
}

extension View {
    func accentSwitch(isOn: Binding<Bool>) -> some View {
        modifier(AccentSwitch(isOn: isOn))
    }
}

private struct AccentSwitch: ViewModifier {
    @Binding var isOn: Bool
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        let pressed = !isOn
        content
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.mini)
            .tint(colorScheme == .light ? Color.warbleGold : Color.warbleYellow)
            .overlay { OffEdge(shape: Capsule(), isOn: isOn) }
            .accessibilityAction {
                if isEnabled { isOn = pressed }
            }
    }
}

private struct OffEdge<S: InsettableShape>: View {
    let shape: S
    let isOn: Bool
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        shape
            .strokeBorder(Color.primary.opacity(isEnabled ? 0.5 : 0.25), lineWidth: 1)
            .opacity(isOn ? 0 : 1)
            .animation(Native.fade, value: isOn)
            .allowsHitTesting(false)
    }
}
