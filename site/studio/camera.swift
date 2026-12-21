import AppKit
import AVFoundation
import CoreImage

struct Key: Decodable { let t, x, y, w: Double }
struct Shot: Decodable { let from, to, speed: Double; let keys: [Key] }
struct Plan: Decodable { let width, height: Int; let scale: Double; let fade: Double; let shots: [Shot]; let pointer: [[Double]]? }

let arguments = CommandLine.arguments
let asset = AVURLAsset(url: URL(fileURLWithPath: arguments[1]))
let plan = try JSONDecoder().decode(Plan.self, from: Data(contentsOf: URL(fileURLWithPath: arguments[2])))
let output = URL(fileURLWithPath: arguments[3])
try? FileManager.default.removeItem(at: output)

let track = try await asset.loadTracks(withMediaType: .video)[0]
let size = try await track.load(.naturalSize)
let generator = AVAssetImageGenerator(asset: asset)
generator.requestedTimeToleranceBefore = .zero
generator.requestedTimeToleranceAfter = .zero
generator.appliesPreferredTrackTransform = true

let writer = try AVAssetWriter(outputURL: output, fileType: .mov)
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.proRes4444,
    AVVideoWidthKey: plan.width,
    AVVideoHeightKey: plan.height,
])
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: plan.width,
    kCVPixelBufferHeightKey as String: plan.height,
])
writer.add(input)
writer.shouldOptimizeForNetworkUse = true
writer.startWriting()
writer.startSession(atSourceTime: .zero)

_ = NSApplication.shared
let arrow: CIImage = {
    let image = NSCursor.arrow.image
    let size = CGSize(width: image.size.width * 8, height: image.size.height * 8)
    let canvas = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    NSGraphicsContext.current = NSGraphicsContext(cgContext: canvas, flipped: false)
    canvas.interpolationQuality = .high
    image.draw(in: CGRect(origin: .zero, size: size))
    return CIImage(cgImage: canvas.makeImage()!)
}()
let hotSpot = NSCursor.arrow.hotSpot

func pointer(_ path: [[Double]], at t: Double) -> CGPoint? {
    guard let next = path.firstIndex(where: { $0[0] > t }) else { return path.last.map { CGPoint(x: $0[1], y: $0[2]) } }
    if next == 0 { return CGPoint(x: path[0][1], y: path[0][2]) }
    let a = path[next - 1], b = path[next]
    let p = (t - a[0]) / max(b[0] - a[0], 0.0001)
    return CGPoint(x: a[1] + (b[1] - a[1]) * p, y: a[2] + (b[2] - a[2]) * p)
}

let context = CIContext()
let clear = CIImage(color: .clear).cropped(to: CGRect(x: 0, y: 0, width: plan.width, height: plan.height))
let fps = 60.0
var frame = 0

func ease(_ p: Double) -> Double { p < 0.5 ? 4 * p * p * p : 1 - pow(-2 * p + 2, 3) / 2 }

func camera(_ keys: [Key], at t: Double) -> Key {
    guard let next = keys.firstIndex(where: { $0.t > t }) else { return keys.last! }
    if next == 0 { return keys[0] }
    let a = keys[next - 1], b = keys[next]
    let p = ease((t - a.t) / (b.t - a.t))
    return Key(t: t, x: a.x + (b.x - a.x) * p, y: a.y + (b.y - a.y) * p, w: a.w * pow(b.w / a.w, p))
}

var previous: CIImage?
var lastSource: CGImage?

for shot in plan.shots {
    let count = Int(((shot.to - shot.from) / shot.speed) * fps)
    let tail = previous
    for index in 0..<count {
        let t = shot.from + Double(index) / fps * shot.speed
        if let image = try? generator.copyCGImage(at: CMTime(seconds: t, preferredTimescale: 600), actualTime: nil) { lastSource = image }
        let still = CIImage(cgImage: lastSource!)
        let source = still.clampedToExtent().cropped(to: CGRect(x: 0, y: 0, width: size.width, height: size.height + 40))
        let view = camera(shot.keys, at: t)
        let width = view.w * plan.scale
        let height = width * Double(plan.height) / Double(plan.width)
        let x = size.width / 2 + view.x * plan.scale - width / 2
        let y = view.y * plan.scale
        let factor = Double(plan.width) / width
        var picture = source
            .transformed(by: CGAffineTransform(translationX: -x, y: -(size.height - y - height)))
            .applyingFilter("CILanczosScaleTransform", parameters: [kCIInputScaleKey: factor])
            .composited(over: clear)
            .cropped(to: CGRect(x: 0, y: 0, width: plan.width, height: plan.height))
        if let path = plan.pointer, let spot = pointer(path, at: t) {
            let unit = Double(plan.width) / view.w
            let tip = CGPoint(x: (spot.x - view.x) * unit + Double(plan.width) / 2, y: Double(plan.height) - spot.y * unit)
            let size = unit / 8
            let drawn = arrow
                .applyingFilter("CILanczosScaleTransform", parameters: [kCIInputScaleKey: size])
                .transformed(by: CGAffineTransform(translationX: tip.x - hotSpot.x * unit, y: tip.y - arrow.extent.height * size + hotSpot.y * unit))
            picture = drawn.composited(over: picture).cropped(to: CGRect(x: 0, y: 0, width: plan.width, height: plan.height))
        }
        let mix = Double(index) / (plan.fade * fps)
        if let tail, mix < 1 {
            picture = tail.applyingFilter("CIDissolveTransition", parameters: [kCIInputTargetImageKey: picture, kCIInputTimeKey: ease(mix)])
                .cropped(to: CGRect(x: 0, y: 0, width: plan.width, height: plan.height))
        }
        while !input.isReadyForMoreMediaData { usleep(2000) }
        var buffer: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &buffer)
        context.render(picture, to: buffer!)
        adaptor.append(buffer!, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: CMTimeScale(fps)))
        frame += 1
        if index == count - 1 { previous = CIImage(cgImage: context.createCGImage(picture, from: CGRect(x: 0, y: 0, width: plan.width, height: plan.height))!) }
    }
}
input.markAsFinished()
await writer.finishWriting()
print("\(output.lastPathComponent) \(frame) frames", writer.status == .completed ? "ok" : String(describing: writer.error))
