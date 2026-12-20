#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation
import Testing
@testable import WarbleModel

private let notch = CGRect(x: 856, y: 1205.5, width: 208, height: 37.5)

@Test func hiddenDrawsNothingAndEmptyDrawsJustTheHousing() {
    #expect(NotchLayout.frame(.hidden, notch: notch) == nil)
    #expect(NotchLayout.frame(.empty, notch: notch) == notch)
}

@Test func restingWidensTheNotchEquallyOnBothSides() throws {
    let frame = try #require(NotchLayout.frame(.resting, notch: notch))
    #expect(frame.width > notch.width)
    #expect(notch.minX - frame.minX == frame.maxX - notch.maxX)
    #expect(frame.minY == notch.minY)
    #expect(frame.maxY == notch.maxY)
}

@Test func expandedIsCentredOnTheNotchAndReachesFurtherDown() throws {
    let frame = try #require(NotchLayout.frame(.expanded, notch: notch))
    #expect(frame.midX == notch.midX)
    #expect(frame.maxY == notch.maxY)
    #expect(frame.minY < notch.minY)
    #expect(frame.contains(notch))
}

@Test func expandedWidensWithTheNotch() throws {
    let wide = CGRect(x: 840, y: 1205.5, width: 240, height: 37.5)
    let narrow = try #require(NotchLayout.frame(.expanded, notch: notch))
    let expanded = try #require(NotchLayout.frame(.expanded, notch: wide))
    #expect(expanded.width > narrow.width)
    #expect(expanded.midX == wide.midX)
    #expect(expanded.contains(wide))
}

@Test(arguments: CardSize.allCases)
func onlyTheHousingCountsAsOnTheNotchWhileResting(cardSize: CardSize) {
    for state in NotchState.allCases {
        let area = NotchLayout.hoverArea(state, notch: notch, cardSize: cardSize)
        switch state {
        case .hidden: #expect(area == nil)
        case .empty, .resting: #expect(area == notch)
        case .note, .recall, .expanded: #expect(area == NotchLayout.frame(state, notch: notch, cardSize: cardSize))
        }
    }
}

@Test(arguments: [NotchState.note, .recall])
func theNoteAndThePlayAgainCardHangUnderTheHousingAsWideAsTheWings(state: NotchState) throws {
    let card = try #require(NotchLayout.frame(state, notch: notch))
    let resting = try #require(NotchLayout.frame(.resting, notch: notch))
    let expanded = try #require(NotchLayout.frame(.expanded, notch: notch, cardSize: .small))
    #expect(card.maxY == notch.maxY)
    #expect(card.minY < notch.minY)
    #expect(card.minX == resting.minX)
    #expect(card.maxX == resting.maxX)
    #expect(card.height < expanded.height)
}

@Test(arguments: fifteenInchAir)
func theCornersAreTheHousingsAtEveryScale(_ scale: MeasuredScale) throws {
    let notch = try #require(MenuBar.notch(safeAreaTop: scale.safeAreaTop, leftArea: scale.leftArea, rightArea: scale.rightArea))
    let pixels = scale.pixelsPerPoint
    let radius = NotchLayout.cornerRadius(notch: notch) * pixels
    #expect(abs(radius - NotchLayout.cornerRatio * 56) <= NotchLayout.cornerRatio * 0.5 * pixels)
}

@Test(arguments: fifteenInchAir)
func eachWingHoldsItsContentWithTheSameMarginAllRound(_ scale: MeasuredScale) throws {
    let notch = try #require(MenuBar.notch(safeAreaTop: scale.safeAreaTop, leftArea: scale.leftArea, rightArea: scale.rightArea))
    let wing = NotchLayout.wing(notch: notch)
    let inset = NotchLayout.inset(notch: notch)
    #expect(inset > 0)
    #expect(wing - 2 * inset == notch.height - 2 * inset)
    #expect(wing - 2 * inset > 0)
    let resting = try #require(NotchLayout.frame(.resting, notch: notch))
    #expect(notch.minX - resting.minX == wing)
    #expect(resting.maxX - notch.maxX == wing)
    #expect(resting.minY == notch.minY)
    #expect(resting.height == notch.height)
    let expanded = try #require(NotchLayout.frame(.expanded, notch: notch))
    #expect(expanded.contains(resting))
}

@Test(arguments: fifteenInchAir)
func theWindowCoversWholePointsAndStaysCentredOnTheHousing(_ scale: MeasuredScale) throws {
    let notch = try #require(MenuBar.notch(safeAreaTop: scale.safeAreaTop, leftArea: scale.leftArea, rightArea: scale.rightArea))
    for state in NotchState.allCases {
        let frame = NotchLayout.frame(state, notch: notch) ?? notch
        let window = NotchLayout.window(for: frame)
        #expect(window == window.integral)
        #expect(window.contains(frame))
        #expect(window.maxY == frame.maxY)
        #expect(window.midX == notch.midX)
    }
}

