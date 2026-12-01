import AppKit
import WarbleModel

extension NSImage {
    static let menuBarIcon = menuBarIcon(dot: false)

    static let menuBarIconWithDot = menuBarIcon(dot: true)

    private static func menuBarIcon(dot: Bool) -> NSImage {
        let height: CGFloat = 16
        let bars = IconBars.rects(height: height)
        let dotRadius: CGFloat = 3, ring: CGFloat = 1.5
        let centre = CGPoint(x: bars.last!.maxX + 1.5, y: height - dotRadius)
        let width = dot ? centre.x + dotRadius : bars.last!.maxX
        let image = NSImage(size: CGSize(width: width, height: height), flipped: false) { _ in
            for bar in bars {
                NSBezierPath(roundedRect: bar, xRadius: bar.width / 2, yRadius: bar.width / 2).fill()
            }
            if dot {
                let context = NSGraphicsContext.current
                context?.compositingOperation = .clear
                NSBezierPath(ovalIn: circle(centre, dotRadius + ring)).fill()
                context?.compositingOperation = .sourceOver
                NSBezierPath(ovalIn: circle(centre, dotRadius)).fill()
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    static let updateDot: NSImage = {
        let size: CGFloat = 7
        let image = NSImage(size: CGSize(width: size, height: size), flipped: false) { rect in
            let path = NSBezierPath(ovalIn: rect)
            (NSColor(named: "Yellow") ?? .systemYellow).setFill()
            path.fill()
            if NSAppearance.currentDrawing().bestMatch(from: [.aqua, .darkAqua]) == .aqua {
                let edge = NSBezierPath(ovalIn: rect.insetBy(dx: 0.25, dy: 0.25))
                edge.lineWidth = 0.5
                NSColor.black.withAlphaComponent(0.28).setStroke()
                edge.stroke()
            }
            return true
        }
        image.accessibilityDescription = nil
        return image
    }()

    private static func circle(_ centre: CGPoint, _ radius: CGFloat) -> CGRect {
        CGRect(x: centre.x - radius, y: centre.y - radius, width: radius * 2, height: radius * 2)
    }
}
