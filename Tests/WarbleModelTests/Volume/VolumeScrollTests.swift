import Foundation
import Testing
@testable import WarbleModel

@Test func aWheelClickMovesTheVolumeAsFarAsAVolumeKey() {
    #expect(VolumeScroll.volume(after: 1, from: 0.5, precise: false, inverted: false) == 0.5625)
    #expect(VolumeScroll.volume(after: -1, from: 0.5, precise: false, inverted: false) == 0.4375)
}

@Test func aTrackpadMovesTheVolumeByPoints() {
    #expect(VolumeScroll.volume(after: 40, from: 0.5, precise: true, inverted: false) == 0.6)
}

@Test func fingersMovingUpRaiseTheVolumeWithNaturalScrolling() {
    #expect(VolumeScroll.volume(after: -40, from: 0.5, precise: true, inverted: true) == 0.6)
    #expect(VolumeScroll.volume(after: 40, from: 0.5, precise: true, inverted: true) == 0.4)
}

@Test func theVolumeStaysBetweenSilentAndFull() {
    #expect(VolumeScroll.volume(after: 1000, from: 0.9, precise: true, inverted: false) == 1)
    #expect(VolumeScroll.volume(after: -1000, from: 0.1, precise: true, inverted: false) == 0)
}

@Test(arguments: [
    (0.29, 0.31, true), (0.31, 0.29, true), (0.29, 0.3, true), (0.99, 1, true), (0.05, 0.25, true),
    (0.31, 0.39, false), (0.5, 0.5, false), (1, 1, false), (0, 0, false), (0.29999, 0.32, false),
])
func theVolumeTicksOnlyWhenItPassesATenth(from: Double, to: Double, ticks: Bool) {
    #expect(VolumeScroll.crossesTick(from: from, to: to) == ticks)
}

@Test func aScrollWithinHalfASecondCarriesOnFromTheVolumeItSet() {
    var held = HeldVolume()
    #expect(held.start(delta: 40, device: { 0.5 }, isMuted: false, precise: true, inverted: false, at: 0) == 0.5)
    #expect(held.start(delta: 40, device: { 0.5 }, isMuted: false, precise: true, inverted: false, at: 0.1) == 0.6)
}

@Test func aScrollAfterAPauseReadsTheDeviceAgain() {
    var held = HeldVolume()
    _ = held.start(delta: 40, device: { 0.5 }, isMuted: false, precise: true, inverted: false, at: 0)
    #expect(held.start(delta: 40, device: { 0.2 }, isMuted: false, precise: true, inverted: false, at: 1) == 0.2)
}

@Test func aMutedScrollCarriesOnFromSilence() {
    var held = HeldVolume()
    _ = held.start(delta: 40, device: { 0.5 }, isMuted: true, precise: true, inverted: false, at: 0)
    #expect(held.start(delta: 40, device: { 0.5 }, isMuted: true, precise: true, inverted: false, at: 0.1) == 0.1)
}
