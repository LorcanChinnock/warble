import Testing
@testable import WarbleModel

@Test(arguments: [
    (true, false, false, true),
    (false, true, true, true),
    (false, true, false, false),
    (false, false, true, false),
])
func aRightOrControlClickOpensTheMenu(right: Bool, left: Bool, control: Bool, opens: Bool) {
    #expect(NotchClick.opensMenu(isRightButtonDown: right, isLeftButtonDown: left, control: control) == opens)
}
