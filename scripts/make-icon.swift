import AppKit

let ink = NSColor(srgbRed: 0.07, green: 0.07, blue: 0.10, alpha: 1)
let yellow = NSColor(srgbRed: 1, green: 0.83, blue: 0.23, alpha: 1)
let yellowLight = NSColor(srgbRed: 1, green: 0.89, blue: 0.40, alpha: 1)
let pink = NSColor(srgbRed: 1, green: 0.48, blue: 0.71, alpha: 1)

func render(size: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let canvasSide: CGFloat = 1024
    let iconGridMargin: CGFloat = 100
    let bodySide = canvasSide - iconGridMargin * 2
    let bodyCornerRadius: CGFloat = 185
    let shadowOffset = CGSize(width: 0, height: -12)
    let shadowBlur: CGFloat = 28
    let shadowAlpha: CGFloat = 0.3
    let notchWidth: CGFloat = 420
    let notchHeight: CGFloat = 190
    let notchCornerRadius: CGFloat = 90
    let s = CGFloat(size) / canvasSide
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: s, y: s)

    let body = CGRect(x: iconGridMargin, y: iconGridMargin, width: bodySide, height: bodySide)
    let tile = NSBezierPath(roundedRect: body, xRadius: bodyCornerRadius, yRadius: bodyCornerRadius)
    ctx.saveGState()
    ctx.setShadow(offset: shadowOffset, blur: shadowBlur, color: NSColor.black.withAlphaComponent(shadowAlpha).cgColor)
    yellow.setFill()
    tile.fill()
    ctx.restoreGState()
    NSGradient(starting: yellowLight, ending: yellow)!.draw(in: tile, angle: -90)

    let notch = NSBezierPath()
    let notchRect = CGRect(x: body.midX - notchWidth / 2, y: body.maxY - notchHeight, width: notchWidth, height: notchHeight)
    let corner = notchCornerRadius
    notch.move(to: CGPoint(x: notchRect.minX, y: notchRect.maxY))
    notch.line(to: CGPoint(x: notchRect.minX, y: notchRect.minY + corner))
    notch.appendArc(withCenter: CGPoint(x: notchRect.minX + corner, y: notchRect.minY + corner), radius: corner, startAngle: 180, endAngle: 270)
    notch.line(to: CGPoint(x: notchRect.maxX - corner, y: notchRect.minY))
    notch.appendArc(withCenter: CGPoint(x: notchRect.maxX - corner, y: notchRect.minY + corner), radius: corner, startAngle: 270, endAngle: 360)
    notch.line(to: CGPoint(x: notchRect.maxX, y: notchRect.maxY))
    notch.close()
    ctx.saveGState()
    tile.addClip()
    ink.setFill()
    notch.fill()
    ctx.restoreGState()

    for (index, rect) in IconBars.rects.enumerated() {
        let bar = NSBezierPath(roundedRect: rect, xRadius: rect.width / 2, yRadius: rect.width / 2)
        (index == IconBars.accent ? pink : ink).setFill()
        bar.fill()
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? ".")
let assets = root.appendingPathComponent("Resources/Assets.xcassets")
let iconset = assets.appendingPathComponent("AppIcon.appiconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
var images: [[String: String]] = []
for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let file = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        try render(size: base * scale).write(to: iconset.appendingPathComponent(file))
        images.append(["filename": file, "idiom": "mac", "scale": "\(scale)x", "size": "\(base)x\(base)"])
    }
}
let info = ["author": "xcode", "version": 1] as [String: Any]
let encode = { (object: Any) in
    try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
}
try encode(["images": images, "info": info]).write(to: iconset.appendingPathComponent("Contents.json"))
try encode(["info": info]).write(to: assets.appendingPathComponent("Contents.json"))
try render(size: 512).write(to: root.appendingPathComponent("docs/icon.png"))
print("Wrote Resources/Assets.xcassets/AppIcon.appiconset and docs/icon.png")
