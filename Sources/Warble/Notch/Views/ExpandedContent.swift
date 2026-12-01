import AppKit
import Carbon.HIToolbox
import SwiftUI
import WarbleCore
import WarbleModel

struct ExpandedContent: View {
    let playback: PlaybackState
    let artwork: NSImage?
    let model: NotchModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var tileWidth: CGFloat {
        artwork.map { min(100, max(56, 56 * $0.size.width / max($0.size.height, 1))) } ?? 56
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button(action: model.player.openApp) {
                    ZStack {
                        Artwork(image: artwork)
                            .id(artwork.map(ObjectIdentifier.init))
                            .transition(ArtTransition(reduceMotion: reduceMotion))
                    }
                    .animation(reduceMotion ? Native.trackArtFade : Native.trackArtIn, value: artwork.map(ObjectIdentifier.init))
                    .frame(width: tileWidth, height: 56)
                        .hoverWash(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.notch)
                .fixedSize()
                .accessibilityLabel(model.player.appName.map { Text("Open \($0)") } ?? Text("Open the app that's playing"))
                VStack(alignment: .leading, spacing: 2) {
                    TrackLine(key: playback.title, index: 0) {
                        MarqueeLine(text: playback.title, font: Native.titleFont(model.player.notchFont, size: 16, weight: .semibold), tint: model.player.tint, isPlaying: playback.isPlaying)
                            .padding(.trailing, model.player.favourite == nil ? 0 : FavouriteButton.size)
                    }
                    if let artist = playback.artist {
                        TrackLine(key: artist, index: 1) {
                            MarqueeLine(text: artist, font: .systemFont(ofSize: 13), isSecondary: true, isPlaying: playback.isPlaying)
                                .contentShape(Rectangle())
                                .onTapGesture { model.player.openArtist() }
                        }
                    }
                    if let album = playback.album {
                        TrackLine(key: album, index: 2) {
                            MarqueeLine(text: album, font: .systemFont(ofSize: 13), isSecondary: true, isPlaying: playback.isPlaying)
                        }
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { model.player.openApp() }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(nowPlaying(playback))
                .accessibilityAddTraits(.isStaticText)
                .accessibilityValue(playback.album.map { Text("From \($0)") } ?? Text(verbatim: ""))
                .accessibilityAction(named: Text("Go to the artist"), model.player.openArtist)
                .accessibilitySortPriority(1)
                .overlay(alignment: .topTrailing) {
                    Group {
                        if let favourite = model.player.favourite {
                            FavouriteButton(isFavourite: favourite, tint: model.player.tint, toggle: model.player.toggleFavourite)
                                .favouriteAppears(reduceMotion: reduceMotion)
                                .offset(x: 4, y: -3)
                        }
                    }
                    .animation(reduceMotion ? Native.fade : Native.heartIn, value: model.player.favourite != nil)
                }
                Spacer(minLength: 0)
            }
            .animation(reduceMotion ? nil : Native.trackTileWidth, value: tileWidth)
            .padding(.leading, 10)
            Spacer(minLength: 0)
            Scrubber(playback: playback) { model.player.send(.seek(to: $0)) }
            Spacer(minLength: 0)
            PlaybackControls(playback: playback, send: model.player.send)
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                ZStack(alignment: .leading) {
                if let kept = model.player.keptOutput {
                    Text("macOS kept the sound on \(kept). Switch in System Settings › Sound instead.")
                        .font(.system(size: 10))
                        .foregroundStyle(Native.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, minHeight: 24, alignment: .leading)
                        .transition(.opacity)
                } else if let volume = model.player.volume {
                    VolumeSlider(volume: model.player.isMuted ? 0 : volume, isMuted: model.player.isMuted, set: model.player.setVolume, toggleMute: model.player.toggleMute)
                        .transition(.opacity)
                } else {
                    Spacer(minLength: 0)
                }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .animation(Native.statusSymbolSwap, value: model.player.keptOutput != nil)
                OutputButton(model: model)
                    .frame(width: 34, height: 24)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 10)
    }
}

private struct ArtTransition: Transition {
    let reduceMotion: Bool

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .scaleEffect(phase.isIdentity || reduceMotion ? 1 : NotchMotion.trackArtScale)
            .animation(phase == .didDisappear ? Native.trackArtOut : (reduceMotion ? Native.trackArtFade : Native.trackArtIn), value: phase)
    }
}

private struct TrackLine<Content: View>: View {
    let key: String
    let index: Int
    @ViewBuilder let content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .leading) {
            content
                .id(key)
                .transition(LineTransition(index: index, reduceMotion: reduceMotion))
        }
        .animation(reduceMotion ? Native.trackArtFade : Native.trackLineOut, value: key)
    }
}

private struct LineTransition: Transition {
    let index: Int
    let reduceMotion: Bool

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .offset(y: phase == .willAppear && !reduceMotion ? NotchMotion.trackLineOffset : 0)
            .animation(phase == .didDisappear ? Native.trackLineOut : (reduceMotion ? Native.trackArtFade : Native.trackLineIn(index, reduceMotion: false)), value: phase)
    }
}
