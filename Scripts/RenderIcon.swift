// Render the app icon locally. No asset downloads or Office resources are used.
import AppKit

let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: alpha)
}

func paint(size: Int) {
    let scale = NSAffineTransform()
    scale.scale(by: CGFloat(size) / 1024)
    scale.concat()
    let frame = NSRect(x: 92, y: 92, width: 840, height: 840)
    let body = NSBezierPath(roundedRect: frame, xRadius: 194, yRadius: 194)
    NSGradient(starting: color(13, 55, 65), ending: color(18, 143, 105))!.draw(in: body, angle: 65)
    if size >= 64 {
        body.lineWidth = 5
        color(255, 255, 255, 0.17).setStroke()
        body.stroke()
        NSGraphicsContext.saveGraphicsState()
        body.addClip()
        let grid = NSBezierPath()
        for i in 0...8 {
            let v = CGFloat(i * 104 + 96)
            grid.move(to: NSPoint(x: v, y: 90))
            grid.line(to: NSPoint(x: v, y: 934))
            grid.move(to: NSPoint(x: 90, y: v))
            grid.line(to: NSPoint(x: 934, y: v))
        }
        grid.lineWidth = 3
        color(255, 255, 255, 0.08).setStroke()
        grid.stroke()
        NSGraphicsContext.restoreGraphicsState()
    }
    let option = NSBezierPath()
    option.move(to: NSPoint(x: 252, y: 680))
    option.line(to: NSPoint(x: 406, y: 680))
    option.line(to: NSPoint(x: 602, y: 344))
    option.line(to: NSPoint(x: 772, y: 344))
    option.lineWidth = size <= 32 ? 97 : 86
    option.lineCapStyle = .round
    option.lineJoinStyle = .round
    color(249, 255, 253).setStroke()
    option.stroke()
    let badge = NSBezierPath(roundedRect: NSRect(x: 572, y: 622, width: 242, height: 116),
                             xRadius: 35, yRadius: 35)
    color(255, 216, 130).setFill()
    badge.fill()
}

for edge in [16, 32, 128, 256, 512] {
    for retina in [false, true] {
        let pixels = edge * (retina ? 2 : 1)
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                                      bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)!
        paint(size: pixels)
        NSGraphicsContext.restoreGraphicsState()
        let filename = "icon_\(edge)x\(edge)" + (retina ? "@2x" : "") + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: directory.appendingPathComponent(filename))
    }
}
