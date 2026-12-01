import AppKit
import Darwin
import Foundation
import os
import QuartzCore

@MainActor
enum Perf {
    static let signposter = OSSignposter(logger: .warble("perf"))

    nonisolated static func millisecondsSinceLaunch() -> Int? {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        guard sysctl(&mib, u_int(mib.count), &info, &size, nil, 0) == 0 else {
            return nil
        }
        let start = info.kp_proc.p_un.__p_starttime
        let started = Double(start.tv_sec) + Double(start.tv_usec) / 1_000_000
        return Int((Date().timeIntervalSince1970 - started) * 1000)
    }

    static func untilNextFrame(_ name: StaticString, on screen: NSScreen?, cause: String, since start: TimeInterval? = nil) {
        guard signposter.isEnabled, let screen else { return }
        let begun = ProcessInfo.processInfo.systemUptime
        let interval = signposter.beginInterval(name, id: signposter.makeSignpostID())
        NextFrame.after(on: screen) {
            let ms = (ProcessInfo.processInfo.systemUptime - (start ?? begun)) * 1000
            signposter.endInterval(name, interval, "\(cause, privacy: .public) ms=\(ms, format: .fixed(precision: 1))")
        }
    }

    static var input: (cause: String, timestamp: TimeInterval)? {
        guard let event = NSApp.currentEvent else { return nil }
        switch event.type {
        case .leftMouseDown, .leftMouseUp: return ("click", event.timestamp)
        case .keyDown: return ("key", event.timestamp)
        default: return nil
        }
    }
}

@MainActor
private final class NextFrame: NSObject {
    private let body: () -> Void

    private init(body: @escaping () -> Void) {
        self.body = body
    }

    static func after(on screen: NSScreen, _ body: @escaping () -> Void) {
        let link = screen.displayLink(target: NextFrame(body: body), selector: #selector(fire))
        link.add(to: .main, forMode: .common)
    }

    @objc private func fire(_ link: CADisplayLink) {
        link.invalidate()
        body()
    }
}
