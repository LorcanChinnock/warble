import Foundation
import Testing
@testable import WarbleModel

private func scroll(dx: Double = 0, dy: Double = 0, count: Int, step: TimeInterval, inverted: Bool = true) -> [ScrollGesture.Outcome] {
    var gesture = ScrollGesture()
    var outcomes: [ScrollGesture.Outcome] = []
    for index in 0..<count {
        let phase: ScrollGesture.Phase = index == 0 ? .began : .changed
        if let outcome = gesture.handle(dx: dx, dy: dy, precise: true, inverted: inverted, phase: phase, at: Double(index) * step) {
            outcomes.append(outcome)
        }
    }
    if let outcome = gesture.handle(dx: 0, dy: 0, precise: true, inverted: inverted, phase: .ended, at: Double(count) * step) {
        outcomes.append(outcome)
    }
    return outcomes
}

private func isScrub(_ outcome: ScrollGesture.Outcome) -> Bool {
    if case .scrub = outcome { true } else { false }
}

@Test(arguments: [-5.0, 5.0])
func scrollingUpAndDownSetsTheVolume(dy: Double) {
    let outcomes = scroll(dy: dy, count: 10, step: 0.01)
    let moved = outcomes.reduce(0.0) { sum, outcome in
        if case .volume(let points) = outcome { sum + points } else { sum }
    }
    #expect(!outcomes.isEmpty)
    #expect(outcomes.allSatisfy { if case .volume(let points) = $0 { points * dy > 0 } else { false } })
    #expect(moved == dy * 10)
}

@Test func aMouseWheelOnlySetsTheVolume() {
    var gesture = ScrollGesture()
    #expect(gesture.handle(dx: 3, dy: 0, precise: false, inverted: false, phase: .changed, at: 0) == nil)
    #expect(gesture.handle(dx: 0, dy: 1, precise: false, inverted: false, phase: .changed, at: 0.1) == .volume(1))
}

@Test func aGestureThatStartsVerticalIgnoresSidewaysDrift() {
    var gesture = ScrollGesture()
    #expect(gesture.handle(dx: 0, dy: 8, precise: true, inverted: true, phase: .began, at: 0) == .volume(8))
    #expect(gesture.handle(dx: 40, dy: 2, precise: true, inverted: true, phase: .changed, at: 0.01) == .volume(2))
    #expect(gesture.handle(dx: 0, dy: 0, precise: true, inverted: true, phase: .ended, at: 0.02) == nil)
}

@Test func coastingAfterFingersLiftDoesNothing() {
    var gesture = ScrollGesture()
    #expect(gesture.handle(dx: 0, dy: 20, precise: true, inverted: true, phase: .momentum, at: 0) == nil)
}

private func scrubbed(_ outcomes: [ScrollGesture.Outcome]) -> TimeInterval {
    outcomes.reduce(0.0) { sum, outcome in
        if case .scrub(let seconds) = outcome { sum + seconds } else { sum }
    }
}

@Test func aSlowSlideSidewaysMovesThroughTheSong() {
    let outcomes = scroll(dx: 2, count: 50, step: 0.01)
    let longer = scroll(dx: 2, count: 100, step: 0.01)
    #expect(outcomes.allSatisfy(isScrub))
    #expect(longer.allSatisfy(isScrub))
    #expect(scrubbed(outcomes) > 0)
    #expect(abs(scrubbed(longer) - 2 * scrubbed(outcomes)) < 0.001)
    #expect(outcomes.count < 50)
}

@Test func fingersMovingRightMoveBackWithoutNaturalScrolling() {
    let outcomes = scroll(dx: -2, count: 20, step: 0.01, inverted: false)
    #expect(!outcomes.isEmpty)
    #expect(outcomes.allSatisfy { if case .scrub(let seconds) = $0 { seconds > 0 } else { false } })
}

@Test(arguments: [(30.0, true), (-30.0, false)])
func aQuickFlickSkipsInTheDirectionItGoes(dx: Double, next: Bool) {
    #expect(scroll(dx: dx, count: 6, step: 0.01).last == .skip(next: next))
    #expect(scroll(dx: -dx, count: 6, step: 0.01, inverted: false).last == .skip(next: next))
}

@Test func aSmallQuickTwitchDoesNotSkip() {
    let outcomes = scroll(dx: -8, count: 3, step: 0.005)
    #expect(!outcomes.contains(.skip(next: true)))
    #expect(!outcomes.contains(.skip(next: false)))
}

@Test func aFlickStopsMovingThroughTheSongOnceItIsFast() {
    #expect(scroll(dx: -30, count: 6, step: 0.01).filter(isScrub).count <= 1)
}

@Test(arguments: [
    (true, true, true, ScrollGesture.Phase.momentum),
    (false, true, true, .began),
    (false, false, true, .ended),
    (false, false, false, .changed),
])
func anEventsFlagsGiveItsPhase(coasting: Bool, began: Bool, ended: Bool, phase: ScrollGesture.Phase) {
    #expect(ScrollGesture.Phase(coasting: coasting, began: began, endedOrCancelled: ended) == phase)
}
