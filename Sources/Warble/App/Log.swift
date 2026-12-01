import Foundation
import os

extension Logger {
    static func warble(_ category: String) -> Logger {
        Logger(subsystem: Bundle.main.bundleIdentifier ?? "Warble", category: category)
    }
}
