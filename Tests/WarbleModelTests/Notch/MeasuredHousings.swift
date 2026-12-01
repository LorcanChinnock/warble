#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation
import Testing

struct MeasuredScale: Sendable, CustomTestStringConvertible {
    var screen: CGSize
    var safeAreaTop: CGFloat
    var leftAreaMaxX: CGFloat
    var rightAreaMinX: CGFloat
    var panelPixels: CGFloat

    var testDescription: String { "\(Int(screen.width)) × \(Int(screen.height))" }

    var pixelsPerPoint: CGFloat { panelPixels / screen.width }

    var leftArea: CGRect {
        CGRect(x: 0, y: screen.height - safeAreaTop, width: leftAreaMaxX, height: safeAreaTop)
    }

    var rightArea: CGRect {
        CGRect(x: rightAreaMinX, y: screen.height - safeAreaTop, width: screen.width - rightAreaMinX, height: safeAreaTop)
    }
}

let fifteenInchAir: [MeasuredScale] = [
    MeasuredScale(screen: CGSize(width: 1024, height: 663), safeAreaTop: 20, leftAreaMaxX: 456.5, rightAreaMinX: 567.5, panelPixels: 2880),
    MeasuredScale(screen: CGSize(width: 1280, height: 828), safeAreaTop: 25, leftAreaMaxX: 570.5, rightAreaMinX: 709.5, panelPixels: 2880),
    MeasuredScale(screen: CGSize(width: 1440, height: 932), safeAreaTop: 28, leftAreaMaxX: 642, rightAreaMinX: 798, panelPixels: 2880),
    MeasuredScale(screen: CGSize(width: 1710, height: 1107), safeAreaTop: 33.5, leftAreaMaxX: 762.5, rightAreaMinX: 947.5, panelPixels: 2880),
    MeasuredScale(screen: CGSize(width: 1920, height: 1243), safeAreaTop: 37.5, leftAreaMaxX: 856, rightAreaMinX: 1064, panelPixels: 2880),
]
