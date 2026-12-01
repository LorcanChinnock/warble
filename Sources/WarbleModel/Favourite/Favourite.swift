import Foundation

public struct Favourite: Feature {
    public static let music = "com.apple.Music"

    public struct Track: Equatable, Sendable {
        public var title: String
        public var artist: String?
        public var album: String?

        public init(title: String, artist: String? = nil, album: String? = nil) {
            self.title = title
            self.artist = artist
            self.album = album
        }

        init?(_ playback: PlaybackState?) {
            guard let playback, playback.bundleIdentifier == Favourite.music, !playback.title.isEmpty else { return nil }
            self.init(title: playback.title, artist: playback.artist, album: playback.album)
        }
    }

    public struct Ask: Equatable, Sendable {
        public var track: Track
        public var number: Int

        public init(track: Track, number: Int) {
            self.track = track
            self.number = number
        }
    }

    var track: Track?
    var isFavourited: Bool?
    var readWhileOpen: Track?
    var asked = 0

    public init() {}

    var deadline: Date? { nil }

    mutating func reduce(_ action: AppAction, shared: SharedState, at now: Date) -> [AppEffect] {
        switch action {
        case .favouriteAnswered(let value, let ask):
            guard ask.number == asked, ask.track == Track(shared.playback) else { return [] }
            track = ask.track
            isFavourited = value
        case .toggleFavourite:
            guard let current = Track(shared.playback), current == track, let favourited = isFavourited else { return [] }
            isFavourited = !favourited
            asked += 1
            return [.setFavourite(!favourited, Ask(track: current, number: asked))]
        default:
            break
        }
        return []
    }

    mutating func follow(_ shared: SharedState, cardOpen: Bool) -> [AppEffect] {
        guard cardOpen, shared.showsPlayback, let current = Track(shared.playback) else {
            if !cardOpen { readWhileOpen = nil }
            return []
        }
        guard readWhileOpen != current else { return [] }
        readWhileOpen = current
        asked += 1
        return [.readFavourite(Ask(track: current, number: asked))]
    }

    func shown(_ shared: SharedState) -> Bool? {
        guard let current = Track(shared.playback), current == track else { return nil }
        return isFavourited
    }
}

extension Favourite {
    public static func readScript(title: String) -> String {
        tellMusic(about: title, "return favorited of current track")
    }

    public static func setScript(_ favourited: Bool, title: String) -> String {
        tellMusic(about: title, """
        set favorited of current track to \(favourited)
        return favorited of current track
        """)
    }

    private static func tellMusic(about title: String, _ body: String) -> String {
        let quoted = title.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
        return """
        with timeout of 5 seconds
            tell application id "\(music)"
                if player state is stopped then error "Nothing is playing" number -1728
                if name of current track is not "\(quoted)" then error "Another track is playing" number -1728
                \(body.replacingOccurrences(of: "\n", with: "\n        "))
            end tell
        end timeout
        """
    }
}
