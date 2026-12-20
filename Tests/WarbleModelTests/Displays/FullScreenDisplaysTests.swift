import Foundation
import Testing
@testable import WarbleModel

private func display(_ id: String, spaceType: Int?) -> [String: Any] {
    var display: [String: Any] = ["Display Identifier": id]
    if let spaceType {
        display["Current Space"] = ["type": spaceType]
    }
    return display
}

@Test(arguments: [
    ([("A", 4), ("B", 0)], ["A", "B"], ["A"]),
    ([("A", 0)], ["A"], []),
    ([("Main", 4)], ["A", "B"], ["A", "B"]),
    ([("Main", 0)], ["A", "B"], []),
    ([], ["A"], []),
] as [([(String, Int)], [String], Set<String>)])
func onlyDisplaysInAFullScreenSpaceShowAFullScreenApp(_ setup: ([(String, Int)], [String], Set<String>)) {
    let spaces = setup.0.map { display($0.0, spaceType: $0.1) }
    #expect(FullScreenDisplays.from(spaces: spaces, allDisplays: setup.1) == setup.2)
}

@Test func entriesWithoutASpaceOrAnIdentifierAreSkipped() {
    let spaces: [[String: Any]] = [display("A", spaceType: nil), ["Current Space": ["type": 4]]]
    #expect(FullScreenDisplays.from(spaces: spaces, allDisplays: ["A"]).isEmpty)
}
