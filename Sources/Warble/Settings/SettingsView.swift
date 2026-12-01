import ServiceManagement
import SwiftUI
import WarbleCore
import WarbleModel

struct NotchTab: View {
    @Environment(NotchSettings.self) private var notchSettings
    @FocusState private var focusesPause: Bool

    var body: some View {
        @Bindable var settings = notchSettings
        SettingsPage {
            VStack(alignment: .leading, spacing: 8) {
                NotchPreview(showsTitle: settings.showsVirtualTitle, notchFont: settings.notchFont, pauseDelay: settings.pauseDelay, cardSize: settings.cardSize, visibility: settings.virtualVisibility)
                Text("Point at the preview to open it, and click it to close it. Its buttons don't control your music.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 2)
            }
        } form: {
            Section("When a song is paused") {
                let pause = Text("Stay visible after pausing")
                let pauseDetail = Text("How long a paused song stays before the notch goes quiet.")
                Picker(selection: $settings.pauseDelay) {
                    Text("10 seconds").tag(PauseDelay.tenSeconds)
                    Text("1 minute").tag(PauseDelay.oneMinute)
                    Text("Always").tag(PauseDelay.always)
                } label: {
                    pause
                    pauseDetail
                }
                .described(pause, pauseDetail)
                .focused($focusesPause)
            }

            Section("Opened notch") {
                Picker("Size", selection: $settings.cardSize) {
                    Text("Small").tag(CardSize.small)
                    Text("Default").tag(CardSize.standard)
                    Text("Large").tag(CardSize.large)
                }
                .pickerStyle(.segmented)
                .accentSegments()
                .accessibilityLabel(Text("Size"))

                Picker("Song title font", selection: $settings.notchFont) {
                    Text("Default").tag(NotchFont.system)
                    Text("Rounded").tag(NotchFont.rounded)
                    Text("Mono").tag(NotchFont.monospaced)
                }
                .accessibilityLabel(Text("Song title font"))
            }

            Section {
                let external = Text("Show a notch")
                let externalDetail = Text("On an external display, or with the lid closed, Warble draws one.")
                Picker(selection: $settings.virtualVisibility) {
                    Text("Only when playing").tag(VirtualNotchVisibility.whenPlaying)
                    Text("Always").tag(VirtualNotchVisibility.always)
                    Text("Off").tag(VirtualNotchVisibility.off)
                } label: {
                    external
                    externalDetail
                }
                .described(external, externalDetail)

                let title = Text("Song title in the notch")
                let titleDetail = Text("The middle of the notch shows the title and artist.")
                Toggle(isOn: $settings.showsVirtualTitle) {
                    title
                    titleDetail
                }
                .accentSwitch()
                .described(title, titleDetail)
            } header: {
                Text("Displays without a notch")
            } footer: {
                Text("Your MacBook's own notch never changes.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .onAppear {
            guard NSApp.isFullKeyboardAccessEnabled else { return }
            DispatchQueue.main.async { focusesPause = true }
        }
    }
}

struct GeneralTab: View {
    @Environment(LoginItem.self) private var loginItem
    @Environment(MenuBarIconSetting.self) private var menuBarIcon

    var body: some View {
        SettingsPage {
            Section("Startup") {
                let login = Text("Open at login")
                let loginDetail = loginItem.failureDetail ?? (loginItem.needsApproval
                    ? Text("Turned off in System Settings. Turn Warble on in Login Items to open it at login again.")
                    : Text("Warble opens each time you log in, so it's there after a restart. It's the same switch as System Settings › General › Login Items & Extensions."))
                Toggle(isOn: Binding { loginItem.isEnabled } set: { loginItem.set($0) }) {
                    login
                    loginDetail
                }
                .accentSwitch()
                .described(login, loginDetail)
                if loginItem.needsApproval || loginItem.failedChange != nil {
                    LabeledContent("Login Items") {
                        Button("Open Login Items…") { SMAppService.openSystemSettingsLoginItems() }
                    }
                }
            }
            Section("Menu bar") {
                let icon = Text("Show menu bar icon")
                let iconDetail = Text("With it off, open Warble again from Finder or Spotlight, or right-click the notch, to get to Settings. The icon comes back while an update is waiting.")
                Toggle(isOn: Bindable(menuBarIcon).isShown) {
                    icon
                    iconDetail
                }
                .accentSwitch()
                .described(icon, iconDetail)
            }
            Section("Help") {
                LinkRow(Text("User guide"), value: Text(verbatim: "warble.lorcanchinnock.com"), url: Site.guide)
                LinkRow(Text("If nothing shows in the notch"), url: Site.whenNothingShows)
            }
        }
        .onAppear { loginItem.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in loginItem.refresh() }
    }
}

private enum Site {
    static let guide = URL(string: "https://warble.lorcanchinnock.com/docs/")!
    static let whenNothingShows = URL(string: "https://warble.lorcanchinnock.com/docs/when-nothing-shows/")!
    static let changelog = URL(string: "https://warble.lorcanchinnock.com/changelog/")!
    static let sponsor = URL(string: "https://warble.lorcanchinnock.com/sponsor")!
    static let source = URL(string: "https://github.com/LorcanChinnock/warble")!
    static let adapter = URL(string: "https://github.com/ungive/mediaremote-adapter")!
    static let sparkle = URL(string: "https://sparkle-project.org")!
}

struct AboutTab: View {
    @Environment(Updater.self) private var updater
    private static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    @State private var pecks = 0
    @State private var streak = (count: 0, last: Date.distantPast)
    @State private var songs = 0
    @State private var song: String?
    @State private var singing: Task<Void, Never>?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let switches = updater.switches
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 24)
                .padding(.top, 20)
            GroupedForm {
                Section("Updates") {
                    let checks = Text("Check for updates automatically")
                    let checksDetail = Text("Warble checks once a day for a new version.")
                    Toggle(isOn: Binding { switches.checks } set: { updater.automaticallyChecks = $0 }) {
                        checks
                        checksDetail
                    }
                    .accentSwitch()
                    .disabled(!switches.canChangeChecks)
                    .described(checks, checksDetail)

                    let installs = Text("Install updates automatically")
                    let installsDetail = Text("New versions download by themselves and install the next time Warble quits. While it's off, Warble asks before it downloads anything.")
                    Toggle(isOn: Binding { switches.installs } set: { updater.automaticallyDownloads = $0 }) {
                        installs
                        installsDetail
                    }
                    .accentSwitch()
                    .disabled(!switches.canChangeInstalls)
                    .described(installs, installsDetail)

                    LinkRow(Text("What's new"), value: Text("Release notes"), url: Site.changelog)
                }
            }
            HStack(alignment: .top, spacing: 0) {
                GroupedForm {
                    Section("Warble") {
                        LinkRow(Text("User guide"), url: Site.guide)
                        LinkRow(Text("Source code"), url: Site.source)
                        LinkRow(Text("Sponsor Warble"), url: Site.sponsor)
                    }
                }
                .padding(.trailing, -11)
                GroupedForm {
                    Section("Acknowledgements") {
                        LinkRow(Text(verbatim: "mediaremote-adapter"), value: Text("BSD 3-Clause"), arrow: false, url: Site.adapter)
                        LinkRow(Text(verbatim: "Sparkle"), value: Text("MIT"), arrow: false, url: Site.sparkle)
                    }
                }
                .padding(.leading, -11)
            }
            .padding(.top, -10)
            Text("Made by Lorcan Chinnock. Free and open source.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
        }
        .onDisappear { singing?.cancel() }
    }

    private var header: some View {
        HStack(spacing: 16) {
            icon
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: "Warble")
                    .font(.system(size: 20, weight: .bold))
                (song.map { Text(verbatim: $0) } ?? Text("Version \(Self.version)"))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .textSelection(.enabled)
                    .padding(.top, 2)
                UpdateStatusLine(status: updater.status)
                    .padding(.top, 6)
            }
            Spacer(minLength: 0)
            statusButton
        }
    }

    @ViewBuilder private var statusButton: some View {
        switch updater.status {
        case .off:
            EmptyView()
        case .checking:
            if updater.canCancelCheck {
                Button("Cancel") { updater.cancelCheck() }
            }
        case .available:
            Button("Update…") { updater.checkForUpdates() }
                .yellowDefaultButton()
        case .failed:
            Button("Try Again") { updater.checkForUpdates() }
                .disabled(!updater.canCheckForUpdates)
        case .upToDate, .lastChecked, .notChecked:
            Button("Check for Updates…") { updater.checkForUpdates() }
                .disabled(!updater.canCheckForUpdates)
        }
    }

    private var icon: some View {
        Image(nsImage: NSApp.applicationIconImage)
            .resizable()
            .frame(width: 64, height: 64)
            .keyframeAnimator(initialValue: 0.0, trigger: pecks) { icon, angle in
                icon.rotationEffect(.degrees(angle), anchor: .bottom)
            } keyframes: { _ in
                KeyframeTrack {
                    CubicKeyframe(-10, duration: 0.08)
                    CubicKeyframe(8, duration: 0.1)
                    CubicKeyframe(-4, duration: 0.1)
                    SpringKeyframe(0, duration: 0.25)
                }
            }
            .keyframeAnimator(initialValue: 0.0, trigger: songs) { icon, lift in
                icon.offset(y: lift)
            } keyframes: { _ in
                KeyframeTrack {
                    CubicKeyframe(-14, duration: 0.14)
                    CubicKeyframe(0, duration: 0.14)
                    CubicKeyframe(-10, duration: 0.12)
                    SpringKeyframe(0, duration: 0.3, spring: .bouncy)
                }
            }
            .overlay(alignment: .top) { if !reduceMotion { Notes(trigger: songs) } }
            .onTapGesture { peck() }
            .accessibilityHidden(true)
    }

    private static let lines = [
        "Tweet tweet ♪", "Chirp chirp!", "Pretty bird.", "Warble warble ♫", "Polly wants a playlist",
        "Is this thing on?", "Now playing: birdsong", "La la la ♪", "Early bird, best track", "Cheep cheep",
        "Shh, I'm singing", "Skip? Never.", "Feathers ruffled", "Nice pecking!", "Mic check, one two",
        "Bird is the word", "Hold that note…", "Encore!", "A little off key ♭", "Ooh, a worm ♪",
    ]

    private func peck() {
        let now = Date.now
        streak = (now.timeIntervalSince(streak.last) < 1 ? streak.count + 1 : 1, now)
        if !reduceMotion { pecks += 1 }
        guard singing == nil else {
            streak.count = 0
            return
        }
        guard streak.count == 5 else { return }
        streak.count = 0
        songs += 1
        Chirp.play()
        withAnimation(Native.fade) { song = Self.lines.filter { $0 != song }.randomElement() }
        singing = Task {
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            withAnimation(Native.fade) { song = nil }
            singing = nil
        }
    }
}

