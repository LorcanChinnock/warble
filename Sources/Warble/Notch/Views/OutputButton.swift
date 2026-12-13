import AppKit
import Carbon.HIToolbox
import SwiftUI
import WarbleCore

struct OutputButton: View {
    let model: NotchModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let playing = model.player.outputs.first { $0.id == model.player.currentOutput }
        ZStack {
            OutputMenu(model: model)
            Image(systemName: playing?.symbol ?? "hifispeaker")
                .font(.system(size: 12))
                .foregroundStyle(Native.secondary)
                .contentTransition(reduceMotion ? .identity : .symbolEffect(.replace))
                .animation(reduceMotion ? nil : Native.statusSymbolSwap, value: playing?.symbol)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .hoverWash(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

private struct OutputMenu: NSViewRepresentable {
    let model: NotchModel

    func makeNSView(context: Context) -> OutputMenuView {
        OutputMenuView()
    }

    func updateNSView(_ view: OutputMenuView, context: Context) {
        view.outputs = model.player.outputs
        view.current = model.player.currentOutput
        view.select = model.player.selectOutput
        view.onMenu = model.onMenu
        view.hasKeyboard = model.hasKeyboard
    }

    final class OutputMenuView: NSView {
        var outputs: [AudioOutput] = [] {
            didSet { setAccessibilityValue(playing?.name) }
        }
        var current: UInt32? {
            didSet { setAccessibilityValue(playing?.name) }
        }
        var select: (UInt32) -> Void = { _ in }
        var onMenu: (Bool) -> Void = { _ in }
        var hasKeyboard = false

        init() {
            super.init(frame: .zero)
            focusRingType = .none
            setAccessibilityElement(true)
            setAccessibilityRole(.popUpButton)
            setAccessibilityLabel(String(localized: "Output"))
        }

        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        override func mouseDown(with event: NSEvent) {
            showMenu()
        }

        override func accessibilityPerformPress() -> Bool {
            showMenu()
            return true
        }

        override var acceptsFirstResponder: Bool { true }
        override var canBecomeKeyView: Bool { hasKeyboard }

        override func becomeFirstResponder() -> Bool {
            needsDisplay = true
            return super.becomeFirstResponder()
        }

        override func resignFirstResponder() -> Bool {
            needsDisplay = true
            return super.resignFirstResponder()
        }

        override func draw(_ dirtyRect: NSRect) {
            guard let window, window.isKeyWindow, window.firstResponder === self else { return }
            let outline = NSBezierPath(
                roundedRect: bounds.insetBy(dx: NotchFocus.width / 2, dy: NotchFocus.width / 2), xRadius: NotchFocus.radius, yRadius: NotchFocus.radius
            )
            outline.lineWidth = NotchFocus.width
            NSColor.white.setStroke()
            outline.stroke()
        }

        override func keyDown(with event: NSEvent) {
            if [kVK_Space, kVK_Return].contains(Int(event.keyCode)) {
                showMenu()
            } else if event.keyCode == kVK_Tab, let content = window?.contentView?.subviews.first {
                window?.makeFirstResponder(content)
            } else {
                super.keyDown(with: event)
            }
        }

        private var playing: AudioOutput? {
            outputs.first { $0.id == current }
        }

        private func showMenu() {
            let menu = NSMenu()
            for output in outputs {
                let item = NSMenuItem(title: output.name, action: #selector(choose(_:)), keyEquivalent: "")
                item.target = self
                item.tag = Int(output.id)
                item.image = NSImage(systemSymbolName: output.symbol, accessibilityDescription: nil)
                item.state = output.id == current ? .on : .off
                menu.addItem(item)
            }
            onMenu(true)
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: bounds.minY - 4), in: self)
            onMenu(false)
        }

        @objc private func choose(_ item: NSMenuItem) {
            select(UInt32(item.tag))
        }
    }
}
