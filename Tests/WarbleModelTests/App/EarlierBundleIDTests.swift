import Foundation
import Testing
@testable import WarbleModel

@Test(arguments: [
    ("com.lorcanwashere.Warble", "dev.lorcan.Warble"),
    ("com.lorcanwashere.Warble.dev", "dev.lorcan.Warble.dev"),
    ("com.lorcanwashere.Warbler", nil),
    ("dev.lorcan.Warble", nil),
])
func eachBuildTakesOverFromItsOwnEarlierID(current: String, earlier: String?) {
    #expect(EarlierBundleID(replacedBy: current)?.earlier == earlier)
}

@Test func settingsAreCarriedOverOnceAndNeverReplaceNewerOnes() {
    let earlier: [String: Any] = ["cardSize": "large", "virtualTitle": false]
    let carried = EarlierBundleID.settingsToCarry(from: earlier, into: ["cardSize": "small"])
    #expect(carried["cardSize"] == nil)
    #expect(carried["virtualTitle"] as? Bool == false)

    #expect(EarlierBundleID.settingsToCarry(from: earlier, into: carried).isEmpty)
}

@Test func onlySomeoneWhoUsedWarbleBeforeSkipsTheFirstRunWindow() {
    let someoneNew = EarlierBundleID.settingsToCarry(from: [:], into: [:])
    #expect(FirstRun.opens(storedKeys: someoneNew.keys))
    let someoneUpdating = EarlierBundleID.settingsToCarry(from: ["SULastCheckTime": Date()], into: [:])
    #expect(!FirstRun.opens(storedKeys: someoneUpdating.keys))
}
