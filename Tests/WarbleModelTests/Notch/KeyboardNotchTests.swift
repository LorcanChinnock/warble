import Foundation
import Testing
@testable import WarbleModel

private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
private let builtIn = NotchHousing(display: "built-in", frame: CGRect(x: 856, y: 1205.5, width: 208, height: 37.5), isVirtual: false)
private let external = NotchHousing(display: "external", frame: CGRect(x: 2800, y: 1400, width: 160, height: 24), isVirtual: true)
private let song = PlaybackState(bundleIdentifier: "com.apple.Music", title: "Song", artist: "Artist", elapsedTimestamp: start, rate: 1)

private func state(_ housings: [NotchHousing] = [builtIn, external], playing: PlaybackState? = song) -> AppState {
    var state = AppState()
    _ = reduce(&state, .housingsChanged(housings), now: start)
    if let playing {
        _ = reduce(&state, .playbackReported(playing), now: start)
    }
    return state
}

@Test func theKeyboardOpensTheNotchThePointerIsOn() {
    var state = state()
    let effects = reduce(&state, .openWithKeyboard(pointerOn: "external"), now: start)
    #expect(state.notchState("external") == .expanded)
    #expect(state.notchState("built-in") == .resting)
    #expect(state.keyboardDisplay == "external")
    #expect(effects.contains(.takeEscape(true)))
}

@Test func withThePointerElsewhereTheKeyboardOpensTheRealNotch() {
    var state = state()
    _ = reduce(&state, .openWithKeyboard(pointerOn: nil), now: start)
    #expect(state.keyboardDisplay == "built-in")
}

@Test func withNoRealNotchTheKeyboardOpensADrawnOne() {
    var state = state([external])
    _ = reduce(&state, .openWithKeyboard(pointerOn: nil), now: start)
    #expect(state.keyboardDisplay == "external")
}

@Test func openingAnotherNotchFromTheKeyboardClosesTheFirst() {
    var state = state()
    _ = reduce(&state, .openWithKeyboard(pointerOn: "external"), now: start)
    _ = reduce(&state, .openWithKeyboard(pointerOn: "built-in"), now: start)
    #expect(state.keyboardDisplay == "built-in")
    #expect(state.notchState("external") == .resting)
}

@Test func escapeClosesANotchOpenedFromTheKeyboard() {
    var state = state()
    _ = reduce(&state, .openWithKeyboard(pointerOn: nil), now: start)
    let effects = reduce(&state, .dismiss(except: nil), now: start)
    #expect(state.keyboardDisplay == nil)
    #expect(state.notchState("built-in") == .resting)
    #expect(effects.contains(.takeEscape(false)))
}

@Test func aNotchGivesUpTheKeyboardWhenItsDisplayGoes() {
    var state = state()
    _ = reduce(&state, .openWithKeyboard(pointerOn: "external"), now: start)
    _ = reduce(&state, .housingsChanged([builtIn]), now: start)
    #expect(state.keyboardDisplay == nil)
    #expect(!state.takesEscape)
}

@Test func aNotchGivesUpTheKeyboardWhenAnAppGoesFullScreen() {
    var state = state()
    _ = reduce(&state, .openWithKeyboard(pointerOn: "external"), now: start)
    _ = reduce(&state, .fullScreenChanged(["external"]), now: start)
    #expect(state.keyboardDisplay == nil)
    #expect(state.notchState("external") == .hidden)
}

@Test func losingTheKeyboardLeavesANotchOpenUnderThePointer() {
    var state = state()
    _ = reduce(&state, .openWithKeyboard(pointerOn: "external"), now: start)
    _ = reduce(&state, .pointer(display: "built-in", inside: true), now: start)
    _ = reduce(&state, .tick, now: start + HoverIntent.expandDelay)
    _ = reduce(&state, .hover(display: "external", .dismiss), now: start + 1)
    #expect(state.notchState("external") == .resting)
    #expect(state.notchState("built-in") == .expanded)
}

@Test func withNothingPlayingTheKeyboardStillOpensARealNotch() {
    var state = state(playing: nil)
    #expect(state.canOpenWithKeyboard)
    _ = reduce(&state, .openWithKeyboard(pointerOn: nil), now: start)
    #expect(state.notchState("built-in") == .note)
}

@Test func withNoNotchShowingThereIsNothingToOpen() {
    var state = state([external], playing: nil)
    #expect(!state.canOpenWithKeyboard)
    #expect(reduce(&state, .openWithKeyboard(pointerOn: nil), now: start).isEmpty)
    #expect(state.keyboardDisplay == nil)
}

@Test func aNotchOpenedWithThePointerDoesntTakeTheKeyboard() {
    var state = state()
    _ = reduce(&state, .pointer(display: "built-in", inside: true), now: start)
    _ = reduce(&state, .tick, now: start + HoverIntent.expandDelay)
    #expect(state.notchState("built-in") == .expanded)
    #expect(state.keyboardDisplay == nil)
}
