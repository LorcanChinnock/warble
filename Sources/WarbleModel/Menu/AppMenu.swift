import Foundation

public enum AppMenuItem: Equatable, Sendable {
    case openNotch(enabled: Bool)
    case openApp
    case copySong
    case update(UpdateMenuItem)
    case settings
    case quit
    case separator
}

public enum UpdateMenuItem: Equatable, Sendable {
    case check(enabled: Bool)
    case waiting(version: String)
    case downloading(version: String, percent: Int?)

    public init(pendingVersion: String?, canCheck: Bool, phase: UpdatePhase?, version: String, fraction: Double?) {
        switch phase {
        case .downloading:
            self = .downloading(version: version, percent: fraction.map { Int(($0 * 100).rounded(.down)) })
            return
        case .preparing:
            self = .downloading(version: version, percent: 100)
            return
        default:
            break
        }
        if let pendingVersion {
            self = .waiting(version: pendingVersion)
        } else {
            self = .check(enabled: canCheck)
        }
    }

    public var isEnabled: Bool {
        if case .check(let enabled) = self {
            return enabled
        }
        return true
    }

    public var hasDot: Bool {
        if case .waiting = self {
            return true
        }
        return false
    }
}

public enum AppMenu {
    public static func items(update: UpdateMenuItem, canOpenNotch: Bool) -> [AppMenuItem] {
        [.openNotch(enabled: canOpenNotch), .separator] + shared(update: update)
    }

    private static func shared(update: UpdateMenuItem) -> [AppMenuItem] {
        [.settings, .update(update), .separator, .quit]
    }

    public static func items(update: UpdateMenuItem, openApp: Bool, copySong: Bool) -> [AppMenuItem] {
        var song: [AppMenuItem] = []
        if openApp {
            song.append(.openApp)
        }
        if copySong {
            song.append(.copySong)
        }
        return (song.isEmpty ? [] : song + [.separator]) + shared(update: update)
    }
}
