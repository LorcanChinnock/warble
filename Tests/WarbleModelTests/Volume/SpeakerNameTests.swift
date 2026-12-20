import Testing
@testable import WarbleModel

@Test(arguments: [
    ("Café", ["Café", "Caf…", "Ca…", "C…"]),
    ("A B", ["A B", "A…"]),
    ("A", ["A"]),
    ("", [""]),
])
func aSpeakerNameShortensFromItsEndWithNoSpaceBeforeItsEllipsis(name: String, shortenings: [String]) {
    #expect(SpeakerName.shortenings(of: name) == shortenings)
}
