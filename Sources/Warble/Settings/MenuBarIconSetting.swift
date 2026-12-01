import Foundation
import Observation
import os
import WarbleModel

private let log = Logger.warble("settings")

@MainActor
@Observable
final class MenuBarIconSetting {
    private let defaults: UserDefaults

    var isShown: Bool {
        didSet {
            guard isShown != oldValue else { return }
            defaults.set(isShown, forKey: MenuBarIcon.shownKey)
            log.notice("Menu bar icon \(self.isShown ? "shown" : "hidden", privacy: .public)")
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isShown = defaults.object(forKey: MenuBarIcon.shownKey) as? Bool ?? true
    }
}
