import AppKit
import os
import WarbleCore

private let log = Logger.warble("displays")

@MainActor
enum FullScreenSpaces {
    private typealias MainConnection = @convention(c) () -> Int32
    private typealias CopyDisplaySpaces = @convention(c) (Int32) -> Unmanaged<CFArray>?

    private static let functions: (MainConnection, CopyDisplaySpaces)? = {
        guard let handle = dlopen(nil, RTLD_LAZY),
              let main = dlsym(handle, "CGSMainConnectionID"), let copy = dlsym(handle, "CGSCopyManagedDisplaySpaces")
        else {
            log.error("Can't read Spaces, so a full-screen app won't hide the notch")
            return nil
        }
        return (unsafeBitCast(main, to: MainConnection.self), unsafeBitCast(copy, to: CopyDisplaySpaces.self))
    }()

    static func displays() -> Set<String> {
        guard let (main, copy) = functions, let spaces = copy(main())?.takeRetainedValue() as? [[String: Any]] else { return [] }
        return FullScreenDisplays.from(spaces: spaces, allDisplays: NSScreen.screens.map(\.uuid))
    }
}
