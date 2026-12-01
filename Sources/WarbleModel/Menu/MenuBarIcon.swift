import Foundation

public enum MenuBarIcon {
    public static let shownKey = "menuBarIconShown"

    public static func isVisible(shown: Bool, updateWaiting: Bool) -> Bool {
        shown || updateWaiting
    }
}
