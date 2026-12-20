import Foundation
import Testing
@testable import WarbleCore

@Test(arguments: [
    ("spotify:track:4cOdK2wGLETKBW3PvgPWqT", "4cOdK2wGLETKBW3PvgPWqT"),
    ("spotify:episode:4cOdK2wGLETKBW3PvgPWqT", nil),
    ("spotify:ad:4cOdK2wGLETKBW3PvgPWqT", nil),
    ("", nil),
] as [(String, String?)])
func onlyASpotifyTrackHasATrackID(uri: String, trackID: String?) {
    #expect(ArtistPage.spotifyTrackID(uri) == trackID)
}

@Test func theFirstArtistOnASpotifyTrackPageOpensInSpotify() {
    let html = """
    <meta property="og:title" content="Never Gonna Give You Up"/><meta name="music:musician" \
    content="https://open.spotify.com/artist/0gxyHStUsqpMadRV0Di1Qt"/><meta name="music:musician_description" \
    content="Rick Astley"/><meta name="music:musician" content="https://open.spotify.com/artist/second"/>
    """
    #expect(ArtistPage.spotifyArtist(inTrackPage: html) == URL(string: "spotify:artist:0gxyHStUsqpMadRV0Di1Qt"))
    #expect(ArtistPage.spotifyArtist(inTrackPage: "<html></html>") == nil)
}

@Test(arguments: [
    "https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=42s",
    "https://music.youtube.com/watch?v=dQw4w9WgXcQ&list=RD",
    "https://youtu.be/dQw4w9WgXcQ",
])
func aYouTubeVideoIsLookedUpByItsID(tab: String) throws {
    let expected = URL(string: "https://www.youtube.com/oembed?format=json&url=https%3A%2F%2Fwww.youtube.com%2Fwatch%3Fv%3DdQw4w9WgXcQ")
    let url = try #require(URL(string: tab))
    #expect(ArtistPage.oEmbedURL(for: url) == expected)
}

@Test(arguments: [
    "https://www.youtube.com/",
    "https://www.youtube.com/@RickAstleyYT",
    "https://soundcloud.com/artist/song",
    "https://www.youtube.com/watch?v=a%26b",
])
func pagesThatAreNotYouTubeVideosAreNotLookedUp(tab: String) throws {
    let url = try #require(URL(string: tab))
    #expect(ArtistPage.oEmbedURL(for: url) == nil)
}

@Test func theChannelIsTheOEmbedAuthorOnYouTube() {
    let response = Data(#"{"title":"Never Gonna Give You Up","author_name":"Rick Astley","author_url":"https://www.youtube.com/@RickAstleyYT"}"#.utf8)
    #expect(ArtistPage.channel(inOEmbed: response) == URL(string: "https://www.youtube.com/@RickAstleyYT"))
    #expect(ArtistPage.channel(inOEmbed: Data(#"{"author_url":"https://example.com/@x"}"#.utf8)) == nil)
    #expect(ArtistPage.channel(inOEmbed: Data("not json".utf8)) == nil)
}
