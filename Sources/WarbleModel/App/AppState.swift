import Foundation

public struct AppState: Equatable, Sendable {
    public static let hideDelay: TimeInterval = 1.5

    public internal(set) var playback: PlaybackState?
    public internal(set) var lastPlayed: PlaybackState?
    public internal(set) var hideAt: Date?
    public internal(set) var notchFont = NotchFont.system
    public internal(set) var cardSize = CardSize.standard
    public internal(set) var idle: IdleAfterPause
    public internal(set) var hovering = false
    public internal(set) var notches: Notches
    public internal(set) var surfaces: [String: Surface] {
        get { notches.surfaces }
        set { notches.surfaces = newValue }
    }
    public internal(set) var fullScreen: Set<String> {
        get { notches.fullScreen }
        set { notches.fullScreen = newValue }
    }
    public internal(set) var volume: Double?
    public internal(set) var isMuted = false
    public internal(set) var outputs: [AudioOutput] = []
    public internal(set) var currentOutput: UInt32?
    public internal(set) var outputSwitch = OutputSwitch()
    public internal(set) var favourites = Favourite()
    public var favourite: Bool? { favourites.shown(shared) }
    public var keptOutputName: String? {
        outputSwitch.kept.flatMap { kept in outputs.first { $0.id == kept }?.name }
    }
    public internal(set) var watchesClicks: Bool {
        get { notches.watchesClicks }
        set { notches.watchesClicks = newValue }
    }
    public internal(set) var takesEscape: Bool {
        get { notches.takesEscape }
        set { notches.takesEscape = newValue }
    }
    public internal(set) var followsVolume: Bool {
        get { notches.followsVolume }
        set { notches.followsVolume = newValue }
    }

    public init() {
        idle = IdleAfterPause()
        notches = Notches()
    }

    public var showsPlayback: Bool { !idle.isIdle }

    private static let deadlines: [any KeyPath<AppState, Date?> & Sendable] = [
        \.hideAt, \.idle.deadline, \.notches.deadline, \.outputSwitch.deadline,
    ]

    public var deadline: Date? {
        Self.deadlines.compactMap { self[keyPath: $0] }.min()
    }

    public func notchState(_ display: String) -> NotchState? {
        surfaces[display].map(notchState)
    }

    func notchState(_ surface: Surface) -> NotchState {
        notches.notchState(surface, shared)
    }

    public var keyboardDisplay: String? {
        surfaces.first { $0.value.hover.hasKeyboard }?.key
    }

    public var canOpenWithKeyboard: Bool {
        notches.displayToOpen(pointerOn: nil, shared) != nil
    }

    var shared: SharedState {
        SharedState(playback: playback, showsPlayback: showsPlayback, remembersTrack: lastPlayed != nil, hideAt: hideAt)
    }

    public func titleInNotch(_ display: String) -> Bool {
        surfaces[display].map { notches.showsTitle($0, shared) } ?? false
    }

    func answersPointer(_ surface: Surface) -> Bool {
        notches.answersPointer(surface, shared)
    }

    public typealias Surface = Notches.Surface
}
