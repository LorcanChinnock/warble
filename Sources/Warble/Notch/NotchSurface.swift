import AppKit
import os
import SwiftUI
import WarbleCore

private let log = Logger.warble("notch")

@MainActor
final class NotchSurface {
    let display: String
    var housing: CGRect
    var shape = HousingShape.notch
    private var last: NotchRender?
    var state: NotchState { last?.state ?? .hidden }
    var makeMenu: () -> NSMenu? = { nil }

    private let model: NotchModel
    let panel: NotchPanel
    private let dispatch: (AppAction) -> Void
    private var shown: (state: NotchState, frame: CGRect)?
    private var panelFrame: CGRect?
    private var morphs = 0

    init(
        display: String, housing: CGRect, player: PlayerModel,
        dispatch: @escaping (AppAction) -> Void, onScroll: @escaping (NSEvent) -> Void
    ) {
        self.display = display
        self.housing = housing
        self.dispatch = dispatch
        model = NotchModel(player: player)
        panel = NotchPanel(model: model)
        panel.onPointer = { inside in dispatch(.pointer(display: display, inside: inside)) }
        panel.onScroll = onScroll
        panel.onDisplaced = { [weak self] in self?.replace() }
        panel.onKeyboardLost = { dispatch(.hover(display: display, .dismiss)) }
        panel.onMenu = { [weak self] event in self?.showMenu(for: event) }
        model.openWithKeyboard = { dispatch(.openWithKeyboard(pointerOn: display)) }
        model.onMenu = { [weak self] open in self?.menu(open: open) }
    }

    func render(_ app: AppState, animated: Bool) {
        if let value = NotchRender(app, display: display) {
            last = value
            panel.ignoresMouseEvents = value.ignoresMouseEvents
            model.showsTitle = value.showsTitle
            model.cardSize = value.cardSize
            model.hasKeyboard = value.hasKeyboard
        }
        if let last {
            draw(last, animated: animated)
        }
    }

    func remove() {
        morphs += 1
        shown = nil
        hide()
    }

    private func menu(open: Bool) {
        dispatch(.menu(display: display, open: open))
        if !open {
            panel.recheckPointer()
        }
    }

    private func showMenu(for event: NSEvent) {
        guard let menu = makeMenu(), let view = panel.contentView else { return }
        dispatch(.dismiss(except: display))
        self.menu(open: true)
        NSMenu.popUpContextMenu(menu, with: event, for: view)
        self.menu(open: false)
    }

    func measureExpand(cause: String, since start: TimeInterval?) {
        Perf.untilNextFrame("Expand", on: panel.screen, cause: cause, since: start)
    }

    private func draw(_ value: NotchRender, animated: Bool) {
        let state = value.state
        let notch = housing
        let isPlaying = value.isPlaying
        let frame = NotchLayout.frame(state, notch: notch, cardSize: value.cardSize)
        let plan = PanelPlan.make(
            state: state, target: frame, isPlaying: isPlaying, animated: animated,
            shown: shown, panelFrame: panelFrame, wasPlaying: model.isPlaying
        )
        switch plan {
        case .keep:
            return
        case .hide(let animated):
            shown = nil
            morphs += 1
            let morph = morphs
            log.notice("Notch hidden over \(NSStringFromRect(notch), privacy: .public)")
            guard animated else {
                hide()
                return
            }
            withAnimation(NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? Native.fade : Native.morph, completionCriteria: .removed) {
                model.state = .hidden
                model.isPlaying = isPlaying
            } completion: { [weak self] in
                guard let self, morph == self.morphs else { return }
                self.hide()
            }
        case .morph(let plan):
            guard let frame else { return }
            shown = (state, frame)
            morphs += 1
            let morph = morphs
            model.notch = notch
            model.shape = shape
            if let opening = plan.opening {
                model.state = .hidden
                show(in: opening)
                panel.displayIfNeeded()
            }
            if plan.animated {
                if let grow = plan.grow {
                    show(in: grow)
                }
                let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
                withAnimation(reduceMotion ? Native.fade : Native.morph, completionCriteria: .removed) {
                    model.state = state
                    model.isPlaying = isPlaying
                } completion: { [weak self] in
                    guard let self, morph == self.morphs, let settle = plan.settle else { return }
                    self.show(in: settle)
                }
            } else {
                model.state = state
                model.isPlaying = isPlaying
                show(in: frame)
            }
            panel.track(NotchLayout.hoverArea(state, notch: notch, cardSize: value.cardSize) ?? .zero)
            log.notice("Notch \(state.rawValue, privacy: .public) at \(NSStringFromRect(frame), privacy: .public) over \(NSStringFromRect(notch), privacy: .public)")
        }
    }

    func replace() {
        guard let panelFrame, panel.frame != NotchLayout.window(for: panelFrame, flare: flare) else { return }
        log.notice("Notch panel moved to \(NSStringFromRect(self.panel.frame), privacy: .public), put back over \(NSStringFromRect(self.housing), privacy: .public)")
        show(in: panelFrame)
    }

    private var flare: CGFloat { NotchLayout.topCornerRadius(notch: housing, shape: shape) }

    private func hide() {
        panel.orderOut(nil)
        panelFrame = nil
        model.state = .hidden
    }

    private func show(in frame: CGRect) {
        panelFrame = frame
        panel.show(in: frame, flare: flare)
    }
}