private struct SettingsPage<Header: View, Content: View>: View {
    let header: Header
    let form: Content

    init(@ViewBuilder header: () -> Header, @ViewBuilder form: () -> Content) {
        self.header = header()
        self.form = form()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 24)
                .padding(.top, 20)
            GroupedForm { form }
        }
    }
}

private struct GroupedForm<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        Form { content }
            .formStyle(.grouped)
            .scrollDisabled(true)
    }
}

private struct LinkRow: View {
    let title: Text
    let value: Text?
    let arrow: Bool
    let url: URL
    @Environment(\.openURL) private var openURL

    private static let ringInset: CGFloat = 6

    init(_ title: Text, value: Text? = nil, arrow: Bool = true, url: URL) {
        self.title = title
        self.value = value
        self.arrow = arrow
        self.url = url
    }

    var body: some View {
        Button {
            openURL(url)
        } label: {
            HStack(spacing: 8) {
                title
                    .lineLimit(1)
                    .layoutPriority(1)
                Spacer(minLength: 0)
                HStack(spacing: 4) {
                    if let value {
                        value
                            .multilineTextAlignment(.trailing)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if arrow {
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 9, weight: .semibold))
                    }
                }
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, Self.ringInset)
            .padding(.vertical, Self.ringInset / 2)
            .contentShape(Rectangle())
            .contentShape(.focusEffect, RoundedRectangle(cornerRadius: Self.ringInset, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, -Self.ringInset)
        .padding(.vertical, -Self.ringInset / 2)
        .accessibilityLabel(title)
        .accessibilityValue(value ?? Text(verbatim: ""))
        .accessibilityAddTraits(.isLink)
        .accessibilityRemoveTraits(.isButton)
    }
}

private struct UpdateStatusLine: View {
    let status: UpdateStatus
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if let label = status.label() {
            HStack(spacing: 6) {
                indicator
                Text(verbatim: label)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.system(size: 12))
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder private var indicator: some View {
        switch status {
        case .checking:
            ProgressView()
                .controlSize(.mini)
                .frame(width: 11, height: 11)
        case .available:
            Circle()
                .fill(Color.warbleYellow)
                .overlay { Circle().strokeBorder(Color.black.opacity(colorScheme == .light ? 0.28 : 0), lineWidth: 0.5) }
                .frame(width: 7, height: 7)
        case .upToDate:
            dot(Color(nsColor: .systemGreen))
        case .off, .failed, .lastChecked, .notChecked:
            dot(Color(nsColor: .systemGray))
        }
    }

    private func dot(_ colour: Color) -> some View {
        Circle()
            .fill(colour)
            .frame(width: 7, height: 7)
            .accessibilityHidden(true)
    }
}

private extension SettingsPage where Header == EmptyView {
    init(@ViewBuilder form: () -> Content) {
        self.init(header: { EmptyView() }, form: form)
    }
}

extension View {
    func described(_ title: Text, _ detail: Text?) -> some View {
        accessibilityLabel(title)
            .accessibilityHint(detail ?? Text(verbatim: ""))
    }

