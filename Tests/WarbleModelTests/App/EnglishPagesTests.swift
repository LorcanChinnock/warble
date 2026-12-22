import Testing
@testable import WarbleModel

@Test(arguments: [("en", false), ("en-GB", false), (nil, false), ("de", true), ("pt-BR", true), ("zh-Hans", true)] as [(String?, Bool)])
func onlyPeopleReadingWarbleInAnotherLanguageAreToldAPageIsInEnglish(appLanguage: String?, needsNotice: Bool) {
    #expect(EnglishPages.needNotice(appLanguage: appLanguage) == needsNotice)
}
