import Testing
@testable import WarbleModel

@Test func aSpeakerNameShortensFromItsEndOneCharacterAtATime() {
    #expect(SpeakerName.shortenings(of: "Café") == ["Café", "Caf…", "Ca…", "C…"])
}

@Test func aShortenedSpeakerNameHasNoSpaceBeforeItsEllipsis() {
    #expect(SpeakerName.shortenings(of: "A B") == ["A B", "A…", "A…"])
}

@Test func aNameTooShortToShortenStaysAsItIs() {
    #expect(SpeakerName.shortenings(of: "A") == ["A"])
    #expect(SpeakerName.shortenings(of: "") == [""])
}
