import AppKit
import Observation
import os
import Sparkle
import WarbleModel

private let log = Logger.warble("update")

@MainActor
@Observable
final class Updater: NSObject {
    private(set) var pendingVersion: String?
    private(set) var downloadedVersion: String?
    private(set) var canCheckForUpdates = false
    private(set) var isChecking = false
    private(set) var canCancelCheck = false
    private(set) var lastCheckResult: UpdateCheckResult?
    private(set) var lastCheckDate: Date?
    let isEnabled = !((Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") as? String) ?? "").isEmpty

    @ObservationIgnored private var updater: SPUUpdater!
    @ObservationIgnored private var driver: UpdateUserDriver!
    @ObservationIgnored private var canCheckObservation: NSKeyValueObservation?
    @ObservationIgnored private var lastCheckObservation: NSKeyValueObservation?
    @ObservationIgnored private var checksAgain = false
    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"

    override init() {
        super.init()
        driver = UpdateUserDriver(owner: self)
        updater = SPUUpdater(hostBundle: .main, applicationBundle: .main, userDriver: driver, delegate: self)
        driver.updater = updater
        canCheckObservation = updater.observe(\.canCheckForUpdates, options: [.initial, .new]) { [weak self] _, _ in
            MainActor.assumeIsolated {
                guard let self else {
                    return
                }
                self.canCheckForUpdates = self.updater.canCheckForUpdates
            }
        }
        lastCheckObservation = updater.observe(\.lastUpdateCheckDate, options: [.initial, .new]) { [weak self] _, _ in
            MainActor.assumeIsolated {
                guard let self else {
                    return
                }
                self.lastCheckDate = self.updater.lastUpdateCheckDate
            }
        }
        if isEnabled {
            start()
        }
        #if DEBUG
        if UserDefaults.standard.string(forKey: "updateStatusPreview") == "ready" {
            pendingVersion = "0.2.0"
        }
        if let preview = UserDefaults.standard.string(forKey: "updateWindowPreview") {
            DispatchQueue.main.async { [driver] in driver?.preview(preview) }
        }
        #endif
    }

    private func start() {
        do {
            try updater.start()
        } catch {
            log.error("The updater didn't start: \(error.localizedDescription, privacy: .public)")
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1))
                Self.warn(String(localized: "Couldn't check for updates"), String(localized: "Install the latest Warble from the website to get updates again."))
            }
        }
    }

    var automaticallyChecks: Bool {
        get {
            access(keyPath: \.automaticallyChecks)
            return updater.automaticallyChecksForUpdates
        }
        set {
            withMutation(keyPath: \.automaticallyChecks) {
                updater.automaticallyChecksForUpdates = newValue
            }
            log.notice("Automatic update checks \(newValue ? "on" : "off")")
        }
    }

    var automaticallyDownloads: Bool {
        get {
            access(keyPath: \.automaticallyDownloads)
            return updater.automaticallyDownloadsUpdates
        }
        set {
            withMutation(keyPath: \.automaticallyDownloads) {
                updater.automaticallyDownloadsUpdates = newValue
            }
            log.notice("Automatic update downloads \(newValue ? "on" : "off")")
        }
    }

    var status: UpdateStatus {
        #if DEBUG
        if let preview = Self.previewStatus {
            return preview
        }
        #endif
        return UpdateStatus(hasFeed: isEnabled, isChecking: isChecking, pendingVersion: pendingVersion, downloadedVersion: downloadedVersion, lastResult: lastCheckResult, lastCheck: lastCheckDate)
    }

    var menuItem: UpdateMenuItem {
        let model = driver.model
        let phase = model.phase
        let downloading = phase.isDownloading
        return UpdateMenuItem(
            pendingVersion: pendingVersion, canCheck: canCheckForUpdates, phase: downloading ? phase : nil,
            version: model.version, fraction: downloading ? model.download.fraction : nil
        )
    }

    var switches: UpdateSwitches {
        UpdateSwitches(hasFeed: isEnabled, checksAutomatically: automaticallyChecks, downloadsAutomatically: automaticallyDownloads)
    }

    #if DEBUG
    private static let previewStatus: UpdateStatus? = switch UserDefaults.standard.string(forKey: "updateStatusPreview") {
    case "checking": .checking
    case "ready": .available(version: "0.2.0", isDownloaded: false)
    case "downloaded": .available(version: "0.2.0", isDownloaded: true)
    case "upToDate": .upToDate(checked: .now.addingTimeInterval(-3600))
    case "lastChecked": .lastChecked(.now.addingTimeInterval(-26 * 3600))
    case "failed": .failed(.unreachable)
    case "failedInstall": .failed(.install)
    case "off": .off
    default: nil
    }
    #endif

    func checkForUpdates() {
        NSApp.activate()
        updater.checkForUpdates()
    }

    func cancelCheck() {
        driver.cancelCheck()
    }

    func updateShown(version: String, isDownloaded: Bool, userInitiated: Bool) {
        downloadedVersion = isDownloaded ? version : nil
        if !userInitiated {
            pendingVersion = version
        }
    }

    func updateGotAttention() {
        pendingVersion = nil
    }

    func updateSessionEnded() {
        pendingVersion = nil
    }

    func checkWindowChanged() {
        let can = driver?.canCancelCheck ?? false
        if canCancelCheck != can {
            canCancelCheck = can
        }
    }
}

