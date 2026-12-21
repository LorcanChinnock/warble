import Foundation
import Testing
@testable import WarbleModel

private let reported = Date(timeIntervalSinceReferenceDate: 800_000_000)

private func report(
    _ state: String = "playing", title: String = "Song", artist: ScriptValue = .text("Artist"),
    duration: ScriptValue = .number(240), position: Double = 30, artworkURL: ScriptValue = .missing
) -> [ScriptValue] {
    [.text(state), .text(title), artist, .text("Album"), duration, .number(position), .text("songs"), .text("one"), artworkURL]
}

private func state(_ player: ScriptedPlayer, title: String = "Song", playing: Bool) -> PlaybackState {
    PlaybackState(bundleIdentifier: player.bundleIdentifier, title: title, elapsedTimestamp: reported, rate: playing ? 1 : 0)
}

@Test func aPlayingReportIsTheTrackAtItsPosition() throws {
    let state = try #require(PlaybackState(player: .music, report: report(), at: reported))
    #expect(state.bundleIdentifier == "com.apple.Music")
    #expect(state.title == "Song")
    #expect(state.artist == "Artist")
    #expect(state.album == "Album")
    #expect(state.duration == 240)
    #expect(state.elapsed == 30)
    #expect(state.elapsedTimestamp == reported)
    #expect(state.isPlaying)
    #expect(state.shuffle == .songs)
    #expect(state.repeatMode == .one)
}

@Test func aPausedReportHasNoRate() throws {
    let state = try #require(PlaybackState(player: .spotify, report: report("paused"), at: reported))
    #expect(state.bundleIdentifier == "com.spotify.client")
    #expect(!state.isPlaying)
    #expect(state.elapsed(at: reported + 60) == 30)
}

@Test(arguments: [[.text("stopped")], report(title: ""), [.text("playing"), .text("Song")], []] as [[ScriptValue]])
func aStoppedPlayerOrAReportWithoutATitleOrOfAnotherShapeShowsNothing(report: [ScriptValue]) {
    #expect(PlaybackState(player: .music, report: report, at: reported) == nil)
}

@Test func aRadioStreamHasNoDuration() throws {
    let music = try #require(PlaybackState(player: .music, report: report(duration: .missing), at: reported))
    #expect(music.duration == nil)
    let spotify = try #require(PlaybackState(player: .spotify, report: report(duration: .number(0)), at: reported))
    #expect(spotify.duration == nil)
}

@Test(arguments: [.missing, .text("")] as [ScriptValue])
func aMissingOrEmptyArtistIsNil(artist: ScriptValue) throws {
    let state = try #require(PlaybackState(player: .music, report: report(artist: artist), at: reported))
    #expect(state.title == "Song")
    #expect(state.artist == nil)
}

@Test func onlyAReportWithAURLHasArtworkToFetch() {
    let url = "https://i.scdn.co/image/ab67616d0000b273"
    #expect(PlaybackState.artworkURL(in: report(artworkURL: .text(url))) == URL(string: url))
    #expect(PlaybackState.artworkURL(in: report(artworkURL: .text(""))) == nil)
    #expect(PlaybackState.artworkURL(in: report()) == nil)
}

@Test func theSameTrackKeepsItsArtwork() {
    let song = state(.music, playing: true)
    #expect(song.isSameTrack(as: state(.music, playing: false)))
    #expect(!song.isSameTrack(as: state(.music, title: "Next", playing: true)))
    #expect(!song.isSameTrack(as: state(.spotify, playing: true)))
    #expect(!song.isSameTrack(as: nil))
}

@Test func aSpotifyAdHasNoArtworkAndDoesNotKeepTheSongsArt() throws {
    let ad = [ScriptValue.text("playing"), .text("Where Halloween comes Alive"), .text(""), .text(""), .number(30), .number(0),
              .text("songs"), .text("one"), .missing]
    let adState = try #require(PlaybackState(player: .spotify, report: ad, at: reported))
    let song = try #require(PlaybackState(player: .spotify, report: report(), at: reported))
    #expect(PlaybackState.artworkURL(in: ad) == nil)
    #expect(!song.isSameTrack(as: adState))
}

@Test func eachScriptTellsItsPlayerByBundleIDWithATimeout() {
    for player in ScriptedPlayer.allCases {
        for script in [player.stateScript, player.script(for: .togglePlayPause)] {
            #expect(script.hasPrefix("with timeout of 5 seconds\n"))
            #expect(script.contains(#"tell application id "\#(player.bundleIdentifier)""#))
            #expect(script.hasSuffix("end timeout"))
        }
    }
}

@Test(arguments: [
    (.music, .previousTrack, "\n        previous track\n"),
    (.music, .seek(to: 61.5), "set player position to 61.5\n"),
    (.music, .seek(to: -3), "set player position to 0.0\n"),
    (.music, .setRepeat(.all), "set song repeat to all\n"),
    (.music, .setShuffle(.albums), "set shuffle mode to albums\n        set shuffle enabled to true\n"),
    (.spotify, .setShuffle(.albums), "set shuffling to true\n"),
    (.spotify, .setRepeat(.all), "set repeating to true\n"),
    (.spotify, .setRepeat(.one), "set repeating to false\n"),
    (.spotify, .setRepeat(.off), "set repeating to false\n"),
] as [(ScriptedPlayer, PlaybackCommand, String)])
func commandsUseEachPlayersOwnTerms(player: ScriptedPlayer, command: PlaybackCommand, fragment: String) {
    #expect(player.script(for: command).contains(fragment))
}

@Test func onlyMusicNeedsAScriptForArtwork() {
    #expect(ScriptedPlayer.music.artworkScript?.contains("raw data of artwork 1 of current track") == true)
    #expect(ScriptedPlayer.music.artworkScript?.contains("if (count of artworks of current track) is 0 then return missing value\n") == true)
    #expect(ScriptedPlayer.spotify.artworkScript == nil)
}

@Test func aPlayingPlayerIsFollowedOverAPausedOneThatChangedLater() {
    var players = ScriptedNowPlaying()
    players.update(.music, state(.music, playing: true), at: reported)
    players.update(.spotify, state(.spotify, playing: false), at: reported.addingTimeInterval(1))
    #expect(players.current?.bundleIdentifier == "com.apple.Music")
}

@Test func aNewSongInThePlayerThatStartedFirstDoesntTakeTheNotch() {
    var players = ScriptedNowPlaying()
    players.update(.music, state(.music, playing: true), at: reported)
    players.update(.spotify, state(.spotify, playing: true), at: reported.addingTimeInterval(1))
    players.update(.music, state(.music, title: "Next", playing: true), at: reported.addingTimeInterval(2))
    #expect(players.current == state(.spotify, playing: true))
    players.update(.spotify, state(.spotify, title: "Next", playing: true), at: reported.addingTimeInterval(3))
    #expect(players.current == state(.spotify, title: "Next", playing: true))
}

@Test func aPlayerThatQuitsHandsBackToTheOther() {
    var players = ScriptedNowPlaying()
    players.update(.music, state(.music, playing: false), at: reported)
    players.update(.spotify, state(.spotify, playing: true), at: reported.addingTimeInterval(1))
    players.update(.spotify, nil, at: reported.addingTimeInterval(2))
    #expect(players.current?.bundleIdentifier == "com.apple.Music")
    #expect(players.state(of: .spotify) == nil)
    players.update(.music, nil, at: reported.addingTimeInterval(3))
    #expect(players.current == nil)
}
