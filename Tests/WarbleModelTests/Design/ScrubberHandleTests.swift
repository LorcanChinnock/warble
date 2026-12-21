import Foundation
import Testing
@testable import WarbleModel

private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
    ((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)).squareRoot()
}

@Test func atRestTheHandleIsJustTheBarsRoundedTip() {
    let handle = ScrubberHandle(fraction: 0.5, width: 200, grown: 0)
    #expect(handle.radius == ScrubberHandle.barHeight / 2)
    #expect(handle.centre == 100)
    #expect(handle.fillet == nil)
}

@Test func withThePointerOverTheBarTheKnobIsFullSize() {
    let handle = ScrubberHandle(fraction: 0.5, width: 200, grown: 1)
    #expect(handle.radius == ScrubberHandle.knobDiameter / 2)
    #expect(handle.fillet != nil)
}

@Test func theKnobGrowsSmoothlyBetweenRestAndFull() {
    let half = ScrubberHandle(fraction: 0.5, width: 200, grown: 0.5).radius
    #expect(half > ScrubberHandle.barHeight / 2)
    #expect(half < ScrubberHandle.knobDiameter / 2)
}

@Test(arguments: [0.0, 1.0])
func theKnobStaysInsideTheBarAtEitherEnd(_ fraction: Double) {
    for grown in [0.0, 0.5, 1.0] {
        let handle = ScrubberHandle(fraction: fraction, width: 200, grown: grown)
        #expect(handle.centre - handle.radius >= 0)
        #expect(handle.centre + handle.radius <= 200)
    }
}

@Test func theCurveLeavesTheBarsEdgeAndMeetsTheKnobsEdge() throws {
    let handle = ScrubberHandle(fraction: 0.6, width: 200, grown: 1)
    let fillet = try #require(handle.fillet)
    #expect(fillet.start.y == -ScrubberHandle.barHeight / 2)
    #expect(fillet.start.x < handle.centre - handle.radius)
    #expect(abs(distance(fillet.end, CGPoint(x: handle.centre, y: 0)) - handle.radius) < 0.001)
    #expect(fillet.end.y < -ScrubberHandle.barHeight / 2)
}

@Test func theCurveRunsAlongTheBarThenAlongTheKnob() throws {
    let handle = ScrubberHandle(fraction: 0.6, width: 200, grown: 1)
    let fillet = try #require(handle.fillet)
    #expect(abs(fillet.control1.y - fillet.start.y) < 0.001)
    #expect(fillet.control1.x > fillet.start.x)
    let radial = CGPoint(x: fillet.end.x - handle.centre, y: fillet.end.y)
    let leg = CGPoint(x: fillet.end.x - fillet.control2.x, y: fillet.end.y - fillet.control2.y)
    #expect(abs(radial.x * leg.x + radial.y * leg.y) < 0.001)
}

@Test func aKnobAtTheVeryStartHasNoCurve() {
    #expect(ScrubberHandle(fraction: 0, width: 200, grown: 1).fillet == nil)
}

@Test func aBarNarrowerThanTheKnobCentresIt() {
    let handle = ScrubberHandle(fraction: 0.9, width: 6, grown: 1)
    #expect(handle.centre == 3)
}

@Test(arguments: [(0.0, 0.0), (100, 90), (200, 180), (-30, 0), (260, 180)])
func theTimeUnderThePointerRunsFromTheStartOfTheTrackToItsEndAndStopsThere(_ point: (Double, Double)) {
    #expect(ScrubberHandle.time(atX: point.0, width: 200, duration: 180) == point.1)
}

@Test func aBarWithNoWidthReadsAsTheStartOfTheTrack() {
    #expect(ScrubberHandle.fraction(atX: 50, width: 0) == 0)
}

@Test(arguments: [(0.0, 187.0, "0:00"), (100, 187, "1:33"), (200, 187, "3:07"), (150, 4964, "1:02:03")])
func theLabelOverTheBarReadsLikeTheElapsedTime(_ point: (Double, Double, String)) {
    #expect(ScrubberHandle.timeLabel(atX: point.0, width: 200, duration: point.1) == point.2)
}

@Test func aTrackWithNoKnownLengthHasNoTimeUnderThePointer() {
    #expect(ScrubberHandle.time(atX: 100, width: 200, duration: nil) == nil)
    #expect(ScrubberHandle.timeLabel(atX: 100, width: 200, duration: 0) == nil)
}

@Test(arguments: [
    (CGPoint(x: 150, y: 12), CGFloat?(150)),
    (CGPoint(x: 0, y: 0), CGFloat?(0)),
    (CGPoint(x: -5, y: 12), nil),
    (CGPoint(x: 205, y: 12), nil),
    (CGPoint(x: 150, y: -5), nil),
    (CGPoint(x: 150, y: 30), nil),
])
func lettingGoOfADragLeavesThePointerWhereItWasLetGoOnlyIfThatIsOverTheBar(_ location: CGPoint, _ expected: CGFloat?) {
    #expect(ScrubberHandle.pointerX(afterReleaseAt: location, in: CGSize(width: 200, height: 24)) == expected)
}
