import Foundation
import Testing
@testable import WarbleModel

private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
private let paused = PlaybackState(bundleIdentifier: "com.apple.Music", title: "Song", elapsedTimestamp: start, rate: 0)
private let playing = PlaybackState(bundleIdentifier: "com.apple.Music", title: "Song", elapsedTimestamp: start, rate: 1)

@MainActor
private func store() -> (Store, FakeClock, FakeScheduler) {
    let clock = FakeClock(start)
    let scheduler = FakeScheduler()
    return (Store(state: AppState.pausingAfterTenSeconds(), clock: clock, scheduler: scheduler), clock, scheduler)
}

@MainActor
@Test func withNothingPlayingTheStoreArmsNoTimer() {
    let (store, _, scheduler) = store()
    store.dispatch(.housingsChanged([NotchHousing(display: "built-in", frame: .zero, isVirtual: false)]))
    store.dispatch(.playbackReported(nil))
    store.dispatch(.dismiss(except: nil))
    #expect(scheduler.armed == 0)
    #expect(scheduler.deadline == nil)
    #expect(!store.state.showsPlayback)
}

@MainActor
@Test func theStoreArmsOneTimerForTheEarliestDeadlineAndTicksAtIt() {
    let (store, clock, scheduler) = store()
    store.dispatch(.playbackReported(paused))
    #expect(scheduler.deadline == start + IdleAfterPause.delay)
    store.dispatch(.playbackReported(paused))
    #expect(scheduler.armed == 1)
    clock.now = start + IdleAfterPause.delay - 0.001
    scheduler.run()
    #expect(!store.state.showsPlayback)
    #expect(scheduler.deadline == nil)
}

@MainActor
@Test func theStoreCancelsItsTimerWhenNothingIsDue() {
    let (store, clock, scheduler) = store()
    store.dispatch(.playbackReported(paused))
    #expect(scheduler.deadline != nil)
    clock.now = start + 2
    store.dispatch(.playbackReported(playing))
    #expect(scheduler.deadline == nil)
    #expect(store.state.showsPlayback)
}

@MainActor
@Test func everyActionReportsTheStateBeforeAndAfter() {
    let (store, _, _) = store()
    var changes: [(AppState, AppState)] = []
    var performed: [AppEffect] = []
    store.onChange = { old, new, _ in changes.append((old, new)) }
    store.perform = { performed.append($0) }
    store.dispatch(.playbackReported(paused))
    #expect(changes.count == 1)
    #expect(changes[0].0.playback == nil)
    #expect(changes[0].1.playback == paused)
    store.dispatch(.openApp)
    #expect(changes.count == 2)
    #expect(performed == [.openApp(bundleIdentifier: "com.apple.Music", title: "Song")])
}
