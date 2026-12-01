#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

public enum NotchState: String, CaseIterable, Sendable {
    case hidden
    case empty
    case note
    case recall
    case resting
    case expanded

    public var isOpen: Bool { self == .expanded || self == .note || self == .recall }

    public init(_ hover: HoverState) {
        switch hover {
        case .resting: self = .resting
        case .expanded: self = .expanded
        }
    }

    public init(_ hover: HoverState, isPlaying: Bool) {
        if isPlaying {
            self.init(hover)
        } else {
            self = .hidden
        }
    }
}

public enum CardSize: String, CaseIterable, Sendable {
    case small
    case standard
    case large

    public var scale: CGFloat {
        switch self {
        case .small: 0.85
        case .standard: 1
        case .large: 1.2
        }
    }
}

public enum NotchLayout {
    public static let cornerRatio: CGFloat = 0.32
    public static let topCornerRatio: CGFloat = 0.16
    public static let insetRatio: CGFloat = 0.16
    public static let expandedDrop: CGFloat = 160
    public static let expandedWing: CGFloat = 70
    public static let noteDrop: CGFloat = 36
    public static let recallDrop: CGFloat = 72

    public static func cornerRadius(notch: CGRect, shape: HousingShape = .notch) -> CGFloat {
        switch shape {
        case .notch: notch.height * cornerRatio
        case .pill: notch.height / 2
        }
    }

    public static func topCornerRadius(notch: CGRect, shape: HousingShape = .notch) -> CGFloat {
        switch shape {
        case .notch: notch.height * topCornerRatio
        case .pill: 0
        }
    }

    public static func inset(notch: CGRect) -> CGFloat {
        notch.height * insetRatio
    }

    public static func wing(notch: CGRect) -> CGFloat {
        notch.height
    }

    public static func frame(_ state: NotchState, notch: CGRect, cardSize: CardSize = .standard) -> CGRect? {
        switch state {
        case .hidden:
            nil
        case .empty:
            notch
        case .note:
            CGRect(x: notch.minX - wing(notch: notch), y: notch.minY - noteDrop, width: notch.width + 2 * wing(notch: notch), height: notch.height + noteDrop)
        case .recall:
            CGRect(x: notch.minX - wing(notch: notch), y: notch.minY - recallDrop, width: notch.width + 2 * wing(notch: notch), height: notch.height + recallDrop)
        case .resting:
            CGRect(x: notch.minX - wing(notch: notch), y: notch.minY, width: notch.width + 2 * wing(notch: notch), height: notch.height)
        case .expanded:
            expandedFrame(notch: notch, cardSize: cardSize)
        }
    }

    public static func previewScale(fitting height: CGFloat, notch: CGRect, margin: CGFloat) -> CGFloat {
        let largest = CardSize.allCases.map { expandedFrame(notch: notch, cardSize: $0).height }.max() ?? notch.height
        return min(1, max(0, height - margin) / largest)
    }

    private static func expandedFrame(notch: CGRect, cardSize: CardSize) -> CGRect {
        let width = (notch.width + 2 * expandedWing) * cardSize.scale
        let height = (notch.height + expandedDrop) * cardSize.scale
        return CGRect(x: notch.midX - width / 2, y: notch.maxY - height, width: width, height: height)
    }

    public static func window(for frame: CGRect, flare: CGFloat = 0) -> CGRect {
        frame.insetBy(dx: -flare, dy: 0).integral
    }

    public static func hoverArea(_ state: NotchState, notch: CGRect, cardSize: CardSize = .standard) -> CGRect? {
        switch state {
        case .resting: notch
        case .hidden: nil
        case .empty: notch
        case .expanded, .note, .recall: frame(state, notch: notch, cardSize: cardSize)
        }
    }
}
