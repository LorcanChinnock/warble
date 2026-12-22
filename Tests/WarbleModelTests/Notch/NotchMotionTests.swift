import Foundation
import Testing
@testable import WarbleModel

@Test func theBarsRiseOneAfterAnotherEvenlySpaced() {
    let delays = (0..<4).map { NotchMotion.barDelay($0) }
    let gaps = zip(delays.dropFirst(), delays).map { $0 - $1 }
    #expect(gaps.allSatisfy { $0 > 0 })
    #expect(gaps.allSatisfy { abs($0 - gaps[0]) < 0.0001 })
}

@Test func theBarsRiseOnlyOnceTheArtHasStartedToShow() {
    #expect(NotchMotion.barDelay(0) > NotchMotion.contentDelay)
    #expect(NotchMotion.barDelay(0) > NotchMotion.artDelay)
}

@Test func theArtStartsToGrowWhileTheShapeOpens() {
    #expect(NotchMotion.artDelay < NotchMotion.morph)
    #expect(NotchMotion.artScale > 0 && NotchMotion.artScale < 1)
}

@Test func theBarsStartMovingOnceTheLastHasRisen() {
    #expect(NotchMotion.barsRisen(count: 4) > NotchMotion.barDelay(3))
    let lastRise = NotchMotion.barsRisen(count: 4) - NotchMotion.barDelay(3)
    let firstRise = NotchMotion.barsRisen(count: 1) - NotchMotion.barDelay(0)
    #expect(abs(lastRise - firstRise) < 0.0001)
    #expect(NotchMotion.barsRisen(count: 0) == 0)
}

@Test func withReduceMotionTheBarsShowAtOnce() {
    #expect((0..<4).allSatisfy { NotchMotion.barDelay($0, reduceMotion: true) == 0 })
    #expect(NotchMotion.barsRisen(count: 4, reduceMotion: true) == 0)
}

@Test func theContentAndTheBarsAreGoneBeforeTheShapeHasClosedOverThem() {
    #expect(NotchMotion.contentOut < NotchMotion.morph)
    #expect(NotchMotion.barDrop < NotchMotion.morph)
}

@Test func theContentFinishesFadingInSoonAfterTheShapeHasOpened() {
    #expect(NotchMotion.contentDelay + NotchMotion.contentIn < NotchMotion.morph + 0.1)
}

@Test func trackChangeLinesSlideInOneAfterAnotherAndTogetherWithReduceMotion() {
    let starts = (0..<3).map { NotchMotion.trackLineStart($0) }
    #expect(starts == starts.sorted())
    #expect(Set(starts).count == 3)
    #expect((0..<3).allSatisfy { NotchMotion.trackLineStart($0, reduceMotion: true) == 0 })
    #expect(NotchMotion.trackLineOut < NotchMotion.trackLineIn)
}

@Test func aReleasedButtonSpringsBackWithAnOvershootAndSettlesWithinTheMorph() {
    #expect(NotchMotion.pressReleaseDamping < 1)
    #expect(NotchMotion.pressReleaseResponse < NotchMotion.morph + 0.1)
    #expect(NotchMotion.symbolSwap <= NotchMotion.morph)
}

@Test func volumeAndSpeakerChangesAreShorterThanTheMorph() {
    #expect(NotchMotion.volumeEase < NotchMotion.morph)
    #expect(NotchMotion.statusSymbolSwap < NotchMotion.morph)
}

@Test func playAgainCardPartsRiseOneAfterAnotherAfterTheContentStartsToShow() {
    let delays = (0..<3).map { NotchMotion.recallDelay($0) }
    #expect(delays[0] >= NotchMotion.contentDelay)
    #expect(delays == delays.sorted())
    #expect(Set(delays).count == 3)
    #expect((0..<3).allSatisfy { NotchMotion.recallDelay($0, reduceMotion: true) == NotchMotion.contentDelay })
}
