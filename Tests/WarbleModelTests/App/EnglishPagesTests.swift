import Testing
@testable import WarbleModel

@Test func onlyPeopleReadingWarbleInAnotherLanguageAreToldAPageIsInEnglish() {
    #expect(!EnglishPages.needNotice(appLanguage: "en"))
    #expect(!EnglishPages.needNotice(appLanguage: "en-GB"))
    #expect(!EnglishPages.needNotice(appLanguage: nil))
    #expect(EnglishPages.needNotice(appLanguage: "de"))
    #expect(EnglishPages.needNotice(appLanguage: "pt-BR"))
    #expect(EnglishPages.needNotice(appLanguage: "zh-Hans"))
}
