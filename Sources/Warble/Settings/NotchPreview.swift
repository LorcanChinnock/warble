import AppKit
import SwiftUI
import WarbleCore
import WarbleModel

enum NotchDemo {
    static let artwork: Data? = {
        let image = NSImage(size: NSSize(width: 120, height: 120), flipped: false) { rect in
            NSGradient(
                starting: NSColor(srgbRed: 0.88, green: 0.33, blue: 0.24, alpha: 1),
                ending: NSColor(srgbRed: 0.24, green: 0.42, blue: 0.88, alpha: 1)
            )?.draw(in: rect, angle: 315)
            return true
        }
        return image.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:))?.representation(using: .png, properties: [:])
    }()

    static func playback(since start: Date) -> PlaybackState {
        PlaybackState(
            bundleIdentifier: "com.lorcanwashere.Warble.demo",
            title: "Slow Harbour",
            artist: "The Tidelines",
            album: "Low Tide",
            duration: 200,
            elapsed: 76,
            elapsedTimestamp: start,
            rate: 1,
            artwork: artwork
        )
    }
}

@MainActor
final class PreviewNotch {
    let player = PlayerModel { _ in }
    let model: NotchModel

    init() {
        model = NotchModel(player: player)
    }
}

struct NotchPreview: View {
    let showsTitle: Bool
    let notchFont: NotchFont
    let pauseDelay: PauseDelay
    let cardSize: CardSize
    let visibility: VirtualNotchVisibility
    var holdsOpen = false
    var height: CGFloat = 240
    @Environment(PlayerModel.self) private var live
    @State private var preview = PreviewNotch()
    @State private var startedAt = Date.now
    @State private var isOpen = false
    @State private var isPeeking = false
    @State private var isPaused = false
    @State private var pausedAt = Date.now
    @State private var ending: PreviewEnding?
    @State private var pauses = 0
    @State private var peeks = 0
    @FocusState private var isFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var song: PlaybackState {
        let song = live.showsPlayback ? live.playback : nil
        let shown = song ?? NotchDemo.playback(since: startedAt)
        return isPaused ? shown.playing(false, at: pausedAt) : shown
    }

    private var favourite: Bool? {
        live.showsPlayback ? live.favourite : nil
    }

    private static let housing = CGRect(x: 0, y: 0, width: VirtualNotch.width, height: 24)
    private static let radius: CGFloat = 10
    private static let margin: CGFloat = 10
    private var scale: CGFloat { NotchLayout.previewScale(fitting: height, notch: Self.housing, margin: Self.margin) }
    private static let strip = LinearGradient(
        stops: [
            .init(color: Color(hex: 0xFFE6A1), location: 0),
            .init(color: Color(hex: 0xF9C9DE), location: 0.52),
            .init(color: Color(hex: 0xCDE5F6), location: 1),
        ],
        startPoint: UnitPoint(x: 0, y: 0.32), endPoint: UnitPoint(x: 1, y: 0.68)
    )

