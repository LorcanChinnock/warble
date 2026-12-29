import AppKit
import Foundation
import os
import WarbleModel

private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Warble", category: "now-playing")

@MainActor
public final class ScriptSource: NowPlayingSource {
    public nonisolated let states: AsyncStream<PlaybackState?>
    private let continuation: AsyncStream<PlaybackState?>.Continuation
    private var players = ScriptedNowPlaying()
    private var shown: PlaybackState?
    private var artwork: [ScriptedPlayer: (track: PlaybackState, data: Data?)] = [:]
    private var observers: [(center: NotificationCenter, token: any NSObjectProtocol)] = []
    private var reads: [ScriptedPlayer: Int] = [:]

    private nonisolated static let queue = DispatchQueue(label: "Warble.ScriptSource")

    public init() {
        (states, continuation) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
    }

    public func start() {
        guard observers.isEmpty else { return }
        let distributed = DistributedNotificationCenter.default()
        for player in ScriptedPlayer.allCases {
            let token = distributed.addObserver(forName: Notification.Name(player.changeNotification), object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.read(player) }
            }
            observers.append((distributed, token))
        }
        let workspace = NSWorkspace.shared.notificationCenter
        let token = workspace.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] notification in
            let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            guard let player = app?.bundleIdentifier.flatMap(ScriptedPlayer.init(rawValue:)) else { return }
            MainActor.assumeIsolated { self?.forget(player) }
        }
        observers.append((workspace, token))
        log.notice("Following Music and Spotify with AppleScript")
        for player in ScriptedPlayer.allCases where Self.isRunning(player) {
            read(player)
        }
    }

    public func stop() {
        for observer in observers {
            observer.center.removeObserver(observer.token)
        }
        observers = []
    }

    public func send(_ command: PlaybackCommand) async {
        guard let player = shown.flatMap({ ScriptedPlayer(rawValue: $0.bundleIdentifier) }), Self.isRunning(player) else { return }
        _ = await run(player.script(for: command), in: player)
        read(player)
    }

    private func read(_ player: ScriptedPlayer) {
        guard Self.isRunning(player) else {
            forget(player)
            return
        }
        reads[player, default: 0] += 1
        let read = reads[player]
        Task {
            let report = await run(player.stateScript, in: player)
            var state = report.flatMap { PlaybackState(player: player, report: $0, at: .now) }
            if let track = state {
                state?.artwork = await artwork(for: track, of: player, url: report.flatMap(PlaybackState.artworkURL(in:)))
            }
            guard reads[player] == read else { return }
            update(player, state)
        }
    }

    private func forget(_ player: ScriptedPlayer) {
        reads[player, default: 0] += 1
        update(player, nil)
    }

    private func artwork(for track: PlaybackState, of player: ScriptedPlayer, url: URL?) async -> Data? {
        if let known = artwork[player], known.track.isSameTrack(as: track) {
            return known.data
        }
        var data: Data?
        if let script = player.artworkScript {
            data = await Self.runForData(script, in: player)
        } else if let url {
            do {
                data = try await URLSession.shared.data(from: url).0
            } catch {
                log.error("Artwork didn't download: \(error.localizedDescription, privacy: .public)")
            }
        }
        artwork[player] = (track, data)
        return data
    }

    private func update(_ player: ScriptedPlayer, _ state: PlaybackState?) {
        players.update(player, state, at: .now)
        if state == nil {
            artwork[player] = nil
        }
        guard players.current != shown else { return }
        shown = players.current
        continuation.yield(shown)
    }

    private static func isRunning(_ player: ScriptedPlayer) -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: player.bundleIdentifier).isEmpty
    }

    private func run(_ source: String, in player: ScriptedPlayer) async -> [ScriptValue]? {
        await Self.execute(source, in: player.bundleIdentifier) { result in
            (0..<result.numberOfItems).map { ScriptValue(result.atIndex($0 + 1)) }
        }.result
    }

    private nonisolated static func runForData(_ source: String, in player: ScriptedPlayer) async -> Data? {
        await execute(source, in: player.bundleIdentifier) { $0.artworkData }.result ?? nil
    }

    nonisolated static func execute<T: Sendable>(_ source: String, in bundleIdentifier: String, _ read: @escaping @Sendable (NSAppleEventDescriptor) -> T) async -> (result: T?, error: Int?) {
        await withCheckedContinuation { continuation in
            queue.async {
                AutomationPermission.waitForAnswer(toControl: bundleIdentifier)
                var error: NSDictionary?
                guard let result = NSAppleScript(source: source)?.executeAndReturnError(&error) else {
                    let number = error?[NSAppleScript.errorNumber] as? Int ?? 0
                    log.error("Script failed with error \(number): \(error?[NSAppleScript.errorMessage] as? String ?? "", privacy: .public)")
                    continuation.resume(returning: (nil, number))
                    return
                }
                continuation.resume(returning: (read(result), nil))
            }
        }
    }
}

extension ScriptValue {
    public init(_ descriptor: NSAppleEventDescriptor?) {
        guard let descriptor else {
            self = .missing
            return
        }
        switch descriptor.descriptorType {
        case typeUnicodeText, typeUTF8Text, typeChar:
            self = descriptor.stringValue.map(ScriptValue.text) ?? .missing
        case typeSInt16, typeSInt32, typeSInt64, typeUInt32, typeIEEE32BitFloatingPoint, typeIEEE64BitFloatingPoint:
            self = .number(descriptor.doubleValue)
        case typeTrue, typeFalse, typeBoolean:
            self = .bool(descriptor.booleanValue)
        default:
            self = .missing
        }
    }
}

extension NSAppleEventDescriptor {
    public var artworkData: Data? {
        descriptorType == typeType ? nil : data
    }
}
