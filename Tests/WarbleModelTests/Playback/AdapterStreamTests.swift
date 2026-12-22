import Foundation
import Testing
@testable import WarbleModel

private func fixture(_ name: String) throws -> [Data] {
    let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/\(name).jsonl")
    return try String(contentsOf: url, encoding: .utf8).split(separator: "\n").map { Data($0.utf8) }
}

private func epoch(_ micros: Double) -> Date {
    Date(timeIntervalSince1970: micros / 1_000_000)
}

private func replay(_ lines: ArraySlice<Data>, at date: Date = epoch(1_792_364_900_000_000)) throws -> AdapterStream {
    var stream = AdapterStream()
    for line in lines {
        try stream.apply(line, at: date)
    }
    return stream
}

private func line(diff: Bool, _ payload: String) -> Data {
    Data(#"{"type":"data","diff":\#(diff),"payload":{\#(payload)}}"#.utf8)
}

private let playingLine = line(diff: false, #""bundleIdentifier":"com.apple.Music","title":"Song","playing":true,"playbackRate":1,"elapsedTimeMicros":30000000,"timestampEpochMicros":1792364800000000"#)

@Test func nothingPlayingIsAnEmptyPayload() throws {
    var stream = AdapterStream()
    #expect(try !stream.apply(line(diff: false, ""), at: .now))
    #expect(stream.state == nil)
}

@Test func aSafariTabShowsAsSafariWithItsTrack() throws {
    let lines = try fixture("adapter-safari")
    let state = try #require(try replay(lines[...1]).state)
    #expect(state.bundleIdentifier == "com.apple.Safari")
    #expect(state.title == "Warble Test Tone")
    #expect(state.artist == "Test Artist")
    #expect(state.album == "Test Album")
    #expect(state.duration == 599.975328)
    #expect(state.elapsed == 0)
    #expect(state.elapsedTimestamp == epoch(1_792_364_847_639_636))
    #expect(state.isPlaying)
    #expect(state.artwork == nil)
}

@Test func artworkArrivesOnTheLineAfterTheTitle() throws {
    let lines = try fixture("adapter-safari")
    var stream = try replay(lines[...1])
    #expect(try stream.apply(lines[2], at: .now))
    #expect(stream.state?.artwork == Data("artwork 1".utf8))
    #expect(stream.state?.title == "Warble Test Tone")
}

@Test func aPauseHoldsThePositionUntilTheAdapterReportsIt() throws {
    let lines = try fixture("adapter-safari")
    let started = epoch(1_792_364_847_639_636)
    var stream = try replay(lines[...2])
    try stream.apply(lines[3], at: started + 3)
    let paused = try #require(stream.state)
    #expect(!paused.isPlaying)
    #expect(abs(paused.elapsed(at: started + 60) - 3) < 0.000_001)
    try stream.apply(lines[4], at: started + 3.1)
    #expect(stream.state?.elapsed(at: started + 60) == 2.761531)
    #expect(try !stream.apply(lines[5], at: started + 3.2))
}

@Test func playingAgainRunsOnFromWhereItPaused() throws {
    let lines = try fixture("adapter-safari")
    let resumed = epoch(1_792_364_852_700_000)
    var stream = try replay(lines[...5])
    try stream.apply(lines[6], at: resumed)
    let state = try #require(stream.state)
    #expect(state.isPlaying)
    #expect(abs(state.elapsed(at: resumed + 10) - 12.761531) < 0.000_001)
}

@Test func aSeekMovesThePosition() throws {
    let lines = try fixture("adapter-safari")
    let state = try #require(try replay(lines[...13]).state)
    #expect(state.isPlaying)
    #expect(state.elapsed == 120)
    #expect(state.elapsedTimestamp == epoch(1_792_364_854_853_759))
}

@Test func closingTheTabShowsNothing() throws {
    let lines = try fixture("adapter-safari")
    var stream = try replay(lines[...14])
    #expect(try stream.apply(lines[15], at: .now))
    #expect(stream.state == nil)
}

@Test func anEmptyAlbumCountsAsNone() throws {
    let lines = try fixture("adapter-youtube")
    let state = try #require(try replay(lines[...1]).state)
    #expect(state.title == "Rick Astley - Never Gonna Give You Up (Official Video) (4K Remaster)")
    #expect(state.album == nil)
}

@Test func theVideoAfterAnAdReplacesItWithItsOwnArtwork() throws {
    let lines = try fixture("adapter-youtube")
    let ad = try #require(try replay(lines[...5]).state)
    #expect(ad.title == "NEW Pampers Baby-Dry. Leak-proof for better sleep.")
    #expect(ad.artwork == Data("artwork 2".utf8))
    let video = try #require(try replay(lines[...11]).state)
    #expect(video.title == "Rick Astley - Never Gonna Give You Up (Official Video) (4K Remaster)")
    #expect(video.artwork == Data("artwork 1".utf8))
    #expect(video.isPlaying)
}

@Test func aDurationCanArriveAfterTheTrack() throws {
    let lines = try fixture("adapter-youtube")
    #expect(try replay(lines[...11]).state?.duration == nil)
    #expect(try replay(lines[...12]).state?.duration == 213.061)
}

@Test func aLiveStreamReportsItsRecordingWindowAsItsDuration() throws {
    let lines = try fixture("adapter-youtube")
    let state = try #require(try replay(lines[...28]).state)
    #expect(state.title == "lofi hip hop radio 📚 beats to relax/study to")
    #expect(state.elapsed == 46_790)
    #expect(state.duration == 50_390.010793)
}

@Test func aDiffSettingAKeyToNullRemovesIt() throws {
    var stream = AdapterStream()
    try stream.apply(line(diff: false, #""bundleIdentifier":"com.apple.Music","title":"Song","artist":"Artist","playing":true"#), at: .now)
    #expect(stream.state?.artist == "Artist")
    try stream.apply(line(diff: true, #""artist":null"#), at: .now)
    #expect(stream.state?.artist == nil)
    #expect(stream.state?.title == "Song")
}

@Test func aFullPayloadForgetsKeysItDoesntHave() throws {
    var stream = AdapterStream()
    try stream.apply(line(diff: false, #""bundleIdentifier":"com.apple.Music","title":"One","artist":"Artist","artworkData":"YXJ0""#), at: .now)
    try stream.apply(line(diff: false, #""bundleIdentifier":"com.apple.Music","title":"Two""#), at: .now)
    #expect(stream.state?.title == "Two")
    #expect(stream.state?.artist == nil)
    #expect(stream.state?.artwork == nil)
}

@Test(arguments: [
    #""bundleIdentifier":"com.apple.Music","title":"","playing":true"#,
    #""title":"Song","playing":true"#,
    #""bundleIdentifier":"com.apple.Music","title":["Song"]"#,
])
func aTrackWithoutATitleOrAnAppShowsNothing(payload: String) throws {
    var stream = AdapterStream()
    #expect(try !stream.apply(line(diff: false, payload), at: .now))
    #expect(stream.state == nil)
}

@Test func aTrackWithoutATimestampStartsWhenItArrives() throws {
    let received = epoch(1_792_364_800_000_000)
    var stream = AdapterStream()
    try stream.apply(line(diff: false, #""bundleIdentifier":"com.apple.Music","title":"Song","playing":true,"elapsedTimeMicros":5000000"#), at: received)
    #expect(stream.state?.elapsed(at: received + 1) == 6)
    try stream.apply(line(diff: true, #""artist":"Artist""#), at: received + 10)
    #expect(stream.state?.elapsed(at: received + 1) == 6)
}

@Test func doubleSpeedRunsOnAtTheReportedRate() throws {
    let reported = epoch(1_792_364_800_000_000)
    var stream = AdapterStream()
    try stream.apply(playingLine, at: reported)
    try stream.apply(line(diff: true, #""playbackRate":2"#), at: reported)
    let state = try #require(stream.state)
    #expect(state.rate == 2)
    #expect(state.elapsed(at: reported + 10) == 50)
}

@Test(arguments: [(0, nil, nil), (1, .off, .off), (2, .albums, .one), (3, .songs, .all)] as [(Int, ShuffleMode?, RepeatMode?)])
func shuffleAndRepeatUseMediaRemotesNumbers(number: Int, shuffle: ShuffleMode?, repeatMode: RepeatMode?) throws {
    var stream = AdapterStream()
    try stream.apply(playingLine, at: .now)
    try stream.apply(line(diff: true, #""shuffleMode":3,"repeatMode":2"#), at: .now)
    try stream.apply(line(diff: true, #""shuffleMode":\#(number),"repeatMode":\#(number)"#), at: .now)
    #expect(stream.state?.shuffle == shuffle)
    #expect(stream.state?.repeatMode == repeatMode)
    #expect(stream.state?.title == "Song")
}

@Test func aMalformedLineThrowsAndChangesNothing() throws {
    var stream = AdapterStream()
    try stream.apply(playingLine, at: .now)
    let before = stream.state
    #expect(throws: (any Error).self) { try stream.apply(Data("{\"type\":\"data\",".utf8), at: .now) }
    #expect(stream.state == before)
}

@Test func linesOfAnotherTypeAreIgnored() throws {
    var stream = AdapterStream()
    try stream.apply(playingLine, at: .now)
    #expect(try !stream.apply(Data(#"{"type":"error","diff":false,"payload":{}}"#.utf8), at: .now))
    #expect(stream.state?.title == "Song")
}

@Test(arguments: [
    (.play, ["send", "0"]), (.pause, ["send", "1"]), (.togglePlayPause, ["send", "2"]),
    (.nextTrack, ["send", "4"]), (.previousTrack, ["send", "5"]),
    (.seek(to: 120.5), ["seek", "120500000"]), (.seek(to: -3), ["seek", "0"]),
    (.setShuffle(.off), ["shuffle", "1"]), (.setShuffle(.albums), ["shuffle", "2"]), (.setShuffle(.songs), ["shuffle", "3"]),
    (.setRepeat(.off), ["repeat", "1"]), (.setRepeat(.one), ["repeat", "2"]), (.setRepeat(.all), ["repeat", "3"]),
] as [(PlaybackCommand, [String])])
func commandsBecomeAdapterArguments(command: PlaybackCommand, arguments: [String]) {
    #expect(command.adapterArguments == arguments)
}

private let supportedCommands = #""supportedCommands":[{"id":0,"name":"Play","enabled":true},{"id":24,"enabled":true,"options":{"kMRMediaRemoteCommandInfoCanBeControlledByScrubbingKey":false},"name":"SeekToPlaybackPosition"}]"#

@Test(arguments: [supportedCommands, #""somethingNew":{"nested":{"deeper":[1,null,"two"]}}"#])
func aFieldThatHoldsAListOrAnObjectDoesNotHideTheSong(field: String) throws {
    var stream = AdapterStream()
    let payload = #""bundleIdentifier":"com.apple.Music","title":"Song","playing":true,"# + field
    #expect(try stream.apply(line(diff: false, payload), at: .now))
    #expect(stream.state?.title == "Song")
    #expect(stream.state?.isPlaying == true)
}

@Test func aChangedListKeepsTheSongAndReportsNoChange() throws {
    var stream = AdapterStream()
    try stream.apply(playingLine, at: .now)
    let before = stream.state
    #expect(try !stream.apply(line(diff: true, supportedCommands), at: .now))
    #expect(stream.state == before)
}
