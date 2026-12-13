import Foundation
import WarbleModel

public enum UpdateWindowLabel {
    public static func offerTitle(_ offer: UpdateOffer) -> String {
        offer.isDownloaded ? String(localized: "Warble \(offer.versions.new) is ready") : String(localized: "Warble \(offer.versions.new) is available")
    }

    public static func offerMessage(_ offer: UpdateOffer) -> String {
        let installed = offer.versions.installed
        switch offer.message {
        case .downloadAndRelaunch(let size):
            let size = ByteCountFormatter.string(fromByteCount: Int64(clamping: size), countStyle: .file)
            return String(localized: "You have \(installed). The download is \(size), and Warble quits and reopens to finish, which takes a few seconds.")
        case .relaunch:
            return String(localized: "You have \(installed). Warble quits and reopens to finish, which takes a few seconds.")
        case .installedOnly:
            return String(localized: "You have \(installed).")
        }
    }

    public static func downloaded(_ progress: UpdateDownloadProgress) -> String {
        guard let total = progress.total else {
            return ByteCountFormatter.string(fromByteCount: Int64(clamping: progress.received), countStyle: .file)
        }
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowedUnits = total >= 1_000_000_000 ? .useGB : total >= 1_000_000 ? .useMB : .useKB
        formatter.zeroPadsFractionDigits = true
        formatter.includesUnit = false
        let received = formatter.string(fromByteCount: Int64(clamping: progress.received))
        formatter.includesUnit = true
        let whole = formatter.string(fromByteCount: Int64(clamping: total))
        return String(localized: "\(received) of \(whole)", comment: "How much of an update has downloaded: “3.2 of 6.0 MB”.")
    }

    public static func timeLeft(seconds: Int) -> String {
        let duration = Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide, maximumUnitCount: 1))
        return String(localized: "About \(duration) left", comment: "Time until an update finishes downloading: “About 5 seconds left”.")
    }

    public static func downloadingTitle(version: String) -> String {
        String(localized: "Downloading Warble \(version)")
    }

    public static func readyTitle(version: String) -> String {
        String(localized: "Warble \(version) is downloaded")
    }

    public static func installingTitle(version: String) -> String {
        String(localized: "Installing Warble \(version)")
    }

    public static func installedTitle(version: String) -> String {
        String(localized: "Warble \(version) is installed")
    }

    public static func noUpdateTitle(_ reason: NoUpdate) -> String {
        switch reason {
        case .newest: String(localized: "Warble is up to date")
        case .needsNewerSystem: String(localized: "There's no update for this version of macOS")
        case .notForThisMac: String(localized: "There's no update for this Mac")
        }
    }

    public static func noUpdateMessage(_ reason: NoUpdate, version: String) -> String {
        switch reason {
        case .newest: String(localized: "\(version) is the newest version.", comment: "The number is a version of Warble: “1.0.0 is the newest version.”")
        case .needsNewerSystem: String(localized: "A newer Warble is out, but it needs a later version of macOS.")
        case .notForThisMac: String(localized: "A newer Warble is out, but it doesn't run on this Mac.")
        }
    }

    public static func failedTitle(_ failure: UpdateFailure) -> String {
        switch failure {
        case .unreachable: String(localized: "Couldn't check for updates")
        case .install: String(localized: "Couldn't install the update")
        }
    }

    public static func notesName(version: String) -> String {
        String(localized: "What's new in \(version)")
    }
}

public extension ReleaseNotes.Kind {
    var label: String? {
        switch self {
        case .new: String(localized: "New", comment: "Release notes: the group of new features.")
        case .fixed: String(localized: "Fixed", comment: "Release notes: the group of bug fixes.")
        case .faster: String(localized: "Faster", comment: "Release notes: the group of speed improvements.")
        case .other(let heading): heading
        case .untitled: nil
        }
    }
}
