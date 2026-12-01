import Foundation

public struct ScrollGesture: Sendable {
    public enum Phase: Equatable, Sendable {
        case began, changed, ended
        case momentum
        public init(coasting: Bool, began: Bool, endedOrCancelled: Bool) {
            self = if coasting {
                .momentum
            } else if began {
                .began
            } else if endedOrCancelled {
                .ended
            } else {
                .changed
            }
        }
    }

    public enum Outcome: Equatable, Sendable {
        case volume(Double)
        case scrub(TimeInterval)
        case skip(next: Bool)
    }

    static let lockDistance = 6.0
    static let secondsPerPoint = 0.2
    static let scrubSpeedLimit = 700.0
    static let flickSpeed = 1400.0
    static let flickDistance = 60.0
    static let scrubInterval = 0.1

    private enum Axis { case vertical, horizontal }

    private var axis: Axis?
    private var seen = (x: 0.0, y: 0.0)
    private var travel = 0.0
    private var speed = 0.0
    private var peak = 0.0
    private var pending = 0.0
    private var last: TimeInterval?
    private var lastScrub: TimeInterval = -.infinity

    public init() {}

    public mutating func handle(dx: Double, dy: Double, precise: Bool, inverted: Bool, phase: Phase, at time: TimeInterval) -> Outcome? {
        guard precise else { return dy == 0 ? nil : .volume(dy) }
        if phase == .momentum { return nil }
        if phase == .began { self = ScrollGesture() }
        defer { last = time }

        let right = inverted ? dx : -dx
        switch axis {
        case nil:
            seen.x += right
            seen.y += dy
            if max(abs(seen.x), abs(seen.y)) >= Self.lockDistance {
                axis = abs(seen.y) > abs(seen.x) ? .vertical : .horizontal
                if axis == .vertical { return phase == .ended ? finish() : .volume(seen.y) }
                return slide(by: seen.x, phase: phase, at: time)
            }
        case .vertical:
            if dy != 0 { return .volume(dy) }
        case .horizontal:
            return slide(by: right, phase: phase, at: time)
        }
        return phase == .ended ? finish() : nil
    }

    private mutating func slide(by right: Double, phase: Phase, at time: TimeInterval) -> Outcome? {
        travel += right
        if let last, time > last {
            speed = 0.5 * speed + 0.5 * right / max(time - last, 0.004)
            if abs(speed) > abs(peak) { peak = speed }
        }
        if phase == .ended { return finish() }
        if abs(speed) < Self.scrubSpeedLimit {
            pending += right * Self.secondsPerPoint
        }
        guard pending != 0, time - lastScrub >= Self.scrubInterval else { return nil }
        defer { pending = 0; lastScrub = time }
        return .scrub(pending)
    }

    private mutating func finish() -> Outcome? {
        defer { self = ScrollGesture() }
        guard axis == .horizontal else { return nil }
        if abs(peak) >= Self.flickSpeed, abs(travel) >= Self.flickDistance {
            return .skip(next: travel > 0)
        }
        return pending == 0 ? nil : .scrub(pending)
    }
}
