import os
import SwiftUI
import WarbleCore

@MainActor
final class AppEnvironment {
    let store: Store
    let runner: EffectRunner
    let platform: PlatformEffects
    let volume: SystemVolume
    let updater: Updater
    let displays: Displays
    let loginItem: LoginItem
    let menuBarIcon: MenuBarIconSetting
    let notchSettings: NotchSettings
    let player: PlayerModel
    let hotkeys: HotkeyCenter
    let settingsWindow: SettingsWindow
    let opensFirstRun: Bool

    init() {
        Bundle.main.bundleIdentifier.flatMap(EarlierBundleID.init(replacedBy:))?.carryOverSettings()
        opensFirstRun = FirstRunWindow.opensAtLaunch()
        updater = Updater()
        displays = Displays()
        loginItem = LoginItem()
        menuBarIcon = MenuBarIconSetting()
        hotkeys = HotkeyCenter()
        store = Store(state: AppState(), clock: SystemClock(), scheduler: TimerScheduler())
        let store = store
        let dispatch: (AppAction) -> Void = { [weak store] in store?.dispatch($0) }
        volume = SystemVolume()
        let outputs = CoreAudioOutputs()
        runner = EffectRunner(hotkeys: hotkeys, volume: volume, outputs: outputs, favourites: ScriptedFavourites())
        platform = PlatformEffects(dispatch: dispatch)
        store.perform = { [weak runner] in runner?.perform($0) }
        runner.dispatch = dispatch
        runner.platform = { [weak platform] in platform?.perform($0) }
        player = PlayerModel(dispatch: dispatch)
        notchSettings = NotchSettings(dispatch: dispatch)
        notchSettings.start()
        settingsWindow = SettingsWindow()
        settingsWindow.environment = self
    }
}

extension View {
    func inject(_ environment: AppEnvironment) -> some View {
        self
            .environment(environment.updater)
            .environment(environment.loginItem)
            .environment(environment.menuBarIcon)
            .environment(environment.notchSettings)
            .environment(environment.player)
    }
}
