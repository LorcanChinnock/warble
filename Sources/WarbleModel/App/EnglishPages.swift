public enum EnglishPages {
    public static func needNotice(appLanguage: String?) -> Bool {
        guard let code = appLanguage?.split(separator: "-").first else { return false }
        return code != "en"
    }
}
