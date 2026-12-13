import SwiftUI

struct EdgedSwitch: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        LabeledContent {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
                .modifier(OnColour())
                .overlay { OffEdge(shape: Capsule(), isOn: configuration.isOn) }
        } label: {
            configuration.label
                .accessibilityHidden(true)
        }
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

struct EdgedCheckbox: ToggleStyle {
    private static let radius: CGFloat = 5

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .labelsHidden()
                .toggleStyle(.checkbox)
                .overlay { OffEdge(shape: RoundedRectangle(cornerRadius: Self.radius, style: .continuous), isOn: configuration.isOn) }
            configuration.label
                .accessibilityHidden(true)
                .onTapGesture { configuration.isOn.toggle() }
        }
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(.checkbox)
        }
    }
}

private struct OnColour: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.tint(colorScheme == .light ? Color.warbleGold : Color.warbleYellow)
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
