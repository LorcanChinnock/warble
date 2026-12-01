import AppKit
import Carbon.HIToolbox
import SwiftUI
import WarbleCore

@MainActor
@Observable
final class PlayerModel {
    var playback: PlaybackState? {
        didSet {
            let artworkChanged = playback?.artwork != oldValue?.artwork
            let appChanged = playback?.bundleIdentifier != oldValue?.bundleIdentifier
            if artworkChanged {
                artwork = playback?.artwork.flatMap(NSImage.init(data:))
            }
            if appChanged {
                appName = playback.flatMap { NSRunningApplication.runningApplications(withBundleIdentifier: $0.bundleIdentifier).first?.localizedName }
            }
            if artworkChanged || (appChanged && playback?.artwork == nil) {
                pickColours()
            }
        }
    }
    private(set) var artwork: NSImage?
    var showsPlayback = false
    var lastPlayed: PlaybackState? {
        didSet {
            guard lastPlayed?.artwork != oldValue?.artwork else { return }
            lastArtwork = lastPlayed?.artwork.flatMap(NSImage.init(data:))
        }
    }
    private(set) var lastArtwork: NSImage?
    private(set) var colours: ArtworkColours?
    var notchFont = NotchFont.system
    var tint: NSColor? {
        guard let colours else { return nil }
        let rgb = colours.text
        return NSColor(srgbRed: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
    }
    @ObservationIgnored private var colourPicks = 0
    private(set) var appName: String?
    var volume: Double?
    var isMuted = false
    var outputs: [AudioOutput] = []
    var currentOutput: UInt32?
    var favourite: Bool?
    var keptOutput: String? {
        didSet {
            guard let keptOutput, keptOutput != oldValue else { return }
            NSAccessibility.post(
                element: NSApp as Any, notification: .announcementRequested,
                userInfo: [.announcement: String(localized: "macOS kept the sound on \(keptOutput). Switch in System Settings › Sound instead.")]
            )
        }
    }
    @ObservationIgnored private let dispatch: (AppAction) -> Void

    init(dispatch: @escaping (AppAction) -> Void) {
        self.dispatch = dispatch
    }

    func send(_ command: PlaybackCommand) {
        dispatch(.command(command))
    }

    func resume() {
        dispatch(.resumeLast)
    }

    func openApp() {
        dispatch(.openApp)
    }

    func notchClicked() {
        dispatch(.notchClicked)
    }

    func openArtist() {
        dispatch(.openArtist)
    }

    func toggleFavourite() {
        dispatch(.toggleFavourite)
    }

    func setVolume(_ volume: Double) {
        dispatch(.setVolume(volume))
    }

    func toggleMute() {
        dispatch(.toggleMute)
    }

    func selectOutput(_ id: UInt32) {
        dispatch(.selectOutput(id))
    }

    private func pickColours() {
        colourPicks += 1
        let pick = colourPicks
        guard let playback else {
            colours = nil
            return
        }
        let artwork = playback.artwork
        let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: playback.bundleIdentifier)
        Task { [weak self] in
            let colours = await Task.detached(priority: .utility) { () -> ArtworkColours? in
                if let artwork {
                    return ArtworkColours(data: artwork)
                }
                var rect = CGRect(x: 0, y: 0, width: 32, height: 32)
                guard let app, let icon = NSWorkspace.shared.icon(forFile: app.path).cgImage(forProposedRect: &rect, context: nil, hints: nil) else { return nil }
                return ArtworkColours(image: icon)
            }.value
            guard let self, pick == self.colourPicks, colours != self.colours else { return }
            withAnimation(Native.glowChange) { self.colours = colours }
        }
    }
}
