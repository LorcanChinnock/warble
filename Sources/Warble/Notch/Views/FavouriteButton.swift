import AppKit
import SwiftUI
import WarbleModel

struct FavouriteButton: View {
    let isFavourite: Bool
    let tint: NSColor?
    let toggle: () -> Void

    static let size: CGFloat = 26

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scale = 1.0

    var body: some View {
        Button(action: toggle) {
            Image(systemName: isFavourite ? "heart.fill" : "heart")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(isFavourite ? AnyShapeStyle(tint.map(Color.init(nsColor:)) ?? .white) : AnyShapeStyle(Native.secondary))
                .scaleEffect(scale)
                .frame(width: Self.size, height: Self.size)
                .hoverWash(Circle())
                .contentShape(Rectangle())
        }
        .buttonStyle(.notch)
        .onChange(of: isFavourite) { _, liked in
            guard !reduceMotion else { return }
            if liked {
                withAnimation(Native.heartPop) { scale = NotchMotion.heartPopScale } completion: {
                    withAnimation(Native.heartSettle) { scale = 1 }
                }
            } else {
                withAnimation(Native.heartSettle) { scale = 1 }
            }
        }
        .accessibilityLabel(isFavourite ? Text("Remove from Favourites") : Text("Add to Favourites"))
    }
}

extension View {
    func favouriteAppears(reduceMotion: Bool) -> some View {
        transition(reduceMotion ? .opacity : .scale(scale: NotchMotion.heartAppearScale).combined(with: .opacity))
    }
}
