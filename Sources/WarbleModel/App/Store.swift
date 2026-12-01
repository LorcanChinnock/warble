import Foundation

@MainActor
public final class Store {
    public private(set) var state: AppState
    public var onChange: (_ old: AppState, _ new: AppState, _ action: AppAction) -> Void = { _, _, _ in }
    public private(set) var tickDeadline: Date?
    public var perform: (AppEffect) -> Void = { _ in }

    private let clock: any WallClock
    private let scheduler: any Scheduler
    private var armed: Date?

    public init(state: AppState, clock: any WallClock, scheduler: any Scheduler) {
        self.state = state
        self.clock = clock
        self.scheduler = scheduler
    }

    public func dispatch(_ action: AppAction) {
        dispatch(action, at: clock.now)
    }

    private func dispatch(_ action: AppAction, at now: Date) {
        let old = state
        let effects = reduce(&state, action, now: now)
        arm()
        onChange(old, state, action)
        effects.forEach(perform)
    }

    private func arm() {
        let deadline = state.deadline
        guard deadline != armed else { return }
        armed = deadline
        scheduler.schedule(at: deadline) { [weak self] in
            guard let self, let deadline else { return }
            self.armed = nil
            self.tickDeadline = deadline
            defer { self.tickDeadline = nil }
            self.dispatch(.tick, at: max(self.clock.now, deadline))
        }
    }
}
