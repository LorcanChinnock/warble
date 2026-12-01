import Foundation

public struct ReleaseNotes: Equatable, Sendable {
    public struct Version: Equatable, Sendable {
        public var version: String?
        public var groups: [Group]

        public init(version: String?, groups: [Group]) {
            self.version = version
            self.groups = groups
        }
    }

    public struct Group: Equatable, Sendable {
        public var kind: Kind
        public var items: [String]

        public init(kind: Kind, items: [String]) {
            self.kind = kind
            self.items = items
        }
    }

    public enum Kind: Equatable, Sendable {
        case new
        case fixed
        case faster
        case other(String)
        case untitled
    }

    public enum Format: Sendable {
        case markdown
        case html
        case plainText
    }

    public var versions: [Version]

    public init(versions: [Version]) {
        self.versions = versions
    }

    public var isEmpty: Bool {
        versions.allSatisfy { $0.groups.isEmpty }
    }

    public var showsVersions: Bool {
        versions.count > 1
    }

    public var rows: Int {
        versions.reduce(0) { count, version in
            let heading = showsVersions && version.version != nil ? 1 : 0
            return count + heading + version.groups.reduce(0) { $0 + ($1.kind == .untitled ? 0 : 1) + $1.items.count }
        }
    }

    public static let scrollingRows = 10

    public var scrolls: Bool {
        rows > Self.scrollingRows
    }

    public static func format(sparkle: String?) -> Format {
        switch sparkle {
        case "markdown": .markdown
        case "plain-text": .plainText
        default: .html
        }
    }

    public static func format(mimeType: String?, pathExtension: String?) -> Format {
        let mime = mimeType?.lowercased() ?? ""
        let ext = pathExtension?.lowercased() ?? ""
        if mime == "text/markdown" || ext == "md" || ext == "markdown" {
            return .markdown
        }
        if mime == "text/plain" || ext == "txt" {
            return .plainText
        }
        return .html
    }

    public init(_ notes: String, format: Format) {
        switch format {
        case .html:
            let items = Self.htmlItems(notes).map(Self.clean).filter { !$0.isEmpty }
            versions = items.isEmpty ? [] : [Version(version: nil, groups: [Group(kind: .untitled, items: items)])]
        case .markdown, .plainText:
            versions = Self.markdownVersions(notes)
        }
    }

    public func since(_ installed: String) -> ReleaseNotes {
        let installed = Self.normalised(installed)
        guard let index = versions.firstIndex(where: { $0.version.map(Self.normalised) == installed }) else {
            return self
        }
        return ReleaseNotes(versions: Array(versions[..<index]))
    }

    private static func markdownVersions(_ notes: String) -> [Version] {
        var versions: [Version] = []
        var version = Version(version: nil, groups: [])
        var group: Group?

        func endGroup() {
            if let group, !group.items.isEmpty {
                version.groups.append(group)
            }
            group = nil
        }
        func endVersion() {
            endGroup()
            if !version.groups.isEmpty {
                versions.append(version)
            }
        }

        for line in notes.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if let heading = heading(trimmed, level: 2) {
                endVersion()
                version = Version(version: versionName(heading), groups: [])
            } else if let heading = heading(trimmed, level: 3) {
                endGroup()
                group = Group(kind: kind(heading), items: [])
            } else if let item = bulletText(trimmed).map(clean), !item.isEmpty {
                if group == nil {
                    group = Group(kind: .untitled, items: [])
                }
                group?.items.append(item)
            }
        }
        endVersion()
        return versions
    }

    private static func heading(_ line: String, level: Int) -> String? {
        let marker = String(repeating: "#", count: level) + " "
        guard line.hasPrefix(marker) else {
            return nil
        }
        return String(line.dropFirst(marker.count)).trimmingCharacters(in: .whitespaces)
    }

    private static func versionName(_ heading: String) -> String? {
        var text = heading
        if text.hasPrefix("["), let close = text.firstIndex(of: "]") {
            text = String(text[text.index(after: text.startIndex)..<close])
        }
        return text.split(separator: " ").first.map(String.init)
    }

    private static func kind(_ heading: String) -> Kind {
        switch heading.lowercased() {
        case "features": .new
        case "bug fixes": .fixed
        case "performance improvements": .faster
        default: .other(heading)
        }
    }

    private static func normalised(_ version: String) -> String {
        version.hasPrefix("v") ? String(version.dropFirst()) : version
    }

    private static func bulletText(_ line: String) -> String? {
        for marker in ["* ", "- ", "+ ", "• "] where line.hasPrefix(marker) {
            return String(line.dropFirst(marker.count))
        }
        return nil
    }

    private static func htmlItems(_ html: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: "<li[^>]*>(.*?)</li>", options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
            return []
        }
        let range = NSRange(html.startIndex..., in: html)
        return regex.matches(in: html, range: range).compactMap { match in
            Range(match.range(at: 1), in: html).map { decodeEntities(replacing("<[^>]+>", in: String(html[$0]), with: "")) }
        }
    }

    private static func clean(_ item: String) -> String {
        var text = item
        text = replacing(#"\[([^\]]*)\]\([^)]*\)"#, in: text, with: "$1")
        text = replacing(#"(\s*\((#\d+|[0-9a-f]{7,40})(,\s*(#\d+|[0-9a-f]{7,40}))*\))+\s*$"#, in: text, with: "")
        text = replacing(#"^\*\*[^*]+:\*\*\s*"#, in: text, with: "")
        text = text.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "`", with: "")
        text = replacing(#"\s+"#, in: text, with: " ").trimmingCharacters(in: .whitespaces)
        guard let first = text.first else {
            return text
        }
        return first.uppercased() + text.dropFirst()
    }

    private static func decodeEntities(_ text: String) -> String {
        let entities = [("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'"), ("&apos;", "'"), ("&nbsp;", " "), ("&amp;", "&")]
        return entities.reduce(text) { $0.replacingOccurrences(of: $1.0, with: $1.1) }
    }

    private static func replacing(_ pattern: String, in text: String, with template: String) -> String {
        text.replacingOccurrences(of: pattern, with: template, options: .regularExpression)
    }
}
