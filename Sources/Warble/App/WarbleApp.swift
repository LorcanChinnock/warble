import SwiftUI

@main
struct WarbleApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Warble") { appDelegate.environment.settingsWindow.show(.about) }
            }
            CommandGroup(replacing: .appSettings) {
                Button("Settings…") { appDelegate.environment.settingsWindow.show() }
                    .keyboardShortcut(",")
            }
            CommandGroup(replacing: .help) {
                Button("User Guide") { NSWorkspace.shared.open(Site.guide) }
                    .keyboardShortcut("?")
                Button("If Nothing Shows in the Notch") { NSWorkspace.shared.open(Site.whenNothingShows) }
            }
        }
    }
}
