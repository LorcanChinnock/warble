import Foundation

public struct ScrubberHandle: Equatable, Sendable {
    public static let barHeight: CGFloat = 4
    public static let knobDiameter: CGFloat = 9
    public static let filletRadius: CGFloat = 12
    public static let growDuration: TimeInterval = 0.15

    public let centre: CGFloat
    public let radius: CGFloat
    public let fillet: Fillet?

    public struct Fillet: Equatable, Sendable {
        public let start: CGPoint
        public let control1: CGPoint
        public let control2: CGPoint
        public let end: CGPoint
    }

    public static func fraction(atX x: CGFloat, width: CGFloat) -> Double {
        guard width > 0 else { return 0 }
        return Double(min(max(x / width, 0), 1))
    }

    public static func time(atX x: CGFloat, width: CGFloat, duration: TimeInterval?) -> TimeInterval? {
        guard let duration, duration > 0 else { return nil }
        return fraction(atX: x, width: width) * duration
    }

    public static func timeLabel(atX x: CGFloat, width: CGFloat, duration: TimeInterval?) -> String? {
        time(atX: x, width: width, duration: duration).map(PlaybackState.positionLabel)
    }

    public static func pointerX(afterReleaseAt location: CGPoint, in size: CGSize) -> CGFloat? {
        CGRect(origin: .zero, size: size).contains(location) ? location.x : nil
    }

    public init(fraction: Double, width: CGFloat, grown: Double) {
        let half = Self.barHeight / 2
        let grown = CGFloat(min(max(grown, 0), 1))
        let radius = half + (Self.knobDiameter / 2 - half) * grown
        let fraction = CGFloat(min(max(fraction, 0), 1))
        let centre = width > 2 * radius ? min(max(width * fraction, radius), width - radius) : width / 2
        self.radius = radius
        self.centre = centre
        fillet = Self.fillet(centre: centre, radius: radius)
    }

    private static func fillet(centre: CGFloat, radius: CGFloat) -> Fillet? {
        let half = barHeight / 2
        let rho = filletRadius
        let reach = ((radius + rho) * (radius + rho) - (half + rho) * (half + rho)).squareRoot()
        let start = centre - reach
        guard reach > 0.01, start >= half else { return nil }
        let circle = CGPoint(x: start, y: -(half + rho))
        let from = CGFloat.pi / 2
        let to = atan2(half + rho, reach)
        let k = 4 / 3 * tan((to - from) / 4) * rho
        let point = { (angle: CGFloat) in CGPoint(x: circle.x + rho * cos(angle), y: circle.y + rho * sin(angle)) }
        let p0 = point(from), p3 = point(to)
        return Fillet(
            start: p0,
            control1: CGPoint(x: p0.x - k * sin(from), y: p0.y + k * cos(from)),
            control2: CGPoint(x: p3.x + k * sin(to), y: p3.y - k * cos(to)),
            end: p3
        )
    }
}
