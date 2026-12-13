import AppKit

@MainActor
final class NotchKeyboard {
    private var panel: NotchPanel?
    private var previousApp: NSRunningApplication?
    private var previousWindow: NSWindow?

    func move(to next: NotchPanel) {
        if panel == nil {
            if NSApp.isActive {
                previousWindow = NSApp.keyWindow
            } else {
                previousApp = NSWorkspace.shared.frontmostApplication
            }
        }
        panel?.takesKeyboard = false
        panel = next
        next.takesKeyboard = true
        NSApp.activate()
        next.makeKey()
        next.makeFirstResponder(next.contentView?.subviews.first)
    }

    func release(heldBy held: NotchPanel? = nil) {
        guard let panel, held == nil || held === panel else { return }
        let hadKeyboard = panel.isKeyWindow
        panel.takesKeyboard = false
        if hadKeyboard, NSApp.isActive {
            if let previousApp, !previousApp.isTerminated {
                NSApp.yieldActivation(to: previousApp)
                previousApp.activate()
            } else if let previousWindow, previousWindow.isVisible {
                previousWindow.makeKey()
            } else {
                NSApp.deactivate()
            }
        }
        self.panel = nil
        previousApp = nil
        previousWindow = nil
    }
}
