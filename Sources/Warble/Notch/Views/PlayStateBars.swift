import AppKit
import Carbon.HIToolbox
import SwiftUI
import WarbleCore
import WarbleModel

struct PlayStateBars: NSViewRepresentable {
    let isPlaying: Bool
    let isShown: Bool
    let reduceMotion: Bool
    var colour: NSColor = .white

    func makeNSView(context: Context) -> BarsView {
        BarsView()
    }

    func updateNSView(_ view: BarsView, context: Context) {
        view.tint(colour)
        view.show(isPlaying ? (reduceMotion ? .still : .moving) : .settled, shown: isShown, animated: !reduceMotion)
    }

    final class BarsView: NSView {
        enum Look { case settled, still, moving }

        private static let heights: [[CGFloat]] = [
            [0.4, 0.85, 0.5, 1, 0.45],
            [0.75, 0.4, 1, 0.55],
            [1, 0.5, 0.9, 0.35, 0.8, 0.6],
            [0.7, 1, 0.4, 0.85],
            [0.35, 0.7, 0.45, 0.95, 0.5],
        ]
        private static let settled: CGFloat = 2
        private static let barWidth: CGFloat = 2
        private static let rise = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.3, 1)
        private let bars = heights.map { _ in CALayer() }
        private var look = Look.settled
        private var shown = false
        private var drawn = false
        private var riseBegan: CFTimeInterval?

        init() {
            super.init(frame: .zero)
            wantsLayer = true
            for bar in bars {
                bar.backgroundColor = NSColor.white.cgColor
                bar.cornerRadius = Self.barWidth / 2
                bar.anchorPoint = CGPoint(x: 0.5, y: 0.5)
                layer?.addSublayer(bar)
            }
        }

        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        override func layout() {
            super.layout()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            let gap = (bounds.width - CGFloat(bars.count) * Self.barWidth) / CGFloat(bars.count - 1)
            for (index, bar) in bars.enumerated() {
                bar.position = CGPoint(x: CGFloat(index) * (Self.barWidth + gap) + Self.barWidth / 2, y: bounds.midY)
                bar.bounds.size = CGSize(width: Self.barWidth, height: height(of: index))
            }
            CATransaction.commit()
            animate()
        }

        func tint(_ colour: NSColor) {
            let cgColour = colour.cgColor
            guard bars.first?.backgroundColor != cgColour else { return }
            CATransaction.begin()
            CATransaction.setAnimationDuration(Native.glowChangeDuration)
            for bar in bars { bar.backgroundColor = cgColour }
            CATransaction.commit()
        }

        func show(_ look: Look, shown: Bool, animated: Bool) {
            defer { drawn = true }
            guard look != self.look || shown != self.shown else { return }
            let animated = animated && drawn
            let rises = shown && !self.shown
            let drops = !shown && self.shown
            self.look = look
            self.shown = shown
            riseBegan = rises && animated ? CACurrentMediaTime() : nil
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            for bar in bars {
                if let height = bar.presentation()?.bounds.height { bar.bounds.size.height = height }
                bar.removeAllAnimations()
            }
            CATransaction.commit()
            CATransaction.begin()
            if rises || (drops && !animated) {
                CATransaction.setDisableActions(true)
            } else if drops {
                CATransaction.setAnimationDuration(NotchMotion.barDrop)
                CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeIn))
            } else {
                CATransaction.setAnimationDuration(0.25)
            }
            for (index, bar) in bars.enumerated() {
                bar.bounds.size.height = height(of: index)
            }
            CATransaction.commit()
            animate()
        }

        private func height(of index: Int) -> CGFloat {
            guard shown else { return 0 }
            return switch look {
            case .settled, .moving: Self.settled
            case .still: Self.heights[index][0] * bounds.height
            }
        }

        private func animate() {
            guard shown, bounds.height > 0 else { return }
            let now = CACurrentMediaTime()
            if let riseBegan, riseBegan + NotchMotion.barsRisen(count: bars.count) <= now {
                self.riseBegan = nil
            }
            for (index, bar) in bars.enumerated() {
                let loop = Self.heights[index].map { max($0 * bounds.height, Self.settled) }
                var loopBegins: CFTimeInterval = 0
                if let riseBegan {
                    let begins = riseBegan + NotchMotion.barDelay(index)
                    let rise = CABasicAnimation(keyPath: "bounds.size.height")
                    rise.fromValue = 0
                    rise.toValue = look == .moving ? loop[0] : height(of: index)
                    rise.beginTime = begins
                    rise.duration = NotchMotion.barRise
                    rise.timingFunction = Self.rise
                    rise.fillMode = .both
                    rise.isRemovedOnCompletion = false
                    bar.add(rise, forKey: "rise")
                    loopBegins = begins + NotchMotion.barRise
                } else {
                    bar.removeAnimation(forKey: "rise")
                }
                guard look == .moving else { continue }
                let animation = CAKeyframeAnimation(keyPath: "bounds.size.height")
                animation.values = loop + [loop[0]]
                animation.calculationMode = .cubic
                animation.beginTime = loopBegins
                animation.duration = Double(loop.count) * 0.35
                animation.repeatCount = .infinity
                animation.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 20, preferred: 20)
                bar.add(animation, forKey: "height")
            }
        }
    }
}
