// Usage: swift scripts/make-icon.swift App/Assets.xcassets/AppIcon.appiconset
import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments[1])
var images: [[String: String]] = []
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
                                      samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let s = CGFloat(pixels) / 1024
        let tile = NSBezierPath(roundedRect: NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s),
                                xRadius: 185 * s, yRadius: 185 * s)
        NSGradient(starting: NSColor(red: 0.20, green: 0.24, blue: 0.33, alpha: 1),
                   ending: NSColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 1))!.draw(in: tile, angle: -90)
        let text = NSAttributedString(string: "M↓", attributes: [
            .font: NSFont.systemFont(ofSize: 400 * s, weight: .bold), .foregroundColor: NSColor.white])
        let size = text.size()
        text.draw(at: NSPoint(x: (CGFloat(pixels) - size.width) / 2, y: (CGFloat(pixels) - size.height) / 2))
        NSGraphicsContext.current?.flushGraphics()
        let name = "icon_\(points)@\(scale)x.png"
        try! bitmap.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(name))
        images.append(["idiom": "mac", "size": "\(points)x\(points)", "scale": "\(scale)x", "filename": name])
    }
}
let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
try! JSONSerialization.data(withJSONObject: contents, options: .prettyPrinted)
    .write(to: output.appendingPathComponent("Contents.json"))
