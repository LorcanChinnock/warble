import SwiftUI
import WarbleModel

struct KeptOutputNote: View {
    let speaker: String
    private static let twoLines: CGFloat = 32
    private static let rowHeight: CGFloat = 24

    var body: some View {
        ViewThatFits(in: .vertical) {
            ForEach(Array(SpeakerName.shortenings(of: speaker).enumerated()), id: \.offset) { _, name in
                Text("macOS kept the sound on \(name). Switch in System Settings › Sound.")
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .font(.system(size: 10))
        .foregroundStyle(Native.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: Self.twoLines)
        .padding(.vertical, (Self.rowHeight - Self.twoLines) / 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("macOS kept the sound on \(speaker). Switch in System Settings › Sound."))
    }
}
