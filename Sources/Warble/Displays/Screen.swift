import AppKit
import WarbleCore

extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }

    var menuBarHeight: CGFloat {
        MenuBar.height(screenFrame: frame, visibleFrame: visibleFrame, safeAreaTop: safeAreaInsets.top)
    }

    var notch: CGRect? {
        MenuBar.notch(safeAreaTop: safeAreaInsets.top, leftArea: auxiliaryTopLeftArea, rightArea: auxiliaryTopRightArea)
    }

    var cutout: CGRect? {
        guard UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)["notchPreviewHousing"] as? String == "pill", self == NSScreen.screens.first else { return nil }
        return VirtualNotch.previewCutout(in: frame)
    }

    var uuid: String {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(displayID)?.takeRetainedValue() else { return "\(displayID)" }
        return CFUUIDCreateString(nil, uuid) as String
    }

    static var notchDisplays: [NotchDisplay] {
        let arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        let ignoresNotch = arguments["notchPreviewVirtual"] != nil || arguments["notchPreviewHousing"] != nil
        return screens.enumerated().map { index, screen in
            NotchDisplay(
                id: screen.uuid, frame: screen.frame, menuBarHeight: screen.menuBarHeight,
                notch: ignoresNotch ? nil : screen.notch, cutout: screen.cutout, isMain: index == 0
            )
        }
    }

    static var underPointer: NSScreen? {
        let location = NSEvent.mouseLocation
        return screens.first { NSMouseInRect(location, $0.frame, false) } ?? main
    }
}
