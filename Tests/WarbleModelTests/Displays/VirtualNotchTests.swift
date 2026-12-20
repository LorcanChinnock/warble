#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation
import Testing
@testable import WarbleModel

private let builtIn = NotchDisplay(
    id: "built-in", frame: CGRect(x: 0, y: 0, width: 1512, height: 982), menuBarHeight: 32,
    notch: CGRect(x: 663, y: 950, width: 185, height: 32), isMain: true
)
private let external = NotchDisplay(
    id: "external", frame: CGRect(x: 1512, y: 0, width: 2560, height: 1440), menuBarHeight: 24, notch: nil, isMain: false
)

private func main(_ display: NotchDisplay) -> NotchDisplay {
    var display = display
    display.isMain = true
    return display
}

private let externalHousing = VirtualNotch.housing(in: external.frame, menuBarHeight: 24)

@Test(arguments: [
    CGRect(x: 1512, y: 0, width: 2560, height: 1440),
    CGRect(x: 0, y: 0, width: 1365, height: 768),
    CGRect(x: -1441, y: -900, width: 1441, height: 900),
])
func theVirtualHousingSitsAtTheTopCentreOnAWholePointAsTallAsTheMenuBar(_ frame: CGRect) {
    let housing = VirtualNotch.housing(in: frame, menuBarHeight: 24)
    #expect(housing.height == 24)
    #expect(housing.maxY == frame.maxY)
    #expect(abs(housing.midX - frame.midX) <= 0.5)
    #expect(housing.minX == housing.minX.rounded())
    #expect(housing.width > 0)
    #expect(frame.contains(housing))
}

@Test func aHiddenMenuBarStillGetsAHousingAtTheTopEdge() {
    let housing = VirtualNotch.housing(in: external.frame, menuBarHeight: 0)
    #expect(housing.height > 0)
    #expect(housing.maxY == external.frame.maxY)
    #expect(external.frame.contains(housing))
}

@Test func onlyTheRealNotchShowsWhileTheBuiltInDisplayIsMain() throws {
    let notch = try #require(builtIn.notch)
    #expect(VirtualNotch.housings([builtIn, external]) == [NotchHousing(display: "built-in", frame: notch, isVirtual: false)])
}

@Test func anExternalMainDisplayDrawsOneBesideAnOpenLid() throws {
    var laptop = builtIn
    laptop.isMain = false
    let notch = try #require(laptop.notch)
    #expect(VirtualNotch.housings([laptop, main(external)]) == [
        NotchHousing(display: "built-in", frame: notch, isVirtual: false),
        NotchHousing(display: "external", frame: externalHousing, isVirtual: true),
    ])
}

@Test func theMainDisplayTakesOverWhenTheLidCloses() {
    let housings = VirtualNotch.housings([main(external)])
    #expect(housings == [NotchHousing(display: "external", frame: externalHousing, isVirtual: true)])
}

@Test func aMacWithoutANotchDrawsOneOnItsMainDisplay() {
    var air = builtIn
    air.notch = nil
    let housings = VirtualNotch.housings([air, external])
    #expect(housings.map(\.display) == ["built-in"])
    #expect(housings.map(\.isVirtual) == [true])
}

@Test func aCutoutIsARealPillHousingAndNotAVirtualNotch() {
    var air = builtIn
    air.notch = nil
    air.cutout = VirtualNotch.previewCutout(in: air.frame)
    #expect(VirtualNotch.housings([air]) == [
        NotchHousing(display: "built-in", frame: VirtualNotch.previewCutout(in: air.frame), isVirtual: false, shape: .pill),
    ])
}

@Test func aNotchWinsOverACutoutOnTheSameDisplay() throws {
    var both = builtIn
    both.cutout = VirtualNotch.previewCutout(in: both.frame)
    let housing = try #require(VirtualNotch.housings([both]).first)
    #expect(housing.shape == .notch)
    #expect(housing.frame == both.notch)
}

@Test func aCutoutOnADisplayThatIsNotMainStillGetsAHousing() {
    var second = builtIn
    second.notch = nil
    second.isMain = false
    second.cutout = VirtualNotch.previewCutout(in: second.frame)
    #expect(VirtualNotch.housings([main(external), second]).map(\.shape) == [.notch, .pill])
}

@Test func thePreviewCutoutIsCentredBelowTheTopEdge() {
    let cutout = VirtualNotch.previewCutout(in: builtIn.frame)
    #expect(cutout.midX == builtIn.frame.midX)
    #expect(cutout.maxY < builtIn.frame.maxY)
}

@Test func otherDisplaysDrawNothing() {
    var second = external
    second.id = "second"
    #expect(VirtualNotch.housings([main(external), second]).map(\.display) == ["external"])
}
