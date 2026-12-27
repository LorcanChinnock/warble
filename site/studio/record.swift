import AVFoundation
import Cocoa
import ScreenCaptureKit

struct Step { let verb: String; let words: [String]; let numbers: [Double] }

func readScript(_ path: String) throws -> [Step] {
    try String(contentsOfFile: path, encoding: .utf8).split(separator: "\n").compactMap { line in
        let words = line.split(separator: " ").map(String.init)
        guard let verb = words.first else { return nil }
        return Step(verb: verb, words: Array(words.dropFirst()), numbers: words.dropFirst().compactMap(Double.init))
    }
}

let source = CGEventSource(stateID: .hidSystemState)

func pause(_ ms: Double) { usleep(useconds_t(ms * 1000)) }
func pointer() -> CGPoint { CGEvent(source: nil)!.location }

func mouse(_ type: CGEventType, _ point: CGPoint) {
    CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: point, mouseButton: .left)!.post(tap: .cghidEventTap)
}

func glide(to end: CGPoint, ms: Double, type: CGEventType = .mouseMoved) {
    let start = pointer()
    let steps = max(2, Int(ms / 8))
    let bend = type == .mouseMoved ? min(30, hypot(end.x - start.x, end.y - start.y) * 0.06) : 0
    let began = Date()
    for step in 1...steps {
        let linear = Double(step) / Double(steps)
        let eased = linear < 0.5 ? 4 * pow(linear, 3) : 1 - pow(-2 * linear + 2, 3) / 2
        mouse(type, CGPoint(x: start.x + (end.x - start.x) * eased + sin(eased * .pi) * bend, y: start.y + (end.y - start.y) * eased))
        let due = began.addingTimeInterval(ms * linear / 1000).timeIntervalSinceNow
        if due > 0 { usleep(useconds_t(due * 1_000_000)) }
    }
}

final class Recorder: NSObject, SCStreamOutput, @unchecked Sendable {
    let writer: AVAssetWriter
    let input: AVAssetWriterInput
    let queue = DispatchQueue(label: "recorder")
    private(set) var firstFrame: CMTime?
    private(set) var frames = 0
    private(set) var path: [[Double]] = []
    var origin = CGPoint.zero
    var scale = 1.0

    init(output: URL, width: Int, height: Int) throws {
        try? FileManager.default.removeItem(at: output)
        writer = try AVAssetWriter(outputURL: output, fileType: .mov)
        input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.proRes4444,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
        ])
        input.expectsMediaDataInRealTime = true
        writer.add(input)
        writer.startWriting()
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer buffer: CMSampleBuffer, of type: SCStreamOutputType) {
        let info = CMSampleBufferGetSampleAttachmentsArray(buffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]]
        guard let raw = info?.first?[.status] as? Int, raw == SCFrameStatus.complete.rawValue, input.isReadyForMoreMediaData else { return }
        if firstFrame == nil {
            firstFrame = buffer.presentationTimeStamp
            writer.startSession(atSourceTime: buffer.presentationTimeStamp)
        }
        if input.append(buffer) { frames += 1 }
    }

    func follow(_ at: CGPoint) {
        let time = CACurrentMediaTime()
        queue.async { self.path.append([time, (at.x - self.origin.x) / self.scale, at.y / self.scale]) }
    }
}

func begin(_ stream: SCStream) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, Error>) in
        stream.startCapture { error in if let error { done.resume(throwing: error) } else { done.resume() } }
    }
}

func end(_ stream: SCStream) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, Error>) in
        stream.stopCapture { error in if let error { done.resume(throwing: error) } else { done.resume() } }
    }
}

let arguments = CommandLine.arguments
guard arguments.count >= 3 else {
    print("usage: record <script> <out.mov> [--pointer] [--width 600] [--height 280] [--app com.lorcanwashere.Warble.dev]")
    exit(2)
}
func option(_ name: String, _ fallback: Double) -> Double {
    arguments.firstIndex(of: "--\(name)").flatMap { Double(arguments[$0 + 1]) } ?? fallback
}

