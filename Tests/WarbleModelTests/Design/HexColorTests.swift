import Foundation
import Testing
@testable import WarbleModel

@Test(arguments: [
    (30.0 / 255, 144.0 / 255, 1.0, 1.0, "#1E90FF"),
    (0, 0, 0, 1, "#000000"),
    (1, 0, 0, 0.5, "#FF000080"),
    (1, 0, 0, 0, "#FF000000"),
    (1.2, -0.1, 0.5, 1.5, "#FF0080"),
])
func aColourIsWrittenAsCapitalHexWithItsAlphaOnlyWhenTranslucent(_ colour: (Double, Double, Double, Double, String)) {
    #expect(HexColor.string(red: colour.0, green: colour.1, blue: colour.2, alpha: colour.3) == colour.4)
}

@Test(arguments: ["#1E90FF", "1e90ff", " #1E90FF ", "#1E90FFFF"])
func hexParsesWithOrWithoutHashInEitherCase(_ hex: String) throws {
    let c = try #require(HexColor.components(hex))
    #expect(c.red == 30.0 / 255)
    #expect(c.green == 144.0 / 255)
    #expect(c.blue == 1)
    #expect(c.alpha == 1)
}

@Test func shortHexDoublesEachDigit() throws {
    let c = try #require(HexColor.components("#F0A"))
    #expect(c.red == 1)
    #expect(c.green == 0)
    #expect(c.blue == 170.0 / 255)
}

@Test func hexReadsAlpha() throws {
    #expect(try #require(HexColor.components("#FF000080")).alpha == 128.0 / 255)
}

@Test(arguments: ["", "#", "#12", "#12345", "#1234567", "#GGGGGG", "#12 456", "red", "##123456", "#１２３４５６"])
func malformedHexIsRejected(_ hex: String) {
    #expect(HexColor.components(hex) == nil)
}

@Test func hexRoundTripsEveryByte() throws {
    for byte in 0...255 {
        let value = CGFloat(byte) / 255
        let hex = HexColor.string(red: value, green: value, blue: value, alpha: value)
        let c = try #require(HexColor.components(hex))
        #expect(HexColor.string(red: c.red, green: c.green, blue: c.blue, alpha: c.alpha) == hex)
    }
}
