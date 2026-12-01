import AppKit
import Observation
import WarbleCore
import WarbleModel

@MainActor
final class StatusItem: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private let updater: Updater
    private let setting: MenuBarIconSetting
    private let settingsWindow: SettingsWindow
    private var removal: NSKeyValueObservation?

    init(updater: Updater, setting: MenuBarIconSetting, settingsWindow: SettingsWindow) {
        self.updater = updater
        self.setting = setting
        self.settingsWindow = settingsWindow
        super.init()
        menu.delegate = self
        item.menu = menu
        item.behavior = .removalAllowed
        showIcon()
        removal = item.observe(\.isVisible) { [weak self] _, _ in
            MainActor.assumeIsolated {
                guard let self, !self.item.isVisible else { return }
                setting.isShown = false
            }
        }
    }

    private func showIcon() {
        withObservationTracking {
            let waiting = updater.pendingVersion != nil
            item.isVisible = MenuBarIcon.isVisible(shown: setting.isShown, updateWaiting: waiting)
            item.button?.image = waiting ? .menuBarIconWithDot : .menuBarIcon
            item.button?.setAccessibilityLabel(AppMenuLabel.icon(updateWaiting: waiting))
        } onChange: { [weak self] in
            Task { @MainActor in self?.showIcon() }
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        NotchMenu.fill(menu, source: nil, copyText: nil, updater: updater, settingsWindow: settingsWindow, openApp: {})
    }
}
