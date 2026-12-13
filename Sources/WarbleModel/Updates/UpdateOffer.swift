import Foundation

public struct UpdateOffer: Equatable, Sendable {
    public enum Stage: Equatable, Sendable {
        case notDownloaded
        case downloaded
        case installing
    }

    public var version: String
    public var build: String
    public var installedVersion: String
    public var installedBuild: String
    public var stage: Stage
    public var downloadSize: UInt64?
    public var isCritical: Bool
    public var isMajorUpgrade: Bool
    public var isInformationOnly: Bool

    public init(
        version: String, build: String, installedVersion: String, installedBuild: String, stage: Stage = .notDownloaded,
        downloadSize: UInt64? = nil, isCritical: Bool = false, isMajorUpgrade: Bool = false, isInformationOnly: Bool = false
    ) {
        self.version = version
        self.build = build
        self.installedVersion = installedVersion
        self.installedBuild = installedBuild
        self.stage = stage
        self.downloadSize = downloadSize.flatMap { $0 > 0 ? $0 : nil }
        self.isCritical = isCritical
        self.isMajorUpgrade = isMajorUpgrade
        self.isInformationOnly = isInformationOnly
    }

    public var versions: (new: String, installed: String) {
        guard version == installedVersion else {
            return (version, installedVersion)
        }
        return ("\(version) (\(build))", "\(installedVersion) (\(installedBuild))")
    }

    public var isDownloaded: Bool {
        stage != .notDownloaded && !isInformationOnly
    }

    public var message: UpdateOfferMessage {
        if isInformationOnly {
            return .installedOnly
        }
        if stage == .notDownloaded, let downloadSize {
            return .downloadAndRelaunch(size: downloadSize)
        }
        return .relaunch
    }
}

public enum UpdateOfferMessage: Equatable, Sendable {
    case downloadAndRelaunch(size: UInt64)
    case relaunch
    case installedOnly
}

public struct UpdateOfferButtons: Equatable, Sendable {
    public enum Install: Equatable, Sendable {
        case installAndRelaunch
        case learnMore
    }

    public enum Later: Equatable, Sendable {
        case hidden
        case remindTomorrow
        case installOnQuit
    }

    public var install: Install
    public var later: Later
    public var showsSkip: Bool
    public var showsAutomaticInstall: Bool

    public init(offer: UpdateOffer, automaticallyChecks: Bool, allowsAutomaticUpdates: Bool) {
        install = offer.isInformationOnly ? .learnMore : .installAndRelaunch
        let mustInstall = offer.isCritical && !offer.isMajorUpgrade
        showsSkip = !mustInstall
        if mustInstall {
            later = .hidden
        } else if offer.stage == .installing {
            later = .installOnQuit
        } else {
            later = automaticallyChecks ? .remindTomorrow : .hidden
        }
        showsAutomaticInstall = allowsAutomaticUpdates && !offer.isInformationOnly
    }
}

public struct UpdateDownloadProgress: Equatable, Sendable {
    public private(set) var received: UInt64 = 0
    public private(set) var expected: UInt64?
    private var started: Date?

    public init() {}

    public mutating func expect(_ length: UInt64) {
        expected = length > 0 ? length : nil
    }

    public mutating func receive(_ length: UInt64, at now: Date) {
        if started == nil, length > 0 {
            started = now
        }
        received += length
    }

    public var fraction: Double? {
        guard let expected, expected > 0 else {
            return nil
        }
        return min(Double(received) / Double(expected), 1)
    }

    public var total: UInt64? {
        expected.map { max($0, received) }
    }

    public func secondsLeft(now: Date) -> Int? {
        guard let started, let expected, received < expected else {
            return nil
        }
        let elapsed = now.timeIntervalSince(started)
        guard elapsed >= 1, received > 0 else {
            return nil
        }
        let rate = Double(received) / elapsed
        return max(1, Int((Double(expected - received) / rate).rounded(.up)))
    }
}

public enum UpdatePhase: Equatable, Sendable {
    case checking
    case offer
    case downloading
    case preparing(Double)
    case ready
    case installing
    case installedWhileRunning(version: String)
    case askToCheck
    case noUpdate(NoUpdate)
    case failed(UpdateFailure)

    public var closing: UpdateClose {
        switch self {
        case .checking: .cancel
        case .offer: .remindLater
        case .downloading, .preparing: .hide
        case .ready: .installOnQuit
        case .installing: .refuse
        case .installedWhileRunning: .later
        case .askToCheck: .declineChecks
        case .noUpdate, .failed: .acknowledge
        }
    }

    public var isDownloading: Bool {
        switch self {
        case .downloading, .preparing: true
        default: false
        }
    }

    public var width: Double {
        self == .offer ? 540 : 500
    }
}

public enum UpdateClose: Equatable, Sendable {
    case cancel
    case remindLater
    case hide
    case installOnQuit
    case later
    case refuse
    case declineChecks
    case acknowledge
}

public enum NoUpdate: Equatable, Sendable {
    case newest
    case needsNewerSystem

    public init(sparkleReason: Int?) {
        self = sparkleReason == Self.systemIsTooOld ? .needsNewerSystem : .newest
    }

    private static let systemIsTooOld = 3
}