@Test func aWindowAtAHalfPointGrowsOnBothSides() {
    let notch = CGRect(x: 456.5, y: 643, width: 111, height: 20)
    #expect(NotchLayout.window(for: notch) == CGRect(x: 456, y: 643, width: 112, height: 20))
}

@Test func theCardSizeScalesExpandedAboutTheHousing() throws {
    let standard = try #require(NotchLayout.frame(.expanded, notch: notch))
    #expect(NotchLayout.frame(.expanded, notch: notch, cardSize: .standard) == standard)
    for size in CardSize.allCases {
        let frame = try #require(NotchLayout.frame(.expanded, notch: notch, cardSize: size))
        #expect(abs(frame.width - standard.width * size.scale) < 0.001)
        #expect(abs(frame.height - standard.height * size.scale) < 0.001)
        #expect(frame.midX == notch.midX)
        #expect(abs(frame.maxY - notch.maxY) < 0.001)
    }
}

@Test func theCardSizeNeverChangesTheClosedStates() {
    for state in [NotchState.empty, .resting, .hidden] {
        for size in CardSize.allCases {
            #expect(NotchLayout.frame(state, notch: notch, cardSize: size) == NotchLayout.frame(state, notch: notch))
        }
    }
}

@Test func everyCardSizeContainsTheRestingNotch() throws {
    let resting = try #require(NotchLayout.frame(.resting, notch: notch))
    for size in CardSize.allCases {
        let expanded = try #require(NotchLayout.frame(.expanded, notch: notch, cardSize: size))
        #expect(expanded.minX <= resting.minX && expanded.maxX >= resting.maxX)
        #expect(expanded.minY <= resting.minY && expanded.maxY >= resting.maxY - 0.001)
    }
}

@Test func aPillIsRoundAndHasNoFlare() {
    let pill = CGRect(x: 600, y: 740, width: 126, height: 30)
    #expect(NotchLayout.cornerRadius(notch: pill, shape: .pill) == 15)
    #expect(NotchLayout.topCornerRadius(notch: pill, shape: .pill) == 0)
    #expect(NotchLayout.topCornerRadius(notch: pill) > 0)
}

@Test func aPillsCardHangsFromThePillAndKeepsTheGapAboveIt() throws {
    let pill = CGRect(x: 600, y: 740, width: 126, height: 30)
    let card = try #require(NotchLayout.frame(.expanded, notch: pill))
    #expect(card.maxY == pill.maxY)
    #expect(card.midX == pill.midX)
    #expect(NotchLayout.hoverArea(.resting, notch: pill) == pill)
    #expect(NotchLayout.window(for: pill, flare: NotchLayout.topCornerRadius(notch: pill, shape: .pill)) == pill)
}

@Test func theFlareReachesOutsideTheFrameOnBothSides() {
    let notch = CGRect(x: 456, y: 643, width: 112, height: 20)
    #expect(NotchLayout.window(for: notch, flare: 6) == CGRect(x: 450, y: 643, width: 124, height: 20))
}

private let previewNotch = CGRect(x: 0, y: 0, width: 160, height: 24)

@Test func thePreviewScaleFitsTheLargeCardAndItsMarginIntoTheStrip() throws {
    let scale = NotchLayout.previewScale(fitting: 150, notch: previewNotch, margin: 10)
    let heights = try CardSize.allCases.map { try #require(NotchLayout.frame(.expanded, notch: previewNotch, cardSize: $0)).height }
    let large = try #require(NotchLayout.frame(.expanded, notch: previewNotch, cardSize: .large))
    #expect(large.height == heights.max())
    #expect(abs(large.height * scale + 10 - 150) < 0.0001)
}

@Test func everyCardSizeStillDiffersInThePreview() throws {
    let scale = NotchLayout.previewScale(fitting: 150, notch: previewNotch, margin: 10)
    let heights = try CardSize.allCases.map { try #require(NotchLayout.frame(.expanded, notch: previewNotch, cardSize: $0)).height * scale }
    #expect(heights == heights.sorted())
    #expect(Set(heights).count == CardSize.allCases.count)
    #expect(heights.allSatisfy { $0 <= 140 })
}

@Test func thePreviewIsNeverDrawnLargerThanLife() {
    #expect(NotchLayout.previewScale(fitting: 1000, notch: previewNotch, margin: 10) == 1)
    #expect(NotchLayout.previewScale(fitting: 5, notch: previewNotch, margin: 10) == 0)
}
