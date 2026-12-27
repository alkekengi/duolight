// Draws the installer's window at 1x and 2x: swift Installer/background.swift <folder>
import AppKit

// The first screen of the website, with its title, font and grain. The lamp of docs/brand/icon.svg, at 36%, lights the two icons,
// and the arrow is in its base, level with them. Run it from the folder of the project.
let size = NSSize(width: 720, height: 540), scale: CGFloat = 0.36, icons: CGFloat = 384
let left = size.width / 2 - 500 * scale, top = icons - 845 * scale
func color(_ hex: Int) -> NSColor { NSColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1) }
let room = color(0x453CA0), stand = color(0x2B2468), shade = color(0xFF9678), coral = color(0xF0563D), glow = color(0xFFF4EC), peach = color(0xFFD3C0)
let grain = NSImage(contentsOfFile: "site/grain.webp")!, speck = NSImage(contentsOfFile: "site/speck.webp")!
let title = (CTFontManagerCreateFontDescriptorsFromURL(URL(fileURLWithPath: "site/font/apfel-grotezk.woff2") as CFURL) as! [NSFontDescriptor])[0]
/// Repeats a texture of the website every 220 points, as the page does.
func cover(with texture: NSImage, _ mode: NSCompositingOperation, _ opacity: CGFloat) {
    for x in stride(from: CGFloat(0), to: size.width, by: 220) { for y in stride(from: CGFloat(0), to: size.height, by: 220) {
        texture.draw(in: NSRect(x: x, y: y, width: 220, height: 220), from: .zero, operation: mode, fraction: opacity)
    } }
}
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
    let all = NSRect(origin: .zero, size: size)
    room.setFill(); all.fill()
    // Darker away from the lamp.
    NSGradient(starting: color(0x150F4A).withAlphaComponent(0), ending: color(0x150F4A).withAlphaComponent(0.6))!
        .draw(fromCenter: NSPoint(x: size.width / 2, y: 300), radius: 130, toCenter: NSPoint(x: size.width / 2, y: 300), radius: 520, options: .drawsAfterEndingLocation)
    cover(with: grain, .softLight, 0.4)
    let words = NSMutableParagraphStyle(); words.maximumLineHeight = 41; words.minimumLineHeight = 41
    "Dark mode for one app,\nlight mode for the rest.".draw(at: NSPoint(x: 34, y: 24), withAttributes: [
        .font: NSFont(descriptor: title, size: 41)!, .kern: -1.5, .foregroundColor: glow, .paragraphStyle: words])

    // The light opens enough to hold both icons and their names: macOS writes the names in black.
    let from = point(215, 480), to = point(785, 480), open = (size.height - from.y) * 2.1, light = NSBezierPath()
    light.move(to: from); light.line(to: to); light.line(to: NSPoint(x: to.x + open, y: size.height)); light.line(to: NSPoint(x: from.x - open, y: size.height)); light.close()
    NSGraphicsContext.saveGraphicsState(); light.addClip()
    NSGradient(starting: peach, ending: glow)!.draw(in: NSRect(x: 0, y: from.y, width: size.width, height: size.height - from.y), angle: 90)
    cover(with: speck, .multiply, 1)
    NSGraphicsContext.restoreGraphicsState()

    // Stem, cord and base.
    stand.setFill()
    rect(456, 550, 88, 290).fill(); rect(236, 540, 60, 140).fill()
    NSBezierPath(ovalIn: rect(190, 602, 152, 152)).fill()
    NSBezierPath(roundedRect: rect(305, 796, 390, 98), xRadius: 49 * scale, yRadius: 49 * scale).fill()

    let hood = NSBezierPath()
    hood.move(to: point(280.5, 560))
    hood.curve(to: point(198.5, 478), controlPoint1: point(235.2, 560), controlPoint2: point(198.5, 523.3))
    hood.curve(to: point(203, 451), controlPoint1: point(198.5, 468.8), controlPoint2: point(200, 459.7))
    hood.line(to: point(289.3, 203.8))
    hood.curve(to: point(393.1, 130), controlPoint1: point(304.7, 159.6), controlPoint2: point(346.3, 130))
    hood.line(to: point(606.9, 130))
    hood.curve(to: point(710.7, 203.8), controlPoint1: point(653.7, 130), controlPoint2: point(695.3, 159.6))
    hood.line(to: point(797, 451))
    hood.curve(to: point(746.6, 555.4), controlPoint1: point(811.9, 493.8), controlPoint2: point(789.3, 540.5))
    hood.curve(to: point(719.5, 560), controlPoint1: point(737.9, 558.5), controlPoint2: point(728.7, 560))
    hood.close()
    NSGradient(starting: shade, ending: coral)!.draw(in: hood, angle: 90)

    // The way to Applications.
    let arrow = NSBezierPath(), middle = size.width / 2
    arrow.move(to: NSPoint(x: middle - 46, y: icons)); arrow.line(to: NSPoint(x: middle + 46, y: icons))
    arrow.move(to: NSPoint(x: middle + 35, y: icons - 10)); arrow.line(to: NSPoint(x: middle + 46, y: icons)); arrow.line(to: NSPoint(x: middle + 35, y: icons + 10))
    arrow.lineWidth = 5; arrow.lineCapStyle = .round; arrow.lineJoinStyle = .round; glow.setStroke(); arrow.stroke()
    try! image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1] + (pixels == 1 ? "/background.png" : "/background@2x.png")))
}
