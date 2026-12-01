import Foundation

protocol Feature: Equatable, Sendable {
    mutating func reduce(_ action: AppAction, shared: SharedState, at now: Date) -> [AppEffect]

    mutating func follow(_ shared: SharedState, at now: Date) -> [AppEffect]

    var deadline: Date? { get }
}

extension Feature {
    mutating func follow(_ shared: SharedState, at now: Date) -> [AppEffect] { [] }
}

struct SharedState: Equatable, Sendable {
    var playback: PlaybackState?
    var showsPlayback: Bool
    var remembersTrack: Bool
    var hideAt: Date?
}
