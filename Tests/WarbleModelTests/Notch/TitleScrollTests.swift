import Testing
@testable import WarbleModel

@Test(arguments: [
    (TrackTitle.Line.faded("A very long title"), true, false, true),
    (.faded("A very long title"), false, false, false),
    (.faded("A very long title"), true, true, false),
    (.title("Short"), true, false, false),
    (.titleAndArtist(title: "Short", artist: "Band"), true, false, false),
])
func aTitleScrollsOnlyWhenCutAndPlayingWithoutReduceMotion(line: TrackTitle.Line, isPlaying: Bool, reduceMotion: Bool, scrolls: Bool) {
    #expect(TitleScroll.scrolls(line, isPlaying: isPlaying, reduceMotion: reduceMotion) == scrolls)
}

@Test(arguments: [
    (300.0, true, false, true),
    (200.0, true, false, false),
    (300.0, false, false, false),
    (300.0, true, true, false),
])
func aLineWiderThanItsRoomScrollsWhilePlaying(textWidth: Double, isPlaying: Bool, reduceMotion: Bool, scrolls: Bool) {
    #expect(TitleScroll.scrolls(textWidth: textWidth, width: 200, isPlaying: isPlaying, reduceMotion: reduceMotion) == scrolls)
}

@Test func aLoopMovesTheTitleItsOwnWidthAndAGapAtASteadySpeed() {
    let short = TitleScroll.distance(textWidth: 100)
    let long = TitleScroll.distance(textWidth: 300)
    #expect(short > 100)
    #expect(long - 300 == short - 100)
    #expect(abs(TitleScroll.duration(textWidth: 300) / long - TitleScroll.duration(textWidth: 100) / short) < 0.0001)
    #expect(TitleScroll.duration(textWidth: 300) > TitleScroll.duration(textWidth: 100))
}