let steps = try readScript(arguments[1])
let size = option("scale", 1)
let region = CGSize(width: option("width", 600) * size, height: option("height", 280) * size)
let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
guard let warble = content.applications.first(where: { $0.bundleIdentifier == "com.lorcanwashere.Warble.dev" }) else {
    print("WarbleDev isn't running")
    exit(1)
}
let display = content.displays.first { $0.displayID == CGMainDisplayID() }!
let middle = display.frame.midX
let scale = 2.0
let configuration = SCStreamConfiguration()
configuration.sourceRect = CGRect(x: middle - region.width / 2, y: 0, width: region.width, height: region.height)
configuration.width = Int(region.width * scale)
configuration.height = Int(region.height * scale)
configuration.minimumFrameInterval = CMTime(value: 1, timescale: 60)
configuration.pixelFormat = kCVPixelFormatType_32BGRA
configuration.backgroundColor = .clear
configuration.colorSpaceName = CGColorSpace.sRGB
configuration.showsCursor = arguments.contains("--pointer")
configuration.queueDepth = 8

let recorder = try Recorder(output: URL(fileURLWithPath: arguments[2]), width: configuration.width, height: configuration.height)
let stream = SCStream(filter: SCContentFilter(display: display, including: [warble], exceptingWindows: []), configuration: configuration, delegate: nil)
try stream.addStreamOutput(recorder, type: .screen, sampleHandlerQueue: recorder.queue)
let home = pointer()
recorder.origin = CGPoint(x: middle, y: 0)
recorder.scale = size
let watcher = DispatchSource.makeTimerSource(queue: DispatchQueue(label: "pointer", qos: .userInteractive))
watcher.schedule(deadline: .now(), repeating: .milliseconds(4))
watcher.setEventHandler { recorder.follow(pointer()) }
watcher.resume()
try await begin(stream)
pause(400)

var marks: [(String, CFTimeInterval)] = []
for step in steps {
    switch step.verb {
    case "wait": pause(step.numbers[0])
    case "move": glide(to: CGPoint(x: middle + step.numbers[0] * size, y: step.numbers[1] * size), ms: step.numbers[2])
    case "click":
        mouse(.leftMouseDown, pointer())
        pause(90)
        mouse(.leftMouseUp, pointer())
    case "drag":
        mouse(.leftMouseDown, pointer())
        pause(120)
        glide(to: CGPoint(x: middle + step.numbers[0] * size, y: step.numbers[1] * size), ms: step.numbers[2], type: .leftMouseDragged)
        pause(160)
        mouse(.leftMouseUp, pointer())
    case "quit": Process.launchedProcess(launchPath: "/usr/bin/pkill", arguments: ["-x", step.words[0]]).waitUntilExit()
    case "start": Process.launchedProcess(launchPath: "/usr/bin/open", arguments: ["docs/demo/build/WarbleDemo.app", "--args"] + step.words.map { $0.replacingOccurrences(of: "$PWD", with: FileManager.default.currentDirectoryPath) }).waitUntilExit()
    case "mark": marks.append((step.words[0], CACurrentMediaTime()))
    default: print("unknown \(step.verb)")
    }
}
watcher.cancel()
try await end(stream)
recorder.queue.sync {}
recorder.input.markAsFinished()
await recorder.writer.finishWriting()
mouse(.mouseMoved, home)
let zero = recorder.firstFrame?.seconds ?? 0
let times = Dictionary(uniqueKeysWithValues: marks.map { ($0.0, (($0.1 - zero) * 1000).rounded() / 1000) })
let json = try JSONSerialization.data(withJSONObject: times, options: [.prettyPrinted, .sortedKeys])
try json.write(to: URL(fileURLWithPath: arguments[2]).deletingPathExtension().appendingPathExtension("json"))
let trail = recorder.path.filter { $0[0] >= zero }.map { [(($0[0] - zero) * 1000).rounded() / 1000, ($0[1] * 100).rounded() / 100, ($0[2] * 100).rounded() / 100] }
try JSONSerialization.data(withJSONObject: trail).write(to: URL(fileURLWithPath: arguments[2]).deletingPathExtension().appendingPathExtension("pointer.json"))
print(recorder.frames, "frames", recorder.writer.status == .completed ? "ok" : String(describing: recorder.writer.error))
for mark in marks { print(mark.0, times[mark.0]!) }
