import Testing
@testable import WarbleModel

@Test func spacePlaysAndArrowsMoveThroughTheSongAndTheVolume() {
    #expect(NotchKey.space.action(volume: 0.5, isMuted: false) == .command(.togglePlayPause))
    #expect(NotchKey.left.action(volume: 0.5, isMuted: false) == .scrubbed(by: -10))
    #expect(NotchKey.right.action(volume: 0.5, isMuted: false) == .scrubbed(by: 10))
    #expect(NotchKey.up.action(volume: 0.5, isMuted: false) == .setVolume(0.5625))
    #expect(NotchKey.down.action(volume: 0.5, isMuted: false) == .setVolume(0.4375))
}

@Test func volumeKeysStayInRangeAndStartFromSilenceWhenMuted() {
    #expect(NotchKey.up.action(volume: 1, isMuted: false) == .setVolume(1))
    #expect(NotchKey.down.action(volume: 0, isMuted: false) == .setVolume(0))
    #expect(NotchKey.up.action(volume: 0.5, isMuted: true) == .setVolume(0.0625))
}

@Test func volumeKeysDoNothingOnAnOutputWithNoVolume() {
    #expect(NotchKey.up.action(volume: nil, isMuted: false) == nil)
}