    func accentSwitch() -> some View {
        modifier(AccentSwitch())
    }

    func accentSegments() -> some View {
        modifier(AccentSegments())
    }
}

private struct AccentSwitch: ViewModifier {
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.tint(contrast == .increased && colorScheme == .light ? Color.warbleGold : Color.warbleYellow)
    }
}

private struct AccentSegments: ViewModifier {
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        if contrast == .increased {
            content
        } else {
            content.tint(Color.warbleYellow)
        }
    }
}

private struct Notes: View {
    let trigger: Int
    private static let glyphs = ["♪", "♫", "♪", "♫", "♪"]
    private static let colours = [Color(hex: 0xFF7DB4), Color(hex: 0x7FBEDF)]

    private struct Flight {
        var rise = 0.0
        var sway = 0.0
        var opacity = 0.0
    }

    var body: some View {
        ZStack {
            ForEach(Self.glyphs.indices, id: \.self) { index in
                let side = index.isMultiple(of: 2) ? 1.0 : -1.0
                Text(verbatim: Self.glyphs[index])
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(Self.colours[index % 2])
                    .keyframeAnimator(initialValue: Flight(), trigger: trigger) { note, flight in
                        note
                            .offset(x: flight.sway + side * Double(index) * 6, y: -flight.rise)
                            .opacity(flight.opacity)
                    } keyframes: { _ in
                        KeyframeTrack(\.rise) {
                            LinearKeyframe(0, duration: Double(index) * 0.18)
                            CubicKeyframe(90, duration: 1.4)
                        }
                        KeyframeTrack(\.sway) {
                            LinearKeyframe(0, duration: Double(index) * 0.18)
                            CubicKeyframe(side * 14, duration: 0.7)
                            CubicKeyframe(side * -10, duration: 0.7)
                        }
                        KeyframeTrack(\.opacity) {
                            LinearKeyframe(0, duration: Double(index) * 0.18)
                            LinearKeyframe(1, duration: 0.2)
                            LinearKeyframe(1, duration: 0.7)
                            LinearKeyframe(0, duration: 0.5)
                        }
                    }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
