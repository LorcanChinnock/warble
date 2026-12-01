import AppKit
import SwiftUI
import WarbleCore
import WarbleModel

enum Native {
    static let panel = Color.black
    static let secondary = ContrastAware(standard: Color(white: 0.6), increased: Color(white: 0.8))
    static let track = ContrastAware(standard: Color(white: 1, opacity: 0.2), increased: Color(white: 1, opacity: 0.45))
    static let expandedRadius: CGFloat = 24
    static let noteRadius: CGFloat = 14

    static func radius(_ state: NotchState, notch: CGRect, shape: HousingShape = .notch) -> CGFloat {
        switch state {
        case .hidden, .empty, .resting: NotchLayout.cornerRadius(notch: notch, shape: shape)
        case .expanded: expandedRadius
        case .note, .recall: noteRadius
        }
    }

    static func titleFont(_ font: NotchFont, size: CGFloat, weight: NSFont.Weight) -> NSFont {
        let base = NSFont.systemFont(ofSize: size, weight: weight)
        let design: NSFontDescriptor.SystemDesign? = switch font {
        case .system: nil
        case .rounded: .rounded
        case .monospaced: .monospaced
        }
        guard let design, let descriptor = base.fontDescriptor.withDesign(design) else { return base }
        return NSFont(descriptor: descriptor, size: size) ?? base
    }

    static let dimmed = 0.55

    static let morph = Animation.smooth(duration: NotchMotion.morph)
    static let fade = Animation.easeInOut(duration: 0.2)

    static let windowArrive: TimeInterval = 0.24
    static var windowArriveCurve: CAMediaTimingFunction { CAMediaTimingFunction(controlPoints: 0.34, 1.4, 0.64, 1) }
    static let windowRise: CGFloat = 8
    static let windowFade: TimeInterval = 0.12
    static let contentIn = Animation.easeInOut(duration: NotchMotion.contentIn).delay(NotchMotion.contentDelay)
    static let contentOut = Animation.easeIn(duration: NotchMotion.contentOut)
    static let artIn = Animation.timingCurve(0.2, 0.9, 0.3, 1, duration: NotchMotion.artGrow).delay(NotchMotion.artDelay)

    static let pressDown = Animation.easeOut(duration: NotchMotion.pressDown)
    static let pressRelease = Animation.spring(response: NotchMotion.pressReleaseResponse, dampingFraction: NotchMotion.pressReleaseDamping)
    static let symbolSwap = Animation.bouncy(duration: NotchMotion.symbolSwap)

    static let glowOpacity = 0.45
    static let glowReach = 0.8
    static let glowChange = Animation.easeInOut(duration: glowChangeDuration)
    static let glowChangeDuration = 0.6
    static let contrastBorder: CGFloat = 2

    static let trackArtOut = Animation.easeIn(duration: NotchMotion.trackArtOut)
    static let trackArtIn = Animation.spring(duration: NotchMotion.trackArtSpringDuration, bounce: NotchMotion.trackArtSpringBounce)
    static let trackArtFade = Animation.easeOut(duration: NotchMotion.trackArtIn)
    static let trackTileWidth = Animation.smooth(duration: NotchMotion.trackTileWidth)
    static func trackLineIn(_ index: Int, reduceMotion: Bool) -> Animation {
        .easeOut(duration: NotchMotion.trackLineIn).delay(NotchMotion.trackLineStart(index, reduceMotion: reduceMotion))
    }
    static let trackLineOut = Animation.easeIn(duration: NotchMotion.trackLineOut)
    static let volumeEase = Animation.easeOut(duration: NotchMotion.volumeEase)
    static let statusSymbolSwap = Animation.easeInOut(duration: NotchMotion.statusSymbolSwap)
}

extension Native {
    static let heartPop = Animation.spring(duration: NotchMotion.heartPopUp, bounce: 0.5)
    static let heartSettle = Animation.spring(duration: NotchMotion.heartSettle, bounce: 0.45)
    static let heartIn = Animation.spring(duration: NotchMotion.heartAppear, bounce: 0.25)
    static let dotChange = Animation.spring(duration: NotchMotion.dotChange, bounce: 0.3)
    static func rise(delay: TimeInterval) -> Animation {
        .timingCurve(0.2, 0.9, 0.3, 1, duration: NotchMotion.rise).delay(delay)
    }
    static let playHover = Animation.spring(duration: NotchMotion.playHover, bounce: 0.3)
}
