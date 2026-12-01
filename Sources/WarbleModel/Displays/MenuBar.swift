#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

public enum MenuBar {
    public static func height(screenFrame: CGRect, visibleFrame: CGRect, safeAreaTop: CGFloat) -> CGFloat {
        max(screenFrame.maxY - visibleFrame.maxY, safeAreaTop)
    }

    public static func frameBelow(screenFrame: CGRect, height: CGFloat) -> CGRect {
        CGRect(x: screenFrame.minX, y: screenFrame.minY, width: screenFrame.width, height: screenFrame.height - height)
    }

    public static func notch(safeAreaTop: CGFloat, leftArea: CGRect?, rightArea: CGRect?) -> CGRect? {
        guard safeAreaTop > 0, let leftArea, let rightArea, rightArea.minX > leftArea.maxX else {
            return nil
        }
        return CGRect(x: leftArea.maxX, y: leftArea.maxY - safeAreaTop, width: rightArea.minX - leftArea.maxX, height: safeAreaTop)
    }
}
