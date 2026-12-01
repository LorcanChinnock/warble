import AppKit
import SwiftUI

extension NSView {
    convenience init(hosting rootView: some View) {
        self.init()
        let hosting = NSHostingView(rootView: rootView)
        hosting.sizingOptions = []
        hosting.autoresizingMask = [.width, .height]
        addSubview(hosting)
    }

    static func fittingHeight(of rootView: some View, width: CGFloat) -> CGFloat {
        let hosting = NSHostingView(rootView: rootView.frame(width: width))
        return hosting.fittingSize.height.rounded(.up)
    }
}
