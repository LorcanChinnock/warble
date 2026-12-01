import AppKit
import WarbleCore
import WarbleModel

@MainActor
enum NotchMenu {
    static func make(
        source: String?, copyText: String?, updater: Updater, settingsWindow: SettingsWindow, openApp: @escaping () -> Void
    ) -> NSMenu {
        let menu = NSMenu()
        fill(menu, source: source, copyText: copyText, updater: updater, settingsWindow: settingsWindow, openApp: openApp)
        return menu
    }

    static func fill(
        _ menu: NSMenu, source: String?, copyText: String?, updater: Updater, settingsWindow: SettingsWindow, openApp: @escaping () -> Void
    ) {
        let app = source.flatMap { source in NSWorkspace.shared.urlForApplication(withBundleIdentifier: source).map { (source, $0) } }
        for item in AppMenu.items(update: updater.menuItem, openApp: app != nil, copySong: copyText != nil) {
            switch item {
            case .openApp:
                guard let (source, url) = app else {
                    continue
                }
                let open = ActionItem(title: String(localized: "Open \(name(of: url, bundleIdentifier: source))"), action: openApp)
                let icon = NSWorkspace.shared.icon(forFile: url.path)
                icon.size = NSSize(width: 16, height: 16)
                open.image = icon
                menu.addItem(open)
            case .copySong:
                guard let copyText else {
                    continue
                }
                menu.addItem(ActionItem(title: String(localized: "Copy Song and Artist")) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(copyText, forType: .string)
                })
            case .update(let update):
                let check = ActionItem(title: update.title) { updater.checkForUpdates() }
                if update.hasDot {
                    check.attributedTitle = titleWithDot(update.title)
                    check.setAccessibilityTitle(update.title)
                }
                check.isEnabled = update.isEnabled
                menu.addItem(check)
            case .settings:
                menu.addItem(ActionItem(title: String(localized: "Settings…"), keyEquivalent: ",") { settingsWindow.show() })
            case .quit:
                menu.addItem(ActionItem(title: String(localized: "Quit Warble"), keyEquivalent: "q") { NSApp.terminate(nil) })
            case .separator:
                menu.addItem(.separator())
            }
        }
        menu.autoenablesItems = false
    }

    private static func titleWithDot(_ title: String) -> NSAttributedString {
        let font = NSFont.menuFont(ofSize: 0)
        let text = NSMutableAttributedString(string: title + " ", attributes: [.font: font])
        let dot = NSTextAttachment()
        dot.image = .updateDot
        let size = NSImage.updateDot.size
        dot.bounds = CGRect(x: 0, y: (font.xHeight - size.height) / 2, width: size.width, height: size.height)
        text.append(NSAttributedString(attachment: dot))
        return text
    }

    private static func name(of app: URL, bundleIdentifier: String) -> String {
        if let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier).first?.localizedName {
            return running
        }
        let name = FileManager.default.displayName(atPath: app.path)
        return name.hasSuffix(".app") ? String(name.dropLast(4)) : name
    }
}

private final class ActionItem: NSMenuItem {
    private let run: () -> Void

    init(title: String, keyEquivalent: String = "", action: @escaping () -> Void) {
        run = action
        super.init(title: title, action: #selector(runAction), keyEquivalent: keyEquivalent)
        target = self
    }

    required init(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func runAction() {
        run()
    }
}
