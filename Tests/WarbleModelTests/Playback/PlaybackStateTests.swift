import Foundation
import Testing
@testable import WarbleModel

private let reported = Date(timeIntervalSinceReferenceDate: 800_000_000)

private func track(elapsed: TimeInterval = 30, rate: Double, duration: TimeInterval? = 240) -> PlaybackState {
    PlaybackState(
        bundleIdentifier: "com.apple.Music", title: "Song", duration: duration,
        elapsed: elapsed, elapsedTimestamp: reported, rate: rate
    )
}

@Test(arguments: [
    (0, 240, 0, 30), (0, 240, 90, 30),
    (1, 240, 0, 30), (1, 240, 0.5, 30.5), (1, 240, 10, 40),
    (2, 240, 10, 50),
    (1, 240, 600, 240), (1, 240, -60, 0),
    (1, nil, 600, 630),
] as [(Double, TimeInterval?, TimeInterval, TimeInterval)])
func elapsedTimeRunsOnAtTheRateWithinTheTrack(rate: Double, duration: TimeInterval?, after: TimeInterval, elapsed: TimeInterval) {
    let state = track(rate: rate, duration: duration)
    #expect(state.isPlaying == (rate != 0))
    #expect(state.elapsed(at: reported + after) == elapsed)
}

@Test func aSeekMovesThePositionAndRunsOnFromThere() {
    let seekedAt = reported + 5
    let state = track(rate: 1).seeked(to: 120, at: seekedAt)
    #expect(state.elapsed(at: seekedAt) == 120)
    #expect(state.elapsed(at: seekedAt + 10) == 130)
    #expect(state.rate == 1)
    #expect(state.title == "Song")
}

@Test func aSeekWhilePausedStaysAtTheNewPosition() {
    let state = track(rate: 0).seeked(to: 120, at: reported + 5)
    #expect(state.elapsed(at: reported + 60) == 120)
}

@Test func aSeekStaysWithinTheTrack() {
    #expect(track(rate: 0).seeked(to: 999, at: reported).elapsed == 240)
    #expect(track(rate: 0).seeked(to: -5, at: reported).elapsed == 0)
}

@Test func pausingHoldsThePositionItHadReached() {
    let paused = track(rate: 1).playing(false, at: reported + 10)
    #expect(!paused.isPlaying)
    #expect(paused.elapsed(at: reported + 60) == 40)
}

@Test func playingRunsOnFromWhereItWasPaused() {
    let playing = track(rate: 0).playing(true, at: reported + 10)
    #expect(playing.isPlaying)
    #expect(playing.rate == 1)
    #expect(playing.elapsed(at: reported + 20) == 40)
}

@Test func playingWhatsAlreadyPlayingChangesNothing() {
    let state = track(rate: 2)
    #expect(state.playing(true, at: reported + 10) == state)
}

@Test(arguments: [(.off, .songs), (.songs, .off), (.albums, .off)] as [(ShuffleMode, ShuffleMode)])
func shuffleTurnsOnForSongsAndOffFromAny(mode: ShuffleMode, next: ShuffleMode) {
    #expect(mode.next == next)
}

@Test func repeatGoesOffAllOneOff() {
    #expect(RepeatMode.off.next == .all)
    #expect(RepeatMode.all.next == .one)
    #expect(RepeatMode.one.next == .off)
}

@Test(arguments: [(0, "0:00"), (7.9, "0:07"), (187, "3:07"), (3599, "59:59"), (3723, "1:02:03"), (-5, "0:00")] as [(TimeInterval, String)])
func positionsReadAsMinutesAndSeconds(seconds: TimeInterval, label: String) {
    #expect(PlaybackState.positionLabel(seconds) == label)
}
