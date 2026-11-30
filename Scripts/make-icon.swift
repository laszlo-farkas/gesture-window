import AppKit
import Foundation

let output = URL(fileURLWithPath: CommandLine.arguments[1])
let renditions = [
    ("icp4", 16), ("icp5", 32), ("icp6", 64), ("ic07", 128), ("ic08", 256), ("ic09", 512), ("ic10", 1024),
    ("ic11", 32), ("ic12", 64), ("ic13", 256), ("ic14", 512)
]
var entries = Data()
func sizeField(_ size: Int) -> Data {
    var bytes = UInt32(size).bigEndian
    return withUnsafeBytes(of: &bytes) { Data($0) }
}
for (type, pixels) in renditions {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                                  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let transform = AffineTransform(scale: CGFloat(pixels) / 1024)
    (transform as NSAffineTransform).concat()
    let plate = NSBezierPath(roundedRect: CGRect(x: 96, y: 96, width: 832, height: 832),
                            xRadius: 192, yRadius: 192)
    let pine = NSColor(srgbRed: 0.045, green: 0.18, blue: 0.21, alpha: 1)
    let ink = NSColor(srgbRed: 0.052, green: 0.10, blue: 0.15, alpha: 1)
    NSGradient(starting: pine, ending: ink)?.draw(in: plate, angle: -85)
    NSColor.white.withAlphaComponent(0.18).setStroke()
    plate.lineWidth = 9
    plate.stroke()

    let mint = NSColor(srgbRed: 0.47, green: 0.92, blue: 0.78, alpha: 1)
    let window = NSBezierPath(roundedRect: CGRect(x: 224, y: 300, width: 576, height: 423),
                             xRadius: 65, yRadius: 65)
    mint.withAlphaComponent(0.10).setFill()
    window.fill()
    mint.setStroke()
    window.lineWidth = 34
    window.stroke()
    let divider = NSBezierPath()
    divider.move(to: CGPoint(x: 515, y: 329))
    divider.line(to: CGPoint(x: 515, y: 694))
    mint.withAlphaComponent(0.42).setStroke()
    divider.lineWidth = 24
    divider.lineCapStyle = .round
    divider.stroke()
    let tile = NSBezierPath(roundedRect: CGRect(x: 559, y: 346, width: 193, height: 331),
                           xRadius: 24, yRadius: 24)
    mint.withAlphaComponent(0.34).setFill()
    tile.fill()
    for x in [324.0, 389, 454] {
        mint.setFill()
        NSBezierPath(ovalIn: CGRect(x: x - 15, y: 492, width: 30, height: 30)).fill()
    }
    NSGraphicsContext.restoreGraphicsState()
    let png = bitmap.representation(using: .png, properties: [:])!
    entries.append(contentsOf: type.utf8)
    entries.append(sizeField(png.count + 8))
    entries.append(png)
}
var icon = Data("icns".utf8)
icon.append(sizeField(entries.count + 8))
icon.append(entries)
try icon.write(to: output)