extension Updater: SPUUpdaterDelegate {
    nonisolated func updater(_ updater: SPUUpdater, mayPerform updateCheck: SPUUpdateCheck) throws {
        MainActor.assumeIsolated {
            isChecking = true
        }
    }

    nonisolated func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        let version = item.displayVersionString
        MainActor.assumeIsolated {
            finishCheck(.found(version: version))
        }
    }

    nonisolated func updater(_ updater: SPUUpdater, didDownloadUpdate item: SUAppcastItem) {
        let version = item.displayVersionString
        MainActor.assumeIsolated {
            downloadedVersion = version
        }
    }

    nonisolated func updaterDidNotFindUpdate(_ updater: SPUUpdater) {
        MainActor.assumeIsolated {
            finishCheck(.upToDate)
        }
    }

    nonisolated func updater(_ updater: SPUUpdater, didAbortWithError error: any Error) {
        let error = error as NSError
        let failed = !(error.domain == SUSparkleErrorDomain
            && [Int(SUError.noUpdateError.rawValue), Int(SUError.installationCanceledError.rawValue)].contains(error.code))
        MainActor.assumeIsolated {
            if failed {
                log.error("Update check failed: \(error.localizedDescription, privacy: .public)")
                checkFailed(error)
            } else {
                finishCheck(nil)
            }
        }
    }

    nonisolated func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: (any Error)?) {
        MainActor.assumeIsolated {
            finishCheck(nil)
            guard checksAgain else { return }
            checksAgain = false
            DispatchQueue.main.async { self.checkForUpdates() }
        }
    }

    func checkFailed(_ error: any Error) {
        finishCheck(.failed(UpdateFailure(error)))
    }

    func checkAgainWhenFinished() {
        checksAgain = true
    }

    private func finishCheck(_ result: UpdateCheckResult?) {
        isChecking = false
        if let result {
            lastCheckResult = result
        }
    }

    nonisolated func updater(_ updater: SPUUpdater, shouldProceedWithUpdate updateItem: SUAppcastItem, updateCheck: SPUUpdateCheck) throws {
        let running = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        let infoURL = Bundle.main.bundleURL.appending(path: "Contents/Info.plist")
        guard let installed = NSDictionary(contentsOf: infoURL)?["CFBundleShortVersionString"] as? String, installed != running else {
            return
        }
        log.notice("Warble \(installed) is installed but \(running ?? "?") is running; offering a relaunch")
        let userInitiated = updateCheck == .updates
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                self.driver.showInstalledWhileRunning(version: installed, userInitiated: userInitiated)
            }
        }
        throw NSError(domain: SUSparkleErrorDomain, code: Int(SUError.installationCanceledError.rawValue))
    }

    static func relaunch() {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = ["-n", Bundle.main.bundlePath]
        do {
            try process.run()
            NSApp.terminate(nil)
        } catch {
            log.error("Couldn't relaunch: \(error.localizedDescription)")
            warn(String(localized: "Couldn't relaunch Warble"), String(localized: "Quit Warble and open it again."))
        }
    }

    private static func warn(_ title: String, _ detail: String) {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.runModal()
    }
}

extension UpdateFailure {
    init(_ error: any Error) {
        let error = error as NSError
        self.init(sparkleCode: error.domain == SUSparkleErrorDomain ? error.code : nil)
    }
}
