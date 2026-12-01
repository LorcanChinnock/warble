import CoreGraphics
import Foundation
import ImageIO

public struct ArtworkColours: Equatable, Sendable {
    public struct RGB: Equatable, Sendable {
        public var red: Double
        public var green: Double
        public var blue: Double

        public init(red: Double, green: Double, blue: Double) {
            self.red = red
            self.green = green
            self.blue = blue
        }

        var brightness: Double { max(red, green, blue) }

        var saturation: Double {
            let brightness = brightness
            return brightness == 0 ? 0 : (brightness - min(red, green, blue)) / brightness
        }

        func brightened(to brightness: Double) -> RGB {
            let current = self.brightness
            guard current < brightness else { return self }
            guard current > 0 else { return RGB(red: brightness, green: brightness, blue: brightness) }
            let scale = brightness / current
            return RGB(red: red * scale, green: green * scale, blue: blue * scale)
        }

        var luminance: Double {
            func linear(_ channel: Double) -> Double {
                channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
        }

        func dimmed(to luminance: Double) -> RGB {
            guard self.luminance > luminance else { return self }
            var low = 0.0
            var high = 1.0
            for _ in 0..<20 {
                let middle = (low + high) / 2
                if RGB(red: red * middle, green: green * middle, blue: blue * middle).luminance > luminance {
                    high = middle
                } else {
                    low = middle
                }
            }
            return RGB(red: red * low, green: green * low, blue: blue * low)
        }

        func mixedIntoWhite(amount: Double) -> RGB {
            RGB(red: 1 - (1 - red) * amount, green: 1 - (1 - green) * amount, blue: 1 - (1 - blue) * amount)
        }

        func distance(to other: RGB) -> Double {
            ((red - other.red) * (red - other.red) + (green - other.green) * (green - other.green) + (blue - other.blue) * (blue - other.blue)).squareRoot()
        }
    }

    public var first: RGB
    public var second: RGB

    public init(first: RGB, second: RGB) {
        self.first = first
        self.second = second
    }

    public var border: RGB { first.brightened(to: 0.8) }

    static let textShare = 0.25

    public var text: RGB { first.mixedIntoWhite(amount: Self.textShare) }

    public init?(data: Data) {
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: Self.side,
            kCGImageSourceCreateThumbnailWithTransform: true,
        ] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else { return nil }
        self.init(image: image)
    }

    public init?(image: CGImage) {
        let side = Self.side
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard drawn else { return nil }

        var buckets: [Int: (red: Double, green: Double, blue: Double, count: Int)] = [:]
        for offset in stride(from: 0, to: pixels.count, by: 4) {
            let alpha = Double(pixels[offset + 3])
            guard alpha >= 128 else { continue }
            let red = Double(pixels[offset]) / alpha
            let green = Double(pixels[offset + 1]) / alpha
            let blue = Double(pixels[offset + 2]) / alpha
            let key = Int(min(red, 1) * 7.99) << 6 | Int(min(green, 1) * 7.99) << 3 | Int(min(blue, 1) * 7.99)
            let bucket = buckets[key, default: (0, 0, 0, 0)]
            buckets[key] = (bucket.red + red, bucket.green + green, bucket.blue + blue, bucket.count + 1)
        }
        let ranked = buckets.values
            .map { bucket in
                let count = Double(bucket.count)
                let colour = RGB(red: bucket.red / count, green: bucket.green / count, blue: bucket.blue / count)
                return (colour: colour, score: count * Self.weight(colour))
            }
            .sorted { $0.score > $1.score }
        guard let first = ranked.first?.colour else { return nil }
        let second = ranked.first { $0.colour.distance(to: first) >= Self.distinct }?.colour
            ?? RGB(red: first.red * 0.6, green: first.green * 0.6, blue: first.blue * 0.6)
        self.first = first.dimmed(to: Self.brightest)
        self.second = second.dimmed(to: Self.brightest)
    }

    private static let side = 32
    private static let distinct = 0.3
    private static let brightest = 0.6

    private static func weight(_ colour: RGB) -> Double {
        let brightness = colour.brightness
        return (colour.saturation + 0.1) * (brightness < 0.15 ? 0.05 : brightness)
    }
}
