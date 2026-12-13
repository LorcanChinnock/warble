import AppKit
import os
import WarbleCore

private let log = Logger.warble("app")

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let environment = AppEnvironment()
    private var notch: NotchController?
    private var source: AdapterSource?
    private var fallback: ScriptSource?
    private var firstRun: FirstRunWindow?
    private var statusItem: StatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = StatusItem(
            updater: environment.updater, setting: environment.menuBarIcon, settingsWindow: environment.settingsWindow,
            canOpenNotch: { [environment] in environment.store.state.canOpenWithKeyboard },
            openNotch: { [weak self] in self?.notch?.openWithKeyboard() }
        )
        let store = environment.store
        let runner = environment.runner
        let preview = Self.preview
        let notch = NotchController(environment: environment)
        if preview == .resting {
            let source = PreviewSource { [weak store] in store?.state.playback }
            runner.source = source
            Task {
                for await state in source.states {
                    store.dispatch(.playbackReported(state))
                }
            }
        } else if let paths = Bundle.main.resourceURL.flatMap(AdapterSource.Paths.init(resources:)) {
            let source = AdapterSource(paths: paths)
            source.start()
            runner.source = source
            Task {
                for await state in CoverArt.replacing(source.states) {
                    store.dispatch(.playbackReported(state))
                }
                log.notice("The adapter gave up; following Music and Spotify with AppleScript (\(String(describing: source.backend), privacy: .public))")
                startFallback()
            }
            self.source = source
        } else {
            log.error("The adapter isn't in the app's resources; build with make bundle")
            startFallback()
        }
        self.notch = notch
        if environment.opensFirstRun {
            let firstRun = FirstRunWindow(environment: environment) { [weak self] in self?.firstRun = nil }
            firstRun.show()
            self.firstRun = firstRun
        }
        if let launch = Perf.millisecondsSinceLaunch() {
            Perf.signposter.emitEvent("Ready", "launch ms=\(launch)")
        }
        log.notice("Ready")
    }

    private static var preview: NotchState? {
        let arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        return (arguments["notchPreviewState"] as? String).flatMap(NotchState.init(rawValue:))
    }

    func applicationWillTerminate(_ notification: Notification) {
        source?.stop()
        fallback?.stop()
    }

    private func startFallback() {
        let fallback = ScriptSource()
        let store = environment.store
        fallback.start()
        environment.runner.source = fallback
        Task {
            for await state in fallback.states {
                store.dispatch(.playbackReported(state))
            }
        }
        self.fallback = fallback
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        environment.settingsWindow.show()
        return false
    }
}
