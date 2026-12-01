import AppKit

extension NSWindow {
    func bringToFront() {
        NSApp.activate()
        makeKeyAndOrderFront(nil)
        orderFrontRegardless()
        DispatchQueue.main.async {
            NSApp.activate()
        }
    }
}
