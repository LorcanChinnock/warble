import AppKit
import Foundation
import os

private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Warble", category: "tabs")

public enum BrowserTabs {
    private static let safari = "com.apple.Safari"
    private static let chromium: Set<String> = [
        "com.google.Chrome", "com.brave.Browser", "com.microsoft.edgemac", "company.thebrowser.Browser", "com.vivaldi.Vivaldi",
    ]

    public static func script(bundleIdentifier: String, title: String) -> String? {
        script(bundleIdentifier: bundleIdentifier, title: title, otherwise: "false") { select in
            """
            \(select)
            set index of w to 1
            activate
            return true
            """
        }
    }

    public static func urlScript(bundleIdentifier: String, title: String) -> String? {
        script(bundleIdentifier: bundleIdentifier, title: title, otherwise: "\"\"") { _ in "return URL of t" }
    }

    private static func script(bundleIdentifier: String, title: String, otherwise: String, found: (String) -> String) -> String? {
        let quoted = "\"" + title.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
        let select: String, property: String
        if bundleIdentifier == safari {
            (select, property) = ("set current tab of w to t", "name")
        } else if chromium.contains(bundleIdentifier) {
            (select, property) = ("set active tab index of w to i", "title")
        } else {
            return nil
        }
        return """
        with timeout of 5 seconds
            tell application id "\(bundleIdentifier)"
                repeat with w in windows
                    set i to 0
                    repeat with t in tabs of w
                        set i to i + 1
                        if (\(property) of t as text) contains \(quoted) then
                            \(found(select).replacingOccurrences(of: "\n", with: "\n                    "))
                        end if
                    end repeat
                end repeat
                return \(otherwise)
            end tell
        end timeout
        """
    }

    public static func focus(bundleIdentifier: String, title: String) async -> Bool {
        guard let source = script(bundleIdentifier: bundleIdentifier, title: title) else { return false }
        return await run(source, in: bundleIdentifier)?.booleanValue ?? false
    }

    public static func url(bundleIdentifier: String, title: String) async -> URL? {
        guard let source = urlScript(bundleIdentifier: bundleIdentifier, title: title) else { return nil }
        return await run(source, in: bundleIdentifier)?.stringValue.flatMap { $0.isEmpty ? nil : URL(string: $0) }
    }

    static func run(_ source: String, in bundleIdentifier: String) async -> NSAppleEventDescriptor? {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                AutomationPermission.waitForAnswer(toControl: bundleIdentifier)
                var error: NSDictionary?
                let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
                if let error {
                    log.error("Script failed: \(error[NSAppleScript.errorMessage] as? String ?? "", privacy: .public)")
                }
                continuation.resume(returning: error == nil ? result : nil)
            }
        }
    }
}