    var body: some View {
        let housing = Self.housing
        let showsNotch = visibility != .off && ending != .bareScreen
        let opened = isOpen || holdsOpen
        let state: NotchState = ending == .emptyNotch ? (opened ? .note : .empty) : (opened ? .expanded : .resting)
        let size = NotchLayout.frame(state, notch: housing, cardSize: cardSize)?.size ?? housing.size
        let radius = Native.radius(state, notch: housing)
        let shape = UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius)
        ZStack(alignment: .top) {
            Self.strip
            Rectangle().fill(.white.opacity(0.3)).frame(height: housing.height * scale).frame(maxHeight: .infinity, alignment: .top)
            Button {
                guard !holdsOpen else { return }
                isPeeking = false
                morph { isOpen.toggle() }
            } label: {
                ZStack(alignment: .top) {
                    shape.fill(Native.panel)
                    ZStack {
                        if state == .expanded {
                            cardContent(song)
                                .scaleEffect(cardSize.scale, anchor: .top)
                                .frame(width: size.width, height: size.height, alignment: .top)
                                .transition(ContentTransition())
                        }
                    }
                    if opened, !holdsOpen {
                        Text("Click to close")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(Native.secondary)
                            .opacity(0.6)
                            .frame(height: housing.height)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                            .transition(ContentTransition())
                    }
                    RestingContent(playback: song, artwork: preview.player.artwork, notch: housing, model: preview.model)
                        .frame(width: NotchLayout.frame(.resting, notch: housing)?.width)
                        .allowsHitTesting(false)
                        .opacity(state == .resting ? 1 : 0)
                        .animation(state == .resting ? Native.contentIn : Native.contentOut, value: state)
                    NoteContent(notch: housing)
                        .frame(width: size.width, height: size.height)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .opacity(state == .note ? 1 : 0)
                        .animation(state == .note ? Native.contentIn : Native.contentOut, value: state)
                }
                .frame(width: size.width, height: size.height, alignment: .top)
                .mask(alignment: .top) { shape.frame(width: size.width, height: size.height) }
                .overlay(alignment: .top) {
                    if isFocused {
                        shape.stroke(Color.accentColor, lineWidth: 3)
                            .frame(width: size.width, height: size.height)
                            .allowsHitTesting(false)
                    }
                }
                .contentShape(shape)
            }
            .buttonStyle(.notch)
            .focusable(!holdsOpen, interactions: .activate)
            .focused($isFocused)
            .focusEffectDisabled()
            .onHover { inside in
                guard inside else { return }
                isPeeking = false
                morph { isOpen = true }
            }
            .accessibilityLabel(Text("Notch preview"))
            .accessibilityValue(opened ? Text("Open") : Text("Closed"))
            .accessibilityHint(Text("Shows how the notch looks."))
            .opacity(showsNotch ? 1 : 0)
            .animation(Native.fade, value: showsNotch)
            .allowsHitTesting(showsNotch)
            .accessibilityHidden(!showsNotch)
            .onChange(of: showsNotch) {
                morph { isOpen = false }
                isPeeking = false
            }
            .scaleEffect(scale, anchor: .top)
            .frame(width: size.width * scale, height: size.height * scale, alignment: .top)
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: Self.radius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
                .strokeBorder(.black.opacity(0.12), lineWidth: 0.5)
                .allowsHitTesting(false)
        }
        .onHover { inside in
            if !inside, isPaused { play() }
        }
        .onChange(of: Inputs(song: song, state: state, showsTitle: showsTitle, cardSize: cardSize, notchFont: notchFont, favourite: favourite, volume: live.volume, isMuted: live.isMuted, outputs: live.outputs, currentOutput: live.currentOutput), initial: true) { feed(state: state) }
        .onChange(of: isOpen) { if isOpen { startedAt = .now } }
        .onChange(of: pauseDelay) { pause() }
        .onChange(of: visibility) { pause() }
        .onChange(of: showsTitle) { play() }
        .onChange(of: notchFont) { peek() }
        .onChange(of: cardSize) { peek() }
        .task(id: pauses) {
            guard isPaused, (try? await Task.sleep(for: PreviewEnding.beat)) != nil else { return }
            morph { ending = PreviewEnding(pauseDelay: pauseDelay, visibility: visibility) }
        }
        .task(id: peeks) {
            guard peeks > 0, (try? await Task.sleep(for: Self.peekLength)) != nil, isPeeking else { return }
            isPeeking = false
            morph { isOpen = false }
        }
    }

    private func morph(_ change: () -> Void) {
        withAnimation(reduceMotion ? Native.fade : Native.morph, change)
    }

    private static let peekLength: Duration = .seconds(2)

    private struct Inputs: Equatable {
        let song: PlaybackState
        let state: NotchState
        let showsTitle: Bool
        let cardSize: CardSize
        let notchFont: NotchFont
        let favourite: Bool?
        let volume: Double?
        let isMuted: Bool
        let outputs: [AudioOutput]
        let currentOutput: UInt32?
    }

    private func feed(state: NotchState) {
        let player = preview.player
        player.playback = song
        player.notchFont = notchFont
        player.favourite = favourite
        player.volume = live.volume ?? 0.6
        player.isMuted = live.isMuted
        player.outputs = live.outputs
        player.currentOutput = live.currentOutput
        let model = preview.model
        model.notch = Self.housing
        model.state = state
        model.showsTitle = showsTitle
        model.cardSize = cardSize
        model.isPlaying = true
    }

    private func peek() {
        play()
        guard !reduceMotion, visibility != .off, !isOpen else { return }
        morph { isOpen = true }
        isPeeking = true
        peeks += 1
    }

    private func pause() {
        morph {
            isOpen = false
            ending = nil
        }
        isPeeking = false
        pausedAt = .now
        isPaused = visibility != .off
        pauses += 1
    }

    private func play() {
        isPaused = false
        morph { ending = nil }
        pauses += 1
    }

    private func cardContent(_ song: PlaybackState) -> some View {
        let standard = NotchLayout.frame(.expanded, notch: Self.housing)?.size ?? Self.housing.size
        return ExpandedContent(playback: song, artwork: preview.player.artwork, model: preview.model)
            .padding(.top, Self.housing.height)
            .background { Glow(colours: preview.player.colours, isPlaying: song.isPlaying) }
            .frame(width: standard.width, height: standard.height, alignment: .top)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
