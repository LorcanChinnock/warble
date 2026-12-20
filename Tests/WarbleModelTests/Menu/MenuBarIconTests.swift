import Foundation
import Testing
@testable import WarbleModel

@Test(arguments: [(true, false, true), (false, false, false), (false, true, true), (true, true, true)])
func theMenuBarIconShowsUnlessItsHiddenAndComesBackWhileAnUpdateWaits(_ icon: (Bool, Bool, Bool)) {
    #expect(MenuBarIcon.isVisible(shown: icon.0, updateWaiting: icon.1) == icon.2)
}
