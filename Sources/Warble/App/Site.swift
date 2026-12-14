import Foundation
import WarbleModel

enum Site {
    static let needsEnglishNotice = EnglishPages.needNotice(appLanguage: Bundle.main.preferredLocalizations.first)

    static let guide = URL(string: "https://warble.lorcanwashere.com/docs/")!
    static let whenNothingShows = URL(string: "https://warble.lorcanwashere.com/docs/when-nothing-shows/")!
    static let changelog = URL(string: "https://warble.lorcanwashere.com/changelog/")!
    static let sponsor = URL(string: "https://warble.lorcanwashere.com/sponsor")!
    static let source = URL(string: "https://github.com/LorcanChinnock/warble")!
    static let adapter = URL(string: "https://github.com/ungive/mediaremote-adapter")!
    static let sparkle = URL(string: "https://sparkle-project.org")!
}
