import Foundation
@testable import WarbleModel

final class FakeClock: WallClock, @unchecked Sendable {
    var now: Date

    init(_ now: Date) {
        self.now = now
    }
}

@MainActor
final class FakeScheduler: Scheduler {
    private(set) var deadline: Date?
    private(set) var armed = 0
    private var fire: (@MainActor () -> Void)?

    func schedule(at deadline: Date?, _ fire: @escaping @MainActor () -> Void) {
        self.deadline = deadline
        self.fire = deadline == nil ? nil : fire
        if deadline != nil {
            armed += 1
        }
    }

    func run() {
        let fire = fire
        self.fire = nil
        deadline = nil
        fire?()
    }
}

@MainActor
final class FakeHotkeys: HotkeyRegistrar {
    private(set) var temporary: [TemporaryKey: KeyCombo] = [:]
    var refuses = false
    private(set) var unregisters = 0
    private var onPress: [TemporaryKey: () -> Void] = [:]

    func registerTemporary(_ combo: KeyCombo, for owner: TemporaryKey, onPress: @escaping () -> Void) -> Bool {
        guard !refuses else { return false }
        temporary[owner] = combo
        self.onPress[owner] = onPress
        return true
    }

    func unregisterTemporary(for owner: TemporaryKey) {
        unregisters += 1
        temporary[owner] = nil
        onPress[owner] = nil
    }

    func press(_ owner: TemporaryKey) {
        onPress[owner]?()
    }
}

@MainActor
final class FakeDisplays: DisplayProvider {
    var displays: [NotchDisplay] = [] {
        didSet { onChange() }
    }
    var onChange: () -> Void = {}
}

@MainActor
final class FakeVolume: VolumeControl {
    var volume: Double? = 0.5
    var isMuted = false
    private(set) var listening = false
    private var onChange: (() -> Void)?

    func set(_ volume: Double) {
        self.volume = volume
    }

    func setMuted(_ muted: Bool) {
        isMuted = muted
    }

    func startListening(_ onChange: @escaping () -> Void) {
        listening = true
        self.onChange = onChange
    }

    func stopListening() {
        listening = false
        onChange = nil
    }

    func change(to volume: Double) {
        self.volume = volume
        onChange?()
    }
}

@MainActor
final class FakeOutputs: AudioOutputs {
    var all = [AudioOutput(id: 1, name: "MacBook Air Speakers", transport: .builtIn), AudioOutput(id: 2, name: "AirPods", transport: .bluetooth)]
    var current: UInt32 = 1
    private(set) var listening = false

    func select(_ id: UInt32) {
        current = id
    }

    func startListening(_ onChange: @escaping () -> Void) {
        listening = true
    }

    func stopListening() {
        listening = false
    }
}

actor FakeFavourites: MusicFavourites {
    var favourites: [String: Bool] = [:]
    private(set) var reads: [String] = []
    private(set) var sets: [(Bool, String)] = []

    init(_ favourites: [String: Bool] = [:]) {
        self.favourites = favourites
    }

    func isFavourite(title: String) async -> Bool? {
        reads.append(title)
        return favourites[title]
    }

    func setFavourite(_ favourited: Bool, title: String) async -> Bool? {
        sets.append((favourited, title))
        guard favourites[title] != nil else { return nil }
        favourites[title] = favourited
        return favourited
    }
}

@MainActor
func makeRunner(
    hotkeys: FakeHotkeys = FakeHotkeys(), volume: FakeVolume = FakeVolume(), outputs: FakeOutputs = FakeOutputs(),
    favourites: FakeFavourites = FakeFavourites()
) -> EffectRunner {
    EffectRunner(hotkeys: hotkeys, volume: volume, outputs: outputs, favourites: favourites)
}

actor FakeSource: NowPlayingSource {
    nonisolated let states = AsyncStream<PlaybackState?> { _ in }
    private(set) var sent: [PlaybackCommand] = []

    func send(_ command: PlaybackCommand) async {
        sent.append(command)
    }
}

extension AppState {
    static func pausingAfterTenSeconds() -> AppState {
        var state = AppState()
        state.idle.pauseDelay = .tenSeconds
        return state
    }
}
