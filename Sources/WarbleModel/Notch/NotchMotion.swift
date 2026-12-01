import Foundation

public enum NotchMotion {
    public static let morph: TimeInterval = 0.3
    public static let contentDelay: TimeInterval = 0.1
    public static let contentIn: TimeInterval = 0.22
    public static let contentOut: TimeInterval = 0.12

    public static let artScale = 0.6
    public static let artDelay: TimeInterval = 0.06
    public static let artGrow: TimeInterval = 0.3

    public static let barsDelay: TimeInterval = 0.16
    public static let barStagger: TimeInterval = 0.05
    public static let barRise: TimeInterval = 0.26
    public static let barDrop: TimeInterval = 0.14

    public static func barDelay(_ index: Int, reduceMotion: Bool = false) -> TimeInterval {
        reduceMotion ? 0 : barsDelay + Double(index) * barStagger
    }

    public static func barsRisen(count: Int, reduceMotion: Bool = false) -> TimeInterval {
        guard count > 0 else { return 0 }
        return reduceMotion ? 0 : barDelay(count - 1) + barRise
    }

    public static let trackArtOut: TimeInterval = 0.18
    public static let trackArtIn: TimeInterval = 0.25
    public static let trackArtScale = 0.9
    public static let trackArtSpringDuration: TimeInterval = 0.45
    public static let trackArtSpringBounce = 0.3
    public static let trackTileWidth: TimeInterval = 0.3

    public static let trackLineDelay: TimeInterval = 0.05
    public static let trackLineStagger: TimeInterval = 0.05
    public static let trackLineIn: TimeInterval = 0.28
    public static let trackLineOut: TimeInterval = 0.12
    public static let trackLineOffset = 8.0

    public static func trackLineStart(_ index: Int, reduceMotion: Bool = false) -> TimeInterval {
        reduceMotion ? 0 : trackLineDelay + Double(index) * trackLineStagger
    }
    public static let pressScale = 0.88
    public static let pressNudge: Double = 3
    public static let pressDown: TimeInterval = 0.08
    public static let pressReleaseResponse: TimeInterval = 0.32
    public static let pressReleaseDamping = 0.55
    public static let symbolSwap: TimeInterval = 0.3
    public static let volumeEase: TimeInterval = 0.18
    public static let statusSymbolSwap: TimeInterval = 0.2
}

extension NotchMotion {
    public static let heartPopScale = 1.3
    public static let heartPopUp: TimeInterval = 0.12
    public static let heartSettle: TimeInterval = 0.35
    public static let heartAppearScale = 0.5
    public static let heartAppear: TimeInterval = 0.25

    public static let dotScale = 0.2
    public static let dotChange: TimeInterval = 0.25

    public static let riseDistance = 6.0
    public static let rise: TimeInterval = 0.3
    public static let recallStagger: TimeInterval = 0.05
    public static let playHoverScale = 1.2
    public static let playHover: TimeInterval = 0.18

    public static func recallDelay(_ index: Int, reduceMotion: Bool = false) -> TimeInterval {
        reduceMotion ? contentDelay : contentDelay + Double(index) * recallStagger
    }
}
