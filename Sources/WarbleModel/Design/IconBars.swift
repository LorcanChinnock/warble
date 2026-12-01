#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

public enum IconBars {
    public static let rects: [CGRect] = {
        let width: CGFloat = 96, gap: CGFloat = 56, baseline: CGFloat = 250
        return [CGFloat(250), 380, 190].enumerated().map { index, height in
            CGRect(x: 512 - (width * 1.5 + gap) + CGFloat(index) * (width + gap), y: baseline, width: width, height: height)
        }
    }()

    public static let accent = 1

    public static func rects(height: CGFloat) -> [CGRect] {
        let scale = height / rects.map(\.height).max()!
        let width = max((rects[0].width * scale).rounded(), 1)
        let gap = max(((rects[1].minX - rects[0].maxX) * scale).rounded(), 1)
        return rects.enumerated().map { index, bar in
            CGRect(x: CGFloat(index) * (width + gap), y: 0, width: width, height: bar.height * scale)
        }
    }
}
