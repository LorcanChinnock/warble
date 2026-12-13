import AppKit
import os
import Sparkle
import WarbleCore
import WarbleModel

private let log = Logger.warble("update")

@MainActor
final class UpdateUserDriver: NSObject, SPUUserDriver {
    private weak var owner: Updater?
    weak var updater: SPUUpdater?

    let model = UpdateWindowModel()
    private var window: UpdateWindow?
    private var item: SUAppcastItem?

    private var choiceReply: ((SPUUserUpdateChoice) -> Void)?
    private var cancellation: (() -> Void)?
    private var installReply: ((SPUUserUpdateChoice) -> Void)?
    private var retryTermination: (() -> Void)?
    private var checksReply: ((SUUpdatePermissionResponse) -> Void)?
    private var acknowledgement: (() -> Void)?
    private var choseInstall = false
    private var receivedAttention = false
    private var opportuneTime = ContinuousClock.now
    private var observers: [NSObjectProtocol] = []

    init(owner: Updater) {
        self.owner = owner
        super.init()
        model.actions = UpdateWindowModel.Actions(
            install: { [weak self] in self?.install() },
            remindLater: { [weak self] in self?.choose(.dismiss) },
            skip: { [weak self] in self?.choose(.skip) },
            cancel: { [weak self] in self?.cancel() },
            hide: { [weak self] in self?.window?.orderOut(nil) },
            relaunch: { [weak self] in self?.relaunch() },
            installOnQuit: { [weak self] in self?.installOnQuit() },
            later: { [weak self] in self?.closeWindow() },
            answerChecks: { [weak self] on in self?.answerChecks(on) },
            acknowledge: { [weak self] in self?.acknowledge() },
            tryAgain: { [weak self] in self?.tryAgain() },
            setInstallsAutomatically: { [weak owner] on in owner?.automaticallyDownloads = on }
        )
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.noteAttention() }
        })
        observers.append(center.addObserver(forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.noteAttention() }
        })
    }

    var canCancelCheck: Bool {
        model.phase == .checking && cancellation != nil && window != nil
    }

    func show(_ request: SPUUpdatePermissionRequest, reply: @escaping (SUUpdatePermissionResponse) -> Void) {
        checksReply = reply
        model.phase = .askToCheck
        showScheduled()
    }

    func showUserInitiatedUpdateCheck(cancellation: @escaping () -> Void) {
        self.cancellation = cancellation
        model.offer = nil
        model.buttons = nil
        model.canCancel = true
        model.phase = .checking
        promptWindow().present(activating: true)
        owner?.checkWindowChanged()
    }

    func showUpdateFound(with appcastItem: SUAppcastItem, state: SPUUserUpdateState, reply: @escaping (SPUUserUpdateChoice) -> Void) {
        item = appcastItem
        choiceReply = reply
        cancellation = nil
        choseInstall = false
        receivedAttention = false
        let offer = Self.offer(appcastItem, state: state)
        model.offer = offer
        model.notes = Self.notes(appcastItem.itemDescription, format: ReleaseNotes.format(sparkle: appcastItem.itemDescriptionFormat), installed: offer.installedVersion)
        model.buttons = UpdateOfferButtons(
            offer: offer,
            automaticallyChecks: updater?.automaticallyChecksForUpdates ?? false,
            allowsAutomaticUpdates: updater?.allowsAutomaticUpdates ?? false
        )
        model.installsAutomatically = updater?.automaticallyDownloadsUpdates ?? false
        model.phase = .offer
        log.notice("Update \(appcastItem.displayVersionString) available")
        owner?.updateShown(version: appcastItem.displayVersionString, isDownloaded: offer.isDownloaded, userInitiated: state.userInitiated)
        owner?.checkWindowChanged()
        if state.userInitiated {
            promptWindow().present(activating: true)
        } else {
            showScheduled()
        }
    }

    func showUpdateReleaseNotes(with downloadData: SPUDownloadData) {
        guard model.notes.isEmpty, let installed = model.offer?.installedVersion else {
            return
        }
        let encoding = downloadData.textEncodingName
            .map { CFStringConvertIANACharSetNameToEncoding($0 as CFString) }
            .flatMap { $0 == kCFStringEncodingInvalidId ? nil : String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding($0)) } ?? .utf8
        let format = ReleaseNotes.format(mimeType: downloadData.mimeType, pathExtension: downloadData.url.pathExtension)
        model.notes = Self.notes(String(data: downloadData.data, encoding: encoding), format: format, installed: installed)
    }

    func showUpdateReleaseNotesFailedToDownloadWithError(_ error: any Error) {
        log.error("Release notes didn't download: \(error.localizedDescription, privacy: .public)")
    }

    func showUpdateNotFoundWithError(_ error: any Error, acknowledgement: @escaping () -> Void) {
        show(.noUpdate(NoUpdate(error)), acknowledgement: acknowledgement)
    }

    func showUpdaterError(_ error: any Error, acknowledgement: @escaping () -> Void) {
        show(.failed(UpdateFailure(error)), acknowledgement: acknowledgement)
        owner?.checkFailed(error)
    }

    private func show(_ phase: UpdatePhase, acknowledgement: @escaping () -> Void) {
        self.acknowledgement = acknowledgement
        cancellation = nil
        model.phase = phase
        owner?.checkWindowChanged()
        promptWindow().present(activating: true)
    }

    private func acknowledge() {
        let acknowledgement = acknowledgement
        self.acknowledgement = nil
        closeWindow()
        acknowledgement?()
    }

    private func tryAgain() {
        if acknowledgement != nil {
            owner?.checkAgainWhenFinished()
        }
        acknowledge()
    }

    private func answerChecks(_ automatic: Bool) {
        let reply = checksReply
        checksReply = nil
        closeWindow()
        reply?(SUUpdatePermissionResponse(automaticUpdateChecks: automatic, sendSystemProfile: false))
    }

    func showDownloadInitiated(cancellation: @escaping () -> Void) {
        self.cancellation = cancellation
        model.download = UpdateDownloadProgress()
        model.secondsLeft = nil
        model.canCancel = true
        model.phase = .downloading
        showIfHidden()
    }

    func showDownloadDidReceiveExpectedContentLength(_ expectedContentLength: UInt64) {
        model.download.expect(expectedContentLength)
    }

    func showDownloadDidReceiveData(ofLength length: UInt64) {
        model.receive(length)
    }

    func showDownloadDidStartExtractingUpdate() {
        cancellation = nil
        model.canCancel = false
        model.phase = .preparing(0)
    }

    func showExtractionReceivedProgress(_ progress: Double) {
        model.phase = .preparing(progress)
    }

    func showReady(toInstallAndRelaunch reply: @escaping (SPUUserUpdateChoice) -> Void) {
        if choseInstall {
            log.notice("Update ready; installing and relaunching as chosen")
            model.phase = .installing
            showIfHidden()
            reply(.install)
            return
        }
        installReply = reply
        model.phase = .ready
        promptWindow().present(activating: false)
        NSApp.requestUserAttention(.informationalRequest)
    }

    func showInstallingUpdate(withApplicationTerminated applicationTerminated: Bool, retryTerminatingApplication: @escaping () -> Void) {
        if applicationTerminated {
            model.phase = .installing
            return
        }
        retryTermination = retryTerminatingApplication
        closeWindow()
    }

    func showUpdateInstalledAndRelaunched(_ relaunched: Bool, acknowledgement: @escaping () -> Void) {
        closeWindow()
        acknowledgement()
    }

    func showUpdateInFocus() {
        if let window, window.isVisible {
            window.present(activating: true)
        } else if window != nil {
            promptWindow().present(activating: true)
        } else if retryTermination != nil {
            model.phase = .ready
            promptWindow().present(activating: true)
        }
    }

    func dismissUpdateInstallation() {
        choiceReply = nil
        cancellation = nil
        installReply = nil
        retryTermination = nil
        acknowledgement = nil
        choseInstall = false
        receivedAttention = false
        item = nil
        if case .installedWhileRunning = model.phase {} else {
            closeWindow()
        }
        owner?.updateSessionEnded()
    }

    func showInstalledWhileRunning(version: String, userInitiated: Bool) {
        cancellation = nil
        model.phase = .installedWhileRunning(version: version)
        owner?.checkWindowChanged()
        if userInitiated {
            promptWindow().present(activating: true)
        } else {
            showScheduled()
        }
    }

    @objc func resetTimeSinceOpportuneUpdateNotice() {
        opportuneTime = .now
    }

    @objc func logGentleScheduledUpdateReminderWarningIfNeeded() {}

    private func showScheduled() {
        let nearLaunch = ContinuousClock.now - opportuneTime <= .seconds(3)
        promptWindow().present(activating: nearLaunch)
    }

    private func noteAttention() {
        guard !receivedAttention, model.phase == .offer, let window, window.isKeyWindow, NSApp.isActive else {
            return
        }
        receivedAttention = true
        owner?.updateGotAttention()
    }

    private func install() {
        guard let offer = model.offer else {
            return
        }
        if offer.isInformationOnly {
            if let url = item?.infoURL {
                NSWorkspace.shared.open(url)
            }
            choose(.dismiss)
            return
        }
        choseInstall = true
        switch offer.stage {
        case .notDownloaded:
            model.download = UpdateDownloadProgress()
            model.secondsLeft = nil
            model.canCancel = false
            model.phase = .downloading
        case .downloaded:
            model.canCancel = false
            model.phase = .preparing(0)
        case .installing:
            model.phase = .installing
        }
        reply(.install)
    }

    private func choose(_ choice: SPUUserUpdateChoice) {
        reply(choice)
        closeWindow()
    }

    private func reply(_ choice: SPUUserUpdateChoice) {
        if !receivedAttention {
            receivedAttention = true
            owner?.updateGotAttention()
        }
        let reply = choiceReply
        choiceReply = nil
        reply?(choice)
    }

    private func cancel() {
        let cancellation = cancellation
        self.cancellation = nil
        cancellation?()
        closeWindow()
    }

    func cancelCheck() {
        guard model.phase == .checking else {
            return
        }
        cancel()
    }

    private func relaunch() {
        if case .installedWhileRunning = model.phase {
            Updater.relaunch()
            return
        }
        model.phase = .installing
        if let installReply {
            self.installReply = nil
            installReply(.install)
        } else if let retryTermination {
            retryTermination()
        }
    }

    private func installOnQuit() {
        if let installReply {
            self.installReply = nil
            installReply(.dismiss)
        }
        closeWindow()
    }

    private func promptWindow() -> UpdateWindow {
        if let window {
            return window
        }
        let window = UpdateWindow(model: model)
        self.window = window
        return window
    }

    private func showIfHidden() {
        if window?.isVisible != true {
            promptWindow().present(activating: false)
        }
    }

    private func closeWindow() {
        window?.orderOut(nil)
        window = nil
        if model.phase.isDownloading {
            model.phase = .checking
        }
        owner?.checkWindowChanged()
    }

    private static func notes(_ text: String?, format: ReleaseNotes.Format, installed: String) -> ReleaseNotes {
        guard let text else {
            return ReleaseNotes(versions: [])
        }
        return ReleaseNotes(text, format: format).since(installed)
    }

    private static func offer(_ item: SUAppcastItem, state: SPUUserUpdateState) -> UpdateOffer {
        let info = Bundle.main.infoDictionary ?? [:]
        let stage: UpdateOffer.Stage = switch state.stage {
        case .downloaded: .downloaded
        case .installing: .installing
        default: .notDownloaded
        }
        return UpdateOffer(
            version: item.displayVersionString,
            build: item.versionString,
            installedVersion: info["CFBundleShortVersionString"] as? String ?? "?",
            installedBuild: info["CFBundleVersion"] as? String ?? "?",
            stage: stage,
            downloadSize: item.contentLength,
            isCritical: item.isCriticalUpdate,
            isMajorUpgrade: item.isMajorUpgrade,
            isInformationOnly: item.isInformationOnlyUpdate
        )
    }

    #if DEBUG
    func preview(_ name: String) {
        let offer = UpdateOffer(
            version: "0.2.0", build: "200", installedVersion: "0.1.0-beta.14", installedBuild: "114",
            stage: name == "downloaded" ? .downloaded : .notDownloaded, downloadSize: 6_000_000
        )
        model.offer = offer
        model.buttons = UpdateOfferButtons(offer: offer, automaticallyChecks: true, allowsAutomaticUpdates: true)
        model.notes = ReleaseNotes(Self.previewNotes, format: .markdown).since(offer.installedVersion)
        let close: @MainActor () -> Void = { [weak self] in self?.closeWindow() }
        model.actions = UpdateWindowModel.Actions(
            install: close, remindLater: close, skip: close, cancel: close, relaunch: close, installOnQuit: close, later: close
        )
        model.actions.answerChecks = { _ in close() }
        model.actions.acknowledge = close
        model.actions.tryAgain = close
        model.actions.hide = { [weak self] in self?.window?.orderOut(nil) }
        switch name {
        case "checking":
            model.phase = .checking
        case "downloading":
            model.download.expect(6_000_000)
            model.download.receive(3_200_000, at: .now.addingTimeInterval(-5))
            model.secondsLeft = 5
            model.phase = .downloading
        case "ready":
            model.phase = .ready
        case "installed":
            model.phase = .installedWhileRunning(version: "0.2.0")
        case "ask":
            model.phase = .askToCheck
        case "upToDate":
            model.phase = .noUpdate(.newest)
        case "needsNewerSystem":
            model.phase = .noUpdate(.needsNewerSystem)
        case "notForThisMac":
            model.phase = .noUpdate(.notForThisMac)
        case "failed":
            model.phase = .failed(.unreachable)
        case "failedInstall":
            model.phase = .failed(.install)
        default:
            model.phase = .offer
        }
        promptWindow().present(activating: true)
    }

    private static let previewNotes = """
    ## [0.2.0](https://github.com/LorcanChinnock/warble/compare/v0.1.0-beta.15...v0.2.0) (2026-11-20)

    ### Features

    * **settings:** Settings has three tabs: Notch, General and About ([#438](https://github.com/LorcanChinnock/warble/issues/438)) ([13a3dff](https://github.com/LorcanChinnock/warble/commit/13a3dff))
    * **settings:** About shows whether Warble is up to date, and when it last checked ([#441](https://github.com/LorcanChinnock/warble/issues/441)) ([fecf32f](https://github.com/LorcanChinnock/warble/commit/fecf32f))
    * **update:** Warble shows new versions in its own window, with what changed ([#430](https://github.com/LorcanChinnock/warble/issues/430))

    ### Bug Fixes

    * **menu:** the menu bar icon keeps its bars while an update waits ([#431](https://github.com/LorcanChinnock/warble/issues/431))

    ## [0.1.0-beta.15](https://github.com/LorcanChinnock/warble/compare/v0.1.0-beta.14...v0.1.0-beta.15) (2026-11-12)

    ### Bug Fixes

    * **notch:** the playback bar's ends line up with the volume bar ([#397](https://github.com/LorcanChinnock/warble/issues/397))

    ## [0.1.0-beta.14](https://github.com/LorcanChinnock/warble/compare/v0.1.0-beta.13...v0.1.0-beta.14) (2026-11-01)

    ### Features

    * **notch:** click the speaker to mute ([#407](https://github.com/LorcanChinnock/warble/issues/407))
    """
    #endif
}

private extension NoUpdate {
    init(_ error: any Error) {
        let reason = ((error as NSError).userInfo[SPUNoUpdateFoundReasonKey] as? NSNumber)
            .flatMap { SPUNoUpdateFoundReason(rawValue: $0.int32Value) }
        switch reason {
        case .systemIsTooOld: self = .needsNewerSystem
        case .systemIsTooNew, .hardwareDoesNotSupportARM64: self = .notForThisMac
        default: self = .newest
        }
    }
}
