import Foundation

public enum UpdateCheckResult: Equatable, Sendable {
    case upToDate
    case found(version: String)
    case failed(UpdateFailure)
}

public enum UpdateFailure: Equatable, Sendable {
    case unreachable
    case install

    public init(sparkleCode: Int?) {
        switch sparkleCode {
        case .some(2000), .some(3000..<5000):
            self = .install
        default:
            self = .unreachable
        }
    }
}

public enum UpdateStatus: Equatable, Sendable {
    case off
    case checking
    case available(version: String, isDownloaded: Bool)
    case upToDate(checked: Date?)
    case failed(UpdateFailure)
    case lastChecked(Date)
    case notChecked

    public init(hasFeed: Bool, isChecking: Bool, pendingVersion: String?, downloadedVersion: String?, lastResult: UpdateCheckResult?, lastCheck: Date?) {
        guard hasFeed else {
            self = .off
            return
        }
        if isChecking {
            self = .checking
            return
        }
        if let pendingVersion {
            self = .available(version: pendingVersion, isDownloaded: pendingVersion == downloadedVersion)
            return
        }
        switch lastResult {
        case .found(let version):
            self = .available(version: version, isDownloaded: version == downloadedVersion)
        case .upToDate:
            self = .upToDate(checked: lastCheck)
        case .failed(let failure):
            self = .failed(failure)
        case nil:
            self = lastCheck.map { .lastChecked($0) } ?? .notChecked
        }
    }

    public var availableVersion: String? {
        if case .available(let version, _) = self {
            return version
        }
        return nil
    }
}

public enum CheckDay: Equatable, Sendable {
    case today
    case yesterday
    case earlier

    public init(_ date: Date, now: Date, calendar: Calendar) {
        if calendar.isDate(date, inSameDayAs: now) {
            self = .today
        } else if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            self = .yesterday
        } else {
            self = .earlier
        }
    }
}

public struct UpdateSwitches: Equatable, Sendable {
    public var checks: Bool
    public var canChangeChecks: Bool
    public var installs: Bool
    public var canChangeInstalls: Bool
}

extension UpdateSwitches {
    public init(hasFeed: Bool, checksAutomatically: Bool, downloadsAutomatically: Bool) {
        canChangeChecks = hasFeed
        checks = hasFeed && checksAutomatically
        canChangeInstalls = checks
        installs = checks && downloadsAutomatically
    }
}
