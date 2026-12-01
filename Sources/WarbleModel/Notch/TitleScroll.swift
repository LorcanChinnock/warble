import Foundation

public enum TitleScroll {
    public static let speed = 18.0
    public static let gap = 36.0

    public static let startDelay: TimeInterval = 1.5

    public static func scrolls(_ line: TrackTitle.Line, isPlaying: Bool, reduceMotion: Bool) -> Bool {
        line.isCut && isPlaying && !reduceMotion
    }

    public static func scrolls(textWidth: Double, width: Double, isPlaying: Bool, reduceMotion: Bool) -> Bool {
        textWidth > width && isPlaying && !reduceMotion
    }

    public static func distance(textWidth: Double) -> Double {
        textWidth + gap
    }

    public static func duration(textWidth: Double) -> TimeInterval {
        distance(textWidth: textWidth) / speed
    }
}
