import Foundation

public enum TrackTitle {
    public enum Line: Equatable, Sendable {
        case titleAndArtist(title: String, artist: String)
        case title(String)
        case faded(String)

        public var isCut: Bool {
            if case .faded = self { true } else { false }
        }
    }

    private static let tagWords: Set<String> = [
        "feat", "ft", "featuring", "live", "official", "remaster", "remastered", "mono", "stereo", "lyrics", "lyric",
        "audio", "video", "hd", "hq", "deluxe", "bonus", "explicit", "clean", "single", "radio",
    ]
    private static let dashTags = [
        "live at", "live in", "live from", "live on", "mono", "stereo", "single version", "radio edit", "radio mix",
        "deluxe", "bonus track",
    ]
    private static let dashes = [" - ", " – ", " — "]

    public static func trimmed(_ title: String) -> String {
        var result = title.trimmingCharacters(in: .whitespaces)
        while let shorter = withoutLastTag(result), !shorter.isEmpty {
            result = shorter
        }
        return result
    }

    public static func line(title: String, artist: String?, width: Double, measure: (String) -> Double) -> Line {
        let title = trimmed(title)
        if let artist = artist?.trimmingCharacters(in: .whitespaces), !artist.isEmpty {
            if measure("\(title)  \(artist)") <= width {
                return .titleAndArtist(title: title, artist: artist)
            }
        }
        return measure(title) <= width ? .title(title) : .faded(title)
    }

    public static func copyText(title: String, artist: String?) -> String? {
        let title = trimmed(title)
        guard !title.isEmpty else { return nil }
        if let artist = artist?.trimmingCharacters(in: .whitespaces), !artist.isEmpty {
            return "\(title) – \(artist)"
        }
        return title
    }

    private static func withoutLastTag(_ title: String) -> String? {
        if let close = title.last, let open = ["(": ")", "[": "]"].first(where: { $0.value == String(close) })?.key,
           let start = title.lastIndex(of: Character(open))
        {
            let body = title[title.index(after: start)..<title.index(before: title.endIndex)]
            return isBracketTag(body) ? String(title[..<start]).trimmingCharacters(in: .whitespaces) : nil
        }
        for dash in dashes {
            if let range = title.range(of: dash, options: .backwards) {
                let tail = title[range.upperBound...]
                if isDashTag(tail) {
                    return String(title[..<range.lowerBound]).trimmingCharacters(in: .whitespaces)
                }
            }
        }
        return nil
    }

    private static func isBracketTag(_ body: Substring) -> Bool {
        let lower = body.lowercased()
        let first = lower.split { !$0.isLetter }.first.map(String.init)
        return lower.contains("remaster") || first.map(tagWords.contains) == true
    }

    private static func isDashTag(_ tail: Substring) -> Bool {
        let lower = tail.lowercased().trimmingCharacters(in: .whitespaces)
        return lower.contains("remaster") || dashTags.contains { lower == $0 || lower.hasPrefix($0 + " ") }
    }
}
