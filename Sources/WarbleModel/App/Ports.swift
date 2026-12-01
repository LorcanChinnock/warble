import Foundation

public protocol WallClock: Sendable {
    var now: Date { get }
}

@MainActor
public protocol Scheduler: AnyObject {
    func schedule(at deadline: Date?, _ fire: @escaping @MainActor () -> Void)
}

@MainActor
public protocol HotkeyRegistrar: AnyObject {
    @discardableResult
    func registerTemporary(_ combo: KeyCombo, for owner: TemporaryKey, onPress: @escaping () -> Void) -> Bool
    func unregisterTemporary(for owner: TemporaryKey)
}

public enum TemporaryKey: CaseIterable, Sendable {
    case notch
}

@MainActor
public protocol DisplayProvider: AnyObject {
    var displays: [NotchDisplay] { get }
    var onChange: () -> Void { get set }
}

extension DisplayProvider {
    public var housings: [NotchHousing] {
        VirtualNotch.housings(displays)
    }
}

@MainActor
public protocol VolumeControl: AnyObject {
    var volume: Double? { get }
    var isMuted: Bool { get }
    func set(_ volume: Double)
    func setMuted(_ muted: Bool)
    func startListening(_ onChange: @escaping () -> Void)
    func stopListening()
}

@MainActor
public protocol AudioOutputs: AnyObject {
    var all: [AudioOutput] { get }
    var current: UInt32 { get }
    func select(_ id: UInt32)
    func startListening(_ onChange: @escaping () -> Void)
    func stopListening()
}

public protocol MusicFavourites: Sendable {
    func isFavourite(title: String) async -> Bool?
    func setFavourite(_ favourited: Bool, title: String) async -> Bool?
}
