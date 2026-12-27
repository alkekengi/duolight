// Draws the installer's window at 1x and 2x: swift Installer/background.swift <folder>
import AppKit

// The lamp of docs/brand/icon.svg, whole and at 40%, lights the two icons. The arrow is in its base, level with them.
let size = NSSize(width: 660, height: 480), scale: CGFloat = 0.4, icons: CGFloat = 310
let left = size.width / 2 - 500 * scale, top = icons - 845 * scale
func color(_ hex: Int) -> NSColor { NSColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1) }
let room = color(0x453CA0), night = color(0x1F1A55), stand = color(0x2B2468), shade = color(0xFF9678), coral = color(0xF0563D), glow = color(0xFFF4EC), peach = color(0xFFD3C0)
func point(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: left + x * scale, y: top + y * scale) }
func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> NSRect { NSRect(origin: point(x, y), size: NSSize(width: w * scale, height: h * scale)) }

for pixels in [1, 2] {
    let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width) * pixels, pixelsHigh: Int(size.height) * pixels, bitsPerSample: 8,
                                 samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!.retagging(with: .sRGB)!
    image.size = size
    let context = NSGraphicsContext(bitmapImageRep: image)!
    // From the top, like the positions of the icons.
    context.cgContext.translateBy(x: 0, y: size.height); context.cgContext.scaleBy(x: 1, y: -1)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context.cgContext, flipped: true)
    NSGradient(starting: room, ending: night)!.draw(in: NSRect(origin: .zero, size: size), angle: 90)

    // The light opens enough to hold both icons and their names: macOS writes the names in black.
    let from = point(215, 480), to = point(785, 480), open = (size.height - from.y) * 2.5, light = NSBezierPath()
    light.move(to: from); light.line(to: to); light.line(to: NSPoint(x: to.x + open, y: size.height)); light.line(to: NSPoint(x: from.x - open, y: size.height)); light.close()
    NSGraphicsContext.saveGraphicsState(); light.addClip()
    NSGradient(starting: peach, ending: glow)!.draw(in: NSRect(x: 0, y: from.y, width: size.width, height: size.height - from.y), angle: 90)
    NSGraphicsContext.restoreGraphicsState()

    // Stem, cord and base.
    stand.setFill()
    rect(456, 550, 88, 290).fill(); rect(236, 540, 60, 140).fill()
    NSBezierPath(ovalIn: rect(190, 602, 152, 152)).fill()
    NSBezierPath(roundedRect: rect(305, 796, 390, 98), xRadius: 49 * scale, yRadius: 49 * scale).fill()

    let cover = NSBezierPath()
    cover.move(to: point(280.5, 560))
    cover.curve(to: point(198.5, 478), controlPoint1: point(235.2, 560), controlPoint2: point(198.5, 523.3))
    cover.curve(to: point(203, 451), controlPoint1: point(198.5, 468.8), controlPoint2: point(200, 459.7))
    cover.line(to: point(289.3, 203.8))
    cover.curve(to: point(393.1, 130), controlPoint1: point(304.7, 159.6), controlPoint2: point(346.3, 130))
    cover.line(to: point(606.9, 130))
    cover.curve(to: point(710.7, 203.8), controlPoint1: point(653.7, 130), controlPoint2: point(695.3, 159.6))
    cover.line(to: point(797, 451))
    cover.curve(to: point(746.6, 555.4), controlPoint1: point(811.9, 493.8), controlPoint2: point(789.3, 540.5))
    cover.curve(to: point(719.5, 560), controlPoint1: point(737.9, 558.5), controlPoint2: point(728.7, 560))
    cover.close()
    NSGradient(starting: shade, ending: coral)!.draw(in: cover, angle: 90)

    // The way to Applications.
    let arrow = NSBezierPath(), middle = size.width / 2
    arrow.move(to: NSPoint(x: middle - 46, y: icons)); arrow.line(to: NSPoint(x: middle + 46, y: icons))
    arrow.move(to: NSPoint(x: middle + 35, y: icons - 10)); arrow.line(to: NSPoint(x: middle + 46, y: icons)); arrow.line(to: NSPoint(x: middle + 35, y: icons + 10))
    arrow.lineWidth = 5; arrow.lineCapStyle = .round; arrow.lineJoinStyle = .round; glow.setStroke(); arrow.stroke()
    try! image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1] + (pixels == 1 ? "/background.png" : "/background@2x.png")))
}
