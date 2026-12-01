import Foundation

public struct HeldVolume: Sendable {
    static let window = 0.5

    private var held: (value: Double, at: TimeInterval)?

    public init() {}

    public mutating func start(delta: Double, device: () -> Double?, isMuted: Bool, precise: Bool, inverted: Bool, at time: TimeInterval) -> Double? {
        let current = held.flatMap { time - $0.at < Self.window ? $0.value : nil } ?? device()
        held = current.map { (VolumeScroll.volume(after: delta, from: isMuted ? 0 : $0, precise: precise, inverted: inverted), time) }
        return current
    }
}

public enum VolumeScroll {
    public static let wheelStep = 1.0 / 16
    public static let pointStep = 1.0 / 400

    public static func volume(after delta: Double, from volume: Double, precise: Bool, inverted: Bool) -> Double {
        let up = inverted ? -delta : delta
        return min(max(volume + up * (precise ? pointStep : wheelStep), 0), 1)
    }

    static func effects(_ delta: Double, precise: Bool, inverted: Bool, volume: Double?, isMuted: Bool) -> [AppEffect] {
        guard let volume, delta != 0 else { return [] }
        let from = isMuted ? 0 : volume
        let to = Self.volume(after: delta, from: from, precise: precise, inverted: inverted)
        guard to != from else { return [] }
        return crossesTick(from: from, to: to) ? [.setVolume(to), .haptic] : [.setVolume(to)]
    }

    public static func crossesTick(from old: Double, to new: Double) -> Bool {
        let tenth = { (volume: Double) in ((volume * 1000).rounded() / 100).rounded(.down) }
        return tenth(old) != tenth(new)
    }
}
