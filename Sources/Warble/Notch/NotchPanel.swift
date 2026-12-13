import AppKit
import Carbon.HIToolbox
import SwiftUI
import WarbleCore

final class NotchPanel: NSPanel {
    var onPointer: ((Bool) -> Void)?
    var onScroll: ((NSEvent) -> Void)?
    var onMenu: ((NSEvent) -> Void)?
    var onDisplaced: (() -> Void)?
    var onKey: ((NotchKey) -> Void)?
    var onKeyboardLost: (() -> Void)?
    var takesKeyboard = false
    private var hoverArea = CGRect.zero
    private var trackingArea: NSTrackingArea?

    @MainActor
    init(model: NotchModel) {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        ignoresMouseEvents = false
        contentView = NSView(hosting: NotchView(model: model))
        for name in [NSWindow.didMoveNotification, NSWindow.didChangeScreenNotification] {
            NotificationCenter.default.addObserver(forName: name, object: self, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.onDisplaced?() }
            }
        }
    }

    func show(in frame: CGRect, flare: CGFloat) {
        setFrame(NotchLayout.window(for: frame, flare: flare), display: false)
        contentView?.layoutSubtreeIfNeeded()
        displayIfNeeded()
        orderFrontRegardless()
        retrack()
    }

    func track(_ area: CGRect) {
        hoverArea = area
        retrack()
    }

    func recheckPointer() {
        onPointer?(hoverArea.contains(NSEvent.mouseLocation))
    }

    private func retrack() {
        guard let view = contentView else { return }
        if let trackingArea {
            view.removeTrackingArea(trackingArea)
        }
        let inside = hoverArea.contains(NSEvent.mouseLocation)
        let options: NSTrackingArea.Options = inside ? [.mouseEnteredAndExited, .activeAlways, .assumeInside] : [.mouseEnteredAndExited, .activeAlways]
        let area = NSTrackingArea(rect: convertFromScreen(hoverArea), options: options, owner: self)
        view.addTrackingArea(area)
        trackingArea = area
        onPointer?(inside)
    }

    override func mouseEntered(with event: NSEvent) {
        if event.trackingArea === trackingArea { onPointer?(true) }
    }

    override func mouseExited(with event: NSEvent) {
        if event.trackingArea === trackingArea { onPointer?(false) }
    }
    override func scrollWheel(with event: NSEvent) { onScroll?(event) }

    override func sendEvent(_ event: NSEvent) {
        let isMenuClick = NotchClick.opensMenu(
            isRightButtonDown: event.type == .rightMouseDown, isLeftButtonDown: event.type == .leftMouseDown,
            control: event.modifierFlags.intersection(.deviceIndependentFlagsMask).contains(.control)
        )
        if isMenuClick, let onMenu {
            onMenu(event)
        } else {
            super.sendEvent(event)
        }
    }

    override func keyDown(with event: NSEvent) {
        let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
        guard takesKeyboard, modifiers.isEmpty, let key = NotchKey(keyCode: Int(event.keyCode)) else {
            super.keyDown(with: event)
            return
        }
        if key != .space || !event.isARepeat {
            onKey?(key)
        }
    }

    override func resignKey() {
        super.resignKey()
        if takesKeyboard {
            onKeyboardLost?()
        }
    }

    override var canBecomeKey: Bool { takesKeyboard }
    override var canBecomeMain: Bool { false }
}

private extension NotchKey {
    init?(keyCode: Int) {
        switch keyCode {
        case kVK_Space: self = .space
        case kVK_LeftArrow: self = .left
        case kVK_RightArrow: self = .right
        case kVK_UpArrow: self = .up
        case kVK_DownArrow: self = .down
        default: return nil
        }
    }
}
