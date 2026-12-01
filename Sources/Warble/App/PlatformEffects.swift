import AppKit
import os
import WarbleCore

private let log = Logger.warble("app")

@MainActor
final class PlatformEffects {
    private let dispatch: (AppAction) -> Void
    private var clickMonitor: Any?

    init(dispatch: @escaping (AppAction) -> Void) {
        self.dispatch = dispatch
    }

    func perform(_ effect: AppEffect) {
        switch effect {
        case .watchClicksOutside(let watch):
            watchClicksOutside(watch)
        case .openApp(let bundleIdentifier, let title):
            Task { await Self.openApp(bundleIdentifier: bundleIdentifier, title: title) }
        case .openArtist(let bundleIdentifier, let title):
            Task {
                guard let page = await ArtistPage.find(bundleIdentifier: bundleIdentifier, title: title) else {
                    return await Self.openApp(bundleIdentifier: bundleIdentifier, title: title)
                }
                if let app = page.app.flatMap(NSWorkspace.shared.urlForApplication(withBundleIdentifier:)) {
                    _ = try? await NSWorkspace.shared.open([page.url], withApplicationAt: app, configuration: NSWorkspace.OpenConfiguration())
                } else {
                    NSWorkspace.shared.open(page.url)
                }
            }
        case .haptic:
            NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        default:
            break
        }
    }

    private static func openApp(bundleIdentifier: String, title: String) async {
        if await BrowserTabs.focus(bundleIdentifier: bundleIdentifier, title: title) { return }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else { return }
        _ = try? await NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }

    private func watchClicksOutside(_ watch: Bool) {
        if watch, clickMonitor == nil {
            clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] _ in
                MainActor.assumeIsolated { self?.dispatch(.dismiss(except: nil)) }
            }
        } else if !watch, let monitor = clickMonitor {
            NSEvent.removeMonitor(monitor)
            clickMonitor = nil
        }
    }
}
