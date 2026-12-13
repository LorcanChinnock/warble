import Foundation

public enum HoverState: String, CaseIterable, Sendable {
    case resting
    case expanded
}

public enum HoverEvent: Equatable, Sendable {
    case pointerEntered
    case pointerLeft
    case dismiss
    case menuOpened
    case menuClosed
    case keepOpen(until: Date)
    case keyboardOpened
}

public struct HoverIntent: Equatable, Sendable {
    public static let expandDelay: TimeInterval = 0.08
    public static let collapseDelay: TimeInterval = 0.15

    public private(set) var state = HoverState.resting
    public private(set) var deadline: Date?
    private var pointerInside = false
    private var enteredAt: Date?
    private var leftAt: Date?
    private var menuOpen = false
    private var keptOpenUntil: Date?
    public private(set) var hasKeyboard = false
    private var held: Bool { menuOpen || hasKeyboard }

    public init() {}

    public mutating func handle(_ event: HoverEvent, at date: Date) {
        advance(to: date)
        switch event {
        case .pointerEntered:
            guard !pointerInside else { return }
            pointerInside = true
            enteredAt = date
            leftAt = nil
        case .pointerLeft:
            guard pointerInside else { return }
            pointerInside = false
            enteredAt = nil
            leftAt = date
        case .dismiss:
            guard !menuOpen else { return }
            state = .resting
            hasKeyboard = false
            enteredAt = nil
            leftAt = nil
        case .menuOpened:
            menuOpen = true
        case .menuClosed:
            guard menuOpen else { return }
            menuOpen = false
            if !pointerInside { leftAt = date }
            if state == .resting { enteredAt = nil }
        case .keepOpen(let date):
            guard state == .expanded else { return }
            keptOpenUntil = date
        case .keyboardOpened:
            state = .expanded
            hasKeyboard = true
            keptOpenUntil = nil
        }
        deadline = nextDeadline()
    }

    public mutating func advance(to date: Date) {
        while let due = deadline, due <= date {
            switch state {
            case .resting: state = .expanded
            case .expanded: state = .resting; leftAt = nil; keptOpenUntil = nil
            }
            deadline = nextDeadline()
        }
    }

    private func nextDeadline() -> Date? {
        switch state {
        case .resting: held ? nil : enteredAt.map { $0 + Self.expandDelay }
        case .expanded: pointerInside || held ? nil : leftAt.map { max($0 + Self.collapseDelay, keptOpenUntil ?? .distantPast) }
        }
    }
}
