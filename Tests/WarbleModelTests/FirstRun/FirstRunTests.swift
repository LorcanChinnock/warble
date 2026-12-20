import Foundation
import Testing
@testable import WarbleModel

@Test(arguments: [
    ([], true),
    ([FirstRun.shownKey], false),
    (["SUHasLaunchedBefore"], false),
    (["SULastCheckTime", "SUEnableAutomaticChecks"], false),
    (["pauseDelay"], false),
    (["NSWindow Frame Settings", "AppleLanguages"], true),
] as [([String], Bool)])
func theFirstRunWindowOpensOnlyOnANewInstallAndNeverForSomeoneUpdating(_ install: ([String], Bool)) {
    #expect(FirstRun.opens(storedKeys: install.0) == install.1)
}
