import os
import ServiceManagement
import SwiftUI

private let log = Logger.warble("settings")

@MainActor
@Observable
final class LoginItem {
    private(set) var status = SMAppService.mainApp.status

    var isEnabled: Bool { status == .enabled }
    var needsApproval: Bool { status == .requiresApproval }
    private(set) var failedChange: Bool?

    func set(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            failedChange = nil
        } catch {
            failedChange = enabled
            log.error("Couldn't \(enabled ? "register" : "unregister", privacy: .public) the login item: \(error.localizedDescription, privacy: .public)")
        }
        refresh()
    }

    func refresh() {
        let status = SMAppService.mainApp.status
        if status != self.status {
            self.status = status
        }
    }
}

extension LoginItem {
    var failureDetail: Text? {
        switch failedChange {
        case true?: Text("Warble couldn't turn this on. Restart your Mac and try again, or add Warble in System Settings › General › Login Items.")
        case false?: Text("Warble couldn't turn this off. Restart your Mac and try again, or remove Warble in System Settings › General › Login Items.")
        case nil: nil
        }
    }
}
