import AppKit

@MainActor
enum DockIcon {
    enum Holder: Hashable {
        case settings
        case update
        case firstRun
    }

    private static var holders: Set<Holder> = []

    static func show(for holder: Holder) {
        holders.insert(holder)
        NSApp.setActivationPolicy(.regular)
    }

    static func hide(for holder: Holder) {
        guard holders.remove(holder) != nil, holders.isEmpty else {
            return
        }
        NSApp.setActivationPolicy(.accessory)
    }
}
