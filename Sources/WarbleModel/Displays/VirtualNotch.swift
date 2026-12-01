#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

public struct NotchDisplay: Equatable, Sendable {
    public var id: String
    public var frame: CGRect
    public var menuBarHeight: CGFloat
    public var notch: CGRect?
    public var cutout: CGRect?
    public var isMain: Bool

    public init(id: String, frame: CGRect, menuBarHeight: CGFloat, notch: CGRect?, cutout: CGRect? = nil, isMain: Bool) {
        self.id = id
        self.frame = frame
        self.menuBarHeight = menuBarHeight
        self.notch = notch
        self.cutout = cutout
        self.isMain = isMain
    }
}

public enum HousingShape: Sendable {
    case notch
    case pill
}

public struct NotchHousing: Equatable, Sendable {
    public var display: String
    public var frame: CGRect
    public var isVirtual: Bool
    public var shape: HousingShape

    public init(display: String, frame: CGRect, isVirtual: Bool, shape: HousingShape = .notch) {
        self.display = display
        self.frame = frame
        self.isVirtual = isVirtual
        self.shape = shape
    }
}

public enum VirtualNotchVisibility: String, CaseIterable, Sendable {
    case whenPlaying
    case always
    case off

    public static let standard = VirtualNotchVisibility.whenPlaying
}

public enum VirtualNotch {
    public static let width: CGFloat = 160
    public static let fallbackHeight: CGFloat = 24

    public static func previewCutout(in frame: CGRect) -> CGRect {
        let size = CGSize(width: 126, height: 30)
        return CGRect(x: (frame.midX - size.width / 2).rounded(), y: frame.maxY - 6 - size.height, width: size.width, height: size.height)
    }

    public static func housing(in frame: CGRect, menuBarHeight: CGFloat) -> CGRect {
        let height = menuBarHeight > 0 ? menuBarHeight : fallbackHeight
        return CGRect(x: (frame.midX - width / 2).rounded(), y: frame.maxY - height, width: width, height: height)
    }

    public static func housings(_ displays: [NotchDisplay]) -> [NotchHousing] {
        displays.compactMap { display in
            if let notch = display.notch {
                return NotchHousing(display: display.id, frame: notch, isVirtual: false)
            }
            if let cutout = display.cutout {
                return NotchHousing(display: display.id, frame: cutout, isVirtual: false, shape: .pill)
            }
            guard display.isMain else { return nil }
            return NotchHousing(display: display.id, frame: housing(in: display.frame, menuBarHeight: display.menuBarHeight), isVirtual: true)
        }
    }
}
