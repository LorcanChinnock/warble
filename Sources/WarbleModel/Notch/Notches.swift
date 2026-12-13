import Foundation

public struct Notches: Feature {
    public internal(set) var surfaces: [String: Surface] = [:]
    public internal(set) var fullScreen: Set<String> = []

    public internal(set) var showsVirtualTitle = true

    public internal(set) var virtualVisibility = VirtualNotchVisibility.standard

    public internal(set) var watchesClicks = false
    public internal(set) var takesEscape = false
    public internal(set) var followsVolume = false

    public init() {}

    var deadline: Date? { surfaces.values.compactMap(\.hover.deadline).min() }

    mutating func reduce(_ action: AppAction, shared: SharedState, at now: Date) -> [AppEffect] {
        switch action {
        case .housingsChanged(let housings):
            var surfaces: [String: Surface] = [:]
            for housing in housings {
                var surface = self.surfaces[housing.display] ?? Surface(housing)
                surface.isVirtual = housing.isVirtual
                surface.isFullScreen = fullScreen.contains(housing.display)
                surfaces[housing.display] = surface
            }
            self.surfaces = surfaces
        case .fullScreenChanged(let displays):
            fullScreen = displays
            for display in surfaces.keys {
                surfaces[display]?.isFullScreen = displays.contains(display)
            }
        case .pointer(let display, let inside):
            guard let surface = surfaces[display], answersPointer(surface, shared), inside != surface.pointerInside else { break }
            surfaces[display]?.pointerInside = inside
            handle(inside ? .pointerEntered : .pointerLeft, on: display, shared, at: now)
        case .hover(let display, let event):
            handle(event, on: display, shared, at: now)
        case .openWithKeyboard(let pointerDisplay):
            guard let display = displayToOpen(pointerOn: pointerDisplay, shared) else { break }
            dismiss(except: display, shared, at: now)
            handle(.keyboardOpened, on: display, shared, at: now)
        case .menu(let display, let open):
            surfaces[display]?.showsMenu = open
            handle(open ? .menuOpened : .menuClosed, on: display, shared, at: now)
        case .dismiss(let except):
            dismiss(except: except, shared, at: now)
        case .virtualTitleChanged(let on):
            showsVirtualTitle = on
        case .virtualVisibilityChanged(let visibility):
            virtualVisibility = visibility
        case .tick:
            for display in surfaces.keys {
                surfaces[display]?.hover.advance(to: now)
            }
        default:
            break
        }
        return []
    }

    mutating func settle(from old: Notches, oldShared: SharedState, shared: SharedState) {
        for (display, surface) in surfaces {
            guard let before = old.surfaces[display] else { continue }
            if old.answersPointer(before, oldShared), !answersPointer(surface, shared) {
                surfaces[display]?.hover = HoverIntent()
                surfaces[display]?.pointerInside = false
            }
        }
    }

    mutating func follow(_ shared: SharedState, at now: Date) -> [AppEffect] {
        let open = surfaces.values.filter { notchState($0, shared).isOpen }
        var effects: [AppEffect] = []
        let watchesClicks = !open.isEmpty
        if watchesClicks != self.watchesClicks {
            self.watchesClicks = watchesClicks
            effects.append(.watchClicksOutside(watchesClicks))
        }
        let takesEscape = open.contains { $0.pointerInside || $0.hover.hasKeyboard } && !surfaces.values.contains(where: \.showsMenu)
        if takesEscape != self.takesEscape {
            self.takesEscape = takesEscape
            effects.append(.takeEscape(takesEscape))
        }
        let followsVolume = showsCard(shared)
        if followsVolume != self.followsVolume {
            self.followsVolume = followsVolume
            effects.append(.followVolume(followsVolume))
        }
        return effects
    }

    func showsCard(_ shared: SharedState) -> Bool {
        surfaces.values.contains { notchState($0, shared) == .expanded }
    }

    func notchState(_ surface: Surface, _ shared: SharedState) -> NotchState {
        let state = NotchState(surface.hover.state, isPlaying: shared.showsPlayback)
        guard !surface.isFullScreen else { return .hidden }
        if surface.isVirtual, virtualVisibility == .off { return .hidden }
        if shared.showsPlayback { return state }
        if surface.isVirtual, virtualVisibility != .always { return .hidden }
        if surface.hover.state == .resting { return .empty }
        return shared.remembersTrack ? .recall : .note
    }

    func showsTitle(_ surface: Surface, _ shared: SharedState) -> Bool {
        showsVirtualTitle && surface.isVirtual && virtualVisibility != .off && !surface.isFullScreen && shared.showsPlayback
            && shared.playback?.title.isEmpty == false
    }

    func answersPointer(_ surface: Surface, _ shared: SharedState) -> Bool {
        guard !surface.isFullScreen else { return false }
        return notchState(surface, shared) != .hidden
    }

    func displayToOpen(pointerOn display: String?, _ shared: SharedState) -> String? {
        let showing = surfaces.filter { answersPointer($0.value, shared) }
        if let display, showing[display] != nil {
            return display
        }
        return showing.min { ($0.value.isVirtual ? 1 : 0, $0.key) < ($1.value.isVirtual ? 1 : 0, $1.key) }?.key
    }

    func isOpen(_ shared: SharedState) -> Bool {
        surfaces.values.contains { notchState($0, shared).isOpen }
    }

    func isHovered(_ shared: SharedState) -> Bool {
        surfaces.values.contains { notchState($0, shared).isOpen || $0.pointerInside }
    }

    private mutating func handle(_ event: HoverEvent, on display: String, _ shared: SharedState, at now: Date) {
        guard let surface = surfaces[display], answersPointer(surface, shared) else { return }
        surfaces[display]?.hover.handle(event, at: now)
    }

    mutating func keepOpen(until date: Date, _ shared: SharedState, at now: Date) {
        for (display, surface) in surfaces where notchState(surface, shared).isOpen {
            surfaces[display]?.hover.handle(.keepOpen(until: date), at: now)
        }
    }

    private mutating func dismiss(except: String?, _ shared: SharedState, at now: Date) {
        for (display, surface) in surfaces where display != except && notchState(surface, shared).isOpen {
            surfaces[display]?.hover.handle(.dismiss, at: now)
        }
    }

    public struct Surface: Equatable, Sendable {
        public internal(set) var isVirtual: Bool
        public internal(set) var isFullScreen = false
        public internal(set) var hover = HoverIntent()
        public internal(set) var pointerInside = false
        public internal(set) var showsMenu = false

        init(_ housing: NotchHousing) {
            isVirtual = housing.isVirtual
        }
    }
}
