import Foundation

public struct AdapterStream: Sendable {
    public private(set) var state: PlaybackState?
    private var payload: [String: AdapterValue] = [:]
    private var artworkText: String?
    private var artwork: Data?

    public init() {}

    @discardableResult
    public mutating func apply(_ line: Data, at date: Date) throws -> Bool {
        let message = try JSONDecoder().decode(Message.self, from: line)
        guard message.type == "data" else { return false }
        if message.diff {
            for (key, value) in message.payload {
                payload[key] = value == .null ? nil : value
            }
        } else {
            payload = message.payload.filter { $0.value != .null }
        }
        if case .string(let text) = payload[Key.artworkData] {
            if text != artworkText {
                artworkText = text
                artwork = Data(base64Encoded: text)
            }
        } else {
            artworkText = nil
            artwork = nil
        }
        if !payload.isEmpty {
            holdPosition(at: date)
        }
        let previous = state
        state = PlaybackState(adapterPayload: payload, artwork: artwork)
        return state != previous
    }

    private mutating func holdPosition(at date: Date) {
        guard payload[Key.timestampEpochMicros] != nil else {
            payload[Key.timestampEpochMicros] = .number(date.timeIntervalSince1970 * 1_000_000)
            return
        }
        guard let state, let next = PlaybackState(adapterPayload: payload, artwork: nil),
              next.bundleIdentifier == state.bundleIdentifier, next.title == state.title,
              next.rate != state.rate, next.elapsedTimestamp == state.elapsedTimestamp else { return }
        payload[Key.elapsedTimeMicros] = .number(state.elapsed(at: date) * 1_000_000)
        payload[Key.timestampEpochMicros] = .number(date.timeIntervalSince1970 * 1_000_000)
    }

    private struct Message: Decodable {
        let type: String
        let diff: Bool
        let payload: [String: AdapterValue]
    }
}

enum AdapterValue: Decodable, Equatable, Sendable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case listOrObject
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let bool = try? container.decode(Bool.self) {
            self = .bool(bool)
        } else if let number = try? container.decode(Double.self) {
            self = .number(number)
        } else if let string = try? container.decode(String.self) {
            self = .string(string)
        } else {
            self = .listOrObject
        }
    }

    var string: String? {
        if case .string(let value) = self { value } else { nil }
    }

    var number: Double? {
        if case .number(let value) = self { value } else { nil }
    }

    var bool: Bool? {
        if case .bool(let value) = self { value } else { nil }
    }
}

enum Key {
    static let bundleIdentifier = "bundleIdentifier"
    static let parentApplicationBundleIdentifier = "parentApplicationBundleIdentifier"
    static let title = "title"
    static let artist = "artist"
    static let album = "album"
    static let playing = "playing"
    static let playbackRate = "playbackRate"
    static let durationMicros = "durationMicros"
    static let elapsedTimeMicros = "elapsedTimeMicros"
    static let timestampEpochMicros = "timestampEpochMicros"
    static let artworkData = "artworkData"
    static let shuffleMode = "shuffleMode"
    static let repeatMode = "repeatMode"
}

extension PlaybackState {
    init?(adapterPayload payload: [String: AdapterValue], artwork: Data?) {
        guard let app = payload[Key.parentApplicationBundleIdentifier]?.string ?? payload[Key.bundleIdentifier]?.string,
              !app.isEmpty,
              let title = payload[Key.title]?.string, !title.isEmpty else { return nil }
        func text(_ key: String) -> String? {
            payload[key]?.string.flatMap { $0.isEmpty ? nil : $0 }
        }
        func seconds(_ key: String) -> TimeInterval? {
            payload[key]?.number.map { $0 / 1_000_000 }
        }
        let playing = payload[Key.playing]?.bool ?? false
        let rate = payload[Key.playbackRate]?.number ?? 1
        self.init(
            bundleIdentifier: app,
            title: title,
            artist: text(Key.artist),
            album: text(Key.album),
            duration: seconds(Key.durationMicros).flatMap { $0 > 0 ? $0 : nil },
            elapsed: seconds(Key.elapsedTimeMicros) ?? 0,
            elapsedTimestamp: Date(timeIntervalSince1970: seconds(Key.timestampEpochMicros) ?? 0),
            rate: playing ? (rate > 0 ? rate : 1) : 0,
            artwork: artwork,
            shuffle: payload[Key.shuffleMode]?.number.flatMap(ShuffleMode.init(adapterValue:)),
            repeatMode: payload[Key.repeatMode]?.number.flatMap(RepeatMode.init(adapterValue:))
        )
    }
}

extension ShuffleMode {
    init?(adapterValue: Double) {
        switch adapterValue {
        case 1: self = .off
        case 2: self = .albums
        case 3: self = .songs
        default: return nil
        }
    }

    var adapterValue: Int {
        switch self {
        case .off: 1
        case .albums: 2
        case .songs: 3
        }
    }
}

extension RepeatMode {
    init?(adapterValue: Double) {
        switch adapterValue {
        case 1: self = .off
        case 2: self = .one
        case 3: self = .all
        default: return nil
        }
    }

    var adapterValue: Int {
        switch self {
        case .off: 1
        case .one: 2
        case .all: 3
        }
    }
}

extension PlaybackCommand {
    public var adapterArguments: [String] {
        switch self {
        case .play: ["send", "0"]
        case .pause: ["send", "1"]
        case .togglePlayPause: ["send", "2"]
        case .nextTrack: ["send", "4"]
        case .previousTrack: ["send", "5"]
        case .seek(let position): ["seek", String(Int64((max(position, 0) * 1_000_000).rounded()))]
        case .setShuffle(let mode): ["shuffle", String(mode.adapterValue)]
        case .setRepeat(let mode): ["repeat", String(mode.adapterValue)]
        }
    }
}
