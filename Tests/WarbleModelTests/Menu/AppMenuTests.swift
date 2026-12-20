import Foundation
import Testing
@testable import WarbleModel

private func update(pending: String? = nil, canCheck: Bool = true, phase: UpdatePhase? = nil, fraction: Double? = nil) -> UpdateMenuItem {
    UpdateMenuItem(pendingVersion: pending, canCheck: canCheck, phase: phase, version: "0.2.0", fraction: fraction)
}

private let shared: [AppMenuItem] = [.settings, .update(.check(enabled: true)), .separator, .quit]

@Test func theMenuBarMenuOpensTheNotchFirstAndHasNoAbout() {
    #expect(AppMenu.items(update: .check(enabled: true), canOpenNotch: true) == [.openNotch(enabled: true), .separator] + shared)
}

@Test func openingTheNotchIsDimmedWhileNoNotchShows() {
    #expect(AppMenu.items(update: .check(enabled: true), canOpenNotch: false).first == .openNotch(enabled: false))
}

@Test(arguments: [
    (true, true, [AppMenuItem.openApp, .copySong, .separator]),
    (true, false, [.openApp, .separator]),
    (false, true, [.copySong, .separator]),
    (false, false, []),
])
func theRightClickMenuPutsTheSongFirstThenSettings(_ menu: (Bool, Bool, [AppMenuItem])) {
    #expect(AppMenu.items(update: .check(enabled: true), openApp: menu.0, copySong: menu.1) == menu.2 + shared)
}

@Test func withNothingUnderWayTheItemChecksForUpdates() {
    #expect(update() == .check(enabled: true))
    #expect(update().isEnabled)
    #expect(!update().hasDot)
}

@Test func checkForUpdatesIsDimmedWhileSparkleCantCheck() {
    #expect(update(canCheck: false) == .check(enabled: false))
    #expect(!update(canCheck: false).isEnabled)
}

@Test func aWaitingUpdateReplacesCheckForUpdatesWithADot() {
    let item = update(pending: "0.2.0", canCheck: false)
    #expect(item == .waiting(version: "0.2.0"))
    #expect(item.isEnabled)
    #expect(item.hasDot)
}

@Test(arguments: [(0.539, 53), (0.999, 99), (0, 0)])
func aDownloadShowsItsProgressRoundedDown(_ progress: (Double, Int)) {
    #expect(UpdatePhase.downloading.isDownloading)
    #expect(update(phase: .downloading, fraction: progress.0) == .downloading(version: "0.2.0", percent: progress.1))
}

@Test func aDownloadOfUnknownSizeShowsNoPercentage() {
    #expect(update(phase: .downloading) == .downloading(version: "0.2.0", percent: nil))
}

@Test func unpackingTheDownloadShowsAsAFinishedDownload() {
    #expect(UpdatePhase.preparing(0.4).isDownloading)
    #expect(update(phase: .preparing(0.4)) == .downloading(version: "0.2.0", percent: 100))
}

@Test func aDownloadWinsOverAWaitingUpdateAndHasNoDot() {
    let item = update(pending: "0.2.0", canCheck: false, phase: .downloading, fraction: 0.5)
    #expect(item == .downloading(version: "0.2.0", percent: 50))
    #expect(item.isEnabled)
    #expect(!item.hasDot)
}

@Test(arguments: [UpdatePhase.checking, .offer, .ready, .installing, .installedWhileRunning(version: "0.2.0")])
func theWindowsOtherStatesAreNoDownloadAndLeaveTheItemAsItWas(_ phase: UpdatePhase) {
    #expect(!phase.isDownloading)
    #expect(update(phase: phase) == .check(enabled: true))
    #expect(update(pending: "0.2.0", phase: phase) == .waiting(version: "0.2.0"))
}
