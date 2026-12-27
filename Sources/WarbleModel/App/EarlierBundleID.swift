import Foundation

public struct EarlierBundleID: Sendable {
    public static let movedKey = "movedFromEarlierBundleID"

    public let earlier: String
    public let current: String

    public init?(replacedBy current: String) {
        let base = "com.lorcanwashere.Warble"
        guard current == base || current.hasPrefix(base + ".") else { return nil }
        self.current = current
        earlier = "dev.lorcan.Warble" + current.dropFirst(base.count)
    }

    public func carryOverSettings(in store: UserDefaults = .standard) {
        let settings = Self.settingsToCarry(from: store.persistentDomain(forName: earlier) ?? [:], into: store.persistentDomain(forName: current) ?? [:])
        for (key, value) in settings {
            store.set(value, forKey: key)
        }
    }

    static func settingsToCarry(from earlier: [String: Any], into current: [String: Any]) -> [String: Any] {
        guard current[movedKey] == nil else { return [:] }
        var settings = earlier.filter { current[$0.key] == nil }
        settings[movedKey] = true
        return settings
    }
}
