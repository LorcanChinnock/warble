import Foundation

public enum FirstRun {
    public static let shownKey = "firstRunShown"

    public static let earlierLaunchKeys: Set<String> = [
        shownKey,
        "SUHasLaunchedBefore",
        "SULastCheckTime",
        "SUEnableAutomaticChecks",
        "virtualTitle",
        "pauseDelay",
        "virtualNotch",
        "cardSize",
        "notchFont",
        "favouriteHeart",
        MenuBarIcon.shownKey,
    ]

    public static func opens(storedKeys: some Sequence<String>) -> Bool {
        !storedKeys.contains { earlierLaunchKeys.contains($0) }
    }
}
