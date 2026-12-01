import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
@testable import WarbleCore
import WarbleModel

@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["WARBLE_PERF"] != nil, "Runs from Tests/Perf.xctestplan (make perf)"))
struct PerfTests {
    @Test func readingANewTrackWithItsArtStaysInBudget() throws {
        let line = try trackLine(art: cover())
        let time = try fastest {
            var stream = AdapterStream()
            let changed = try stream.apply(line, at: .now)
            #expect(changed)
        }
        try check(time, budget: .microseconds(Budget.trackLine), "New track with art")
    }

    @Test func readingAPauseStaysInBudget() throws {
        var stream = AdapterStream()
        try stream.apply(try trackLine(art: cover()), at: .now)
        var playing = true
        let time = try fastest {
            playing.toggle()
            let changed = try stream.apply(Data(#"{"type":"data","diff":true,"payload":{"playing":\#(playing)}}"#.utf8), at: .now)
            #expect(changed)
        }
        try check(time, budget: .microseconds(Budget.pauseLine), "Pause")
    }

    @Test func pickingTheArtsColoursStaysInBudget() throws {
        let art = try cover()
        let time = try fastest {
            #expect(ArtworkColours(data: art) != nil)
        }
        try check(time, budget: .microseconds(Budget.artworkColours), "Artwork colours")
    }
}

private enum Budget {
    static let trackLine = 1012.0
    static let pauseLine = 16.2
    static let artworkColours = 2809.0
}

private func fastest(_ body: () throws -> Void) throws -> Duration {
    try body()
    let clock = ContinuousClock()
    let start = clock.now
    var best = Duration.seconds(Int64.max)
    var runs = 0
    while runs < 15 || clock.now - start < .milliseconds(500) {
        best = min(best, try clock.measure(body))
        runs += 1
    }
    return best
}

private func check(_ time: Duration, budget: Duration, _ name: String) throws {
    print("\(name): \(describe(time)), budget \(describe(budget))")
    record(name, describe(time), describe(budget))
    #expect(time <= budget, "\(name) took \(time), over its \(budget) budget")
}

private func describe(_ duration: Duration) -> String {
    let microseconds = Double(duration.components.seconds) * 1e6 + Double(duration.components.attoseconds) / 1e12
    return microseconds >= 1000 ? String(format: "%.2f ms", microseconds / 1000) : String(format: "%.2f µs", microseconds)
}

private func record(_ name: String, _ measured: String, _ budget: String) {
    guard let path = ProcessInfo.processInfo.environment["WARBLE_PERF_RESULTS"], let handle = FileHandle(forWritingAtPath: path) else {
        return
    }
    defer { try? handle.close() }
    _ = try? handle.seekToEnd()
    try? handle.write(contentsOf: Data("\(name)\t\(measured)\t\(budget)\n".utf8))
}

private func cover() throws -> Data {
    let side = 600
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let context = try #require(CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
    let colours = [CGColor(srgbRed: 0.8, green: 0.2, blue: 0.3, alpha: 1), CGColor(srgbRed: 0.1, green: 0.2, blue: 0.6, alpha: 1)] as CFArray
    let gradient = try #require(CGGradient(colorsSpace: space, colors: colours, locations: nil))
    context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: side, y: side), options: [])
    var seed: UInt64 = 42
    func next() -> Double {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return Double(seed >> 33) / Double(1 << 31)
    }
    for _ in 0..<200 {
        context.setFillColor(CGColor(srgbRed: next(), green: next(), blue: next(), alpha: 0.6))
        let size = 10 + next() * 60
        context.fillEllipse(in: CGRect(x: next() * Double(side), y: next() * Double(side), width: size, height: size))
    }
    let image = try #require(context.makeImage())
    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
    CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary)
    #expect(CGImageDestinationFinalize(destination))
    return data as Data
}

private func trackLine(art: Data) throws -> Data {
    let payload: [String: Any] = [
        "bundleIdentifier": "com.apple.Music",
        "title": "A track with a title long enough to scroll",
        "artist": "An artist",
        "album": "An album",
        "playing": true,
        "playbackRate": 1,
        "durationMicros": 240_000_000,
        "elapsedTimeMicros": 0,
        "timestampEpochMicros": Date.now.timeIntervalSince1970 * 1_000_000,
        "artworkMimeType": "image/jpeg",
        "artworkData": art.base64EncodedString(),
    ]
    return try JSONSerialization.data(withJSONObject: ["type": "data", "diff": false, "payload": payload])
}
