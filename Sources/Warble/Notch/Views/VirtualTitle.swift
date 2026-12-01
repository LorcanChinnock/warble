import AppKit
import SwiftUI
import WarbleCore
import WarbleModel

struct VirtualTitle: View {
    let playback: PlaybackState
    let notch: CGRect
    var face = NotchFont.system
    var tint: NSColor?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let margin: CGFloat = 8
    private static let fade: CGFloat = 14

    var body: some View {
        let font = Native.titleFont(face, size: min(13, max(11, notch.height * 0.46)), weight: .medium)
        let width = notch.width - 2 * Self.margin
        let line = TrackTitle.line(title: playback.title, artist: playback.artist, width: width) {
            ($0 as NSString).size(withAttributes: [.font: font]).width
        }
        if case .faded(let title) = line, TitleScroll.scrolls(line, isPlaying: playback.isPlaying, reduceMotion: reduceMotion) {
            ScrollingTitle(title: title, font: font, width: width, height: notch.height, color: tint ?? .white)
                .padding(.horizontal, Self.margin)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        } else {
            still(line, font: font, width: width)
        }
    }

    private func still(_ line: TrackTitle.Line, font: NSFont, width: CGFloat) -> some View {
        let titleStyle = playback.isPlaying ? AnyShapeStyle(tint.map(Color.init(nsColor:)) ?? .white) : AnyShapeStyle(Native.secondary)
        return Group {
            switch line {
            case .titleAndArtist(let title, let artist):
                Text(verbatim: title).foregroundStyle(titleStyle) + Text(verbatim: "  ") + Text(verbatim: artist).foregroundStyle(Native.secondary)
            case .title(let title), .faded(let title):
                Text(verbatim: title).foregroundStyle(titleStyle)
            }
        }
        .font(Font(font))
        .lineLimit(1)
        .fixedSize()
        .frame(width: width, alignment: line.isCut ? .leading : .center)
        .mask(alignment: .leading) { fadeMask(fades: line.isCut, width: width) }
        .frame(height: notch.height)
        .padding(.horizontal, Self.margin)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func fadeMask(fades: Bool, width: CGFloat) -> some View {
        LinearGradient(
            stops: [
                .init(color: .black, location: fades ? max(0, 1 - Self.fade / max(width, 1)) : 1),
                .init(color: fades ? .clear : .black, location: 1),
            ],
            startPoint: .leading, endPoint: .trailing
        )
        .frame(width: width)
    }
}
