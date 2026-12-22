import Foundation
import Testing
@testable import WarbleModel

@Test(arguments: [
    (PauseDelay.always, VirtualNotchVisibility.whenPlaying, PreviewEnding.paused),
    (.always, .always, .paused),
    (.always, .off, .bareScreen),
    (.tenSeconds, .always, .emptyNotch),
    (.tenSeconds, .whenPlaying, .bareScreen),
    (.tenSeconds, .off, .bareScreen),
    (.oneMinute, .always, .emptyNotch),
    (.oneMinute, .whenPlaying, .bareScreen),
    (.oneMinute, .off, .bareScreen),
])
func aPreviewEndsOnWhatTheNotchWouldShow(pauseDelay: PauseDelay, visibility: VirtualNotchVisibility, ending: PreviewEnding) {
    #expect(PreviewEnding(pauseDelay: pauseDelay, visibility: visibility) == ending)
}
