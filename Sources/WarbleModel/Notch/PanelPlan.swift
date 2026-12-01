import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

public enum PanelPlan: Equatable, Sendable {
    case keep
    case hide(animated: Bool)
    case morph(Morph)

    public struct Morph: Equatable, Sendable {
        public var opening: CGRect?
        public var grow: CGRect?
        public var animated: Bool
        public var settle: CGRect?
    }

    public static func make(
        state: NotchState, target: CGRect?, isPlaying: Bool, animated: Bool,
        shown: (state: NotchState, frame: CGRect)?, panelFrame: CGRect?, wasPlaying: Bool
    ) -> PanelPlan {
        guard let target else {
            guard shown != nil else { return .keep }
            return .hide(animated: animated && panelFrame != nil)
        }
        guard shown?.state != state || shown?.frame != target || wasPlaying != isPlaying else { return .keep }
        let opening = animated && shown == nil ? panelFrame.map { $0.union(target) } ?? target : nil
        let current = opening ?? panelFrame
        guard animated, let current else {
            return .morph(Morph(opening: opening, grow: nil, animated: false, settle: nil))
        }
        let union = current.union(target)
        let grown = union != current ? union : nil
        return .morph(Morph(
            opening: opening, grow: grown, animated: true, settle: (grown ?? current) != target ? target : nil
        ))
    }
}
