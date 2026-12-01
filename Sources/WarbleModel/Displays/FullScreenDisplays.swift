import Foundation

public enum FullScreenDisplays {
    static let fullScreenType = 4

    public static func from(spaces: [[String: Any]], allDisplays: [String]) -> Set<String> {
        var displays: Set<String> = []
        for display in spaces {
            guard let current = display["Current Space"] as? [String: Any], current["type"] as? Int == fullScreenType,
                  let id = display["Display Identifier"] as? String
            else { continue }
            if id == "Main" {
                displays.formUnion(allDisplays)
            } else {
                displays.insert(id)
            }
        }
        return displays
    }
}
