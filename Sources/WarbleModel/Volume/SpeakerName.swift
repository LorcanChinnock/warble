public enum SpeakerName {
    public static func shortenings(of name: String) -> [String] {
        let shorter = stride(from: name.count - 1, through: 1, by: -1).compactMap { length in
            let start = name.prefix(length)
            return start.last == " " ? nil : "\(start)…"
        }
        return [name] + shorter
    }
}
