import CoreServices
import Foundation

enum AutomationPermission {
    static func waitForAnswer(toControl bundleIdentifier: String) {
        dispatchPrecondition(condition: .notOnQueue(.main))
        let app = NSAppleEventDescriptor(bundleIdentifier: bundleIdentifier)
        withExtendedLifetime(app) {
            _ = AEDeterminePermissionToAutomateTarget(app.aeDesc, typeWildCard, typeWildCard, true)
        }
    }
}
