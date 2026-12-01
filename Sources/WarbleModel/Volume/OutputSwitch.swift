import Foundation

public struct OutputSwitch: Equatable, Sendable {
    public static let watchWindow: TimeInterval = 1.5
    public static let holdDuration: TimeInterval = 5
    public static let noteDuration: TimeInterval = 5

    private struct Watch: Equatable, Sendable {
        let target: UInt32
        let previous: UInt32
        let until: Date
    }

    private var watch: Watch?
    private var noteUntil: Date?
    public private(set) var kept: UInt32?

    public init() {}

    mutating func select(_ target: UInt32, from current: UInt32?, at now: Date) {
        self = OutputSwitch()
        if let current, current != target {
            watch = Watch(target: target, previous: current, until: now + Self.watchWindow)
        }
    }

    mutating func observe(current: UInt32?, at now: Date) {
        guard let watch, now < watch.until else { return }
        if current == watch.previous {
            kept = watch.previous
            noteUntil = now + Self.noteDuration
            self.watch = nil
        } else if current != watch.target {
            self.watch = nil
        }
    }

    mutating func advance(to now: Date) {
        if let until = watch?.until, until <= now { watch = nil }
        if let until = noteUntil, until <= now { self = OutputSwitch() }
    }

    var deadline: Date? {
        [watch?.until, noteUntil].compactMap { $0 }.min()
    }
}
