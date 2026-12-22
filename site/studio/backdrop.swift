import Cocoa

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let window = NSWindow(contentRect: NSScreen.screens[0].frame, styleMask: .borderless, backing: .buffered, defer: false)
window.level = .statusBar
window.backgroundColor = NSColor(white: 0.55, alpha: 1)
window.collectionBehavior = [.canJoinAllSpaces, .stationary]
window.orderFrontRegardless()
DispatchQueue.main.asyncAfter(deadline: .now() + 120) { exit(0) }
app.run()
