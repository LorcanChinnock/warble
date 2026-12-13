public enum SpeakerName {
    public static func shortenings(of name: String) -> [String] {
        let shorter = stride(from: name.count - 1, through: 1, by: -1).map { length in
            String(name.prefix(length)).trimmingTrailingSpaces + "…"
        }
        return [name] + shorter
    }
}

private extension String {
    var trimmingTrailingSpaces: String {
        String(reversed().drop { $0 == " " }.reversed())
    }
}
