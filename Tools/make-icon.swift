import AppKit

// Draws the app icon and the Control Center symbol. Run through ./make-icon.sh
// A lamp switched on: dark room above, light below. Its colours are all here.

func color(_ hex: Int) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}

let room = [color(0x453CA0), color(0x1F1A55)]
let shadeColors = [color(0xFF9678), color(0xF0563D)]
let glow = [color(0xFFF4EC), color(0xFFD3C0)]
let stand = color(0x2B2468)

func polygon(_ corners: [CGPoint], radii: [CGFloat]) -> CGPath {
    let path = CGMutablePath(), n = corners.count
    path.move(to: CGPoint(x: (corners[0].x + corners[n - 1].x) / 2, y: (corners[0].y + corners[n - 1].y) / 2))
    for i in 0..<n { path.addArc(tangent1End: corners[i], tangent2End: corners[(i + 1) % n], radius: radii[i]) }
    path.closeSubpath()
    return path
}

func icon(_ pixels: Int) -> Data {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let context = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // Vertical gradient between two heights, only inside `path`.
    func fill(_ path: CGPath, _ colors: [CGColor], from top: CGFloat, to bottom: CGFloat) {
        context.saveGState()
        context.addPath(path)
        context.clip()
        context.drawLinearGradient(CGGradient(colorsSpace: space, colors: colors as CFArray, locations: [0, 1])!,
                                   start: CGPoint(x: 0, y: top), end: CGPoint(x: 0, y: bottom),
                                   options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        context.restoreGState()
    }

    // Apple's grid: an 824 pt tile centred in 1024. Inside it, a 1000×1000 box.
    context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    context.translateBy(x: 100, y: 100)
    context.scaleBy(x: 0.824, y: 0.824)
    let tile = CGPath(roundedRect: CGRect(x: 0, y: 0, width: 1000, height: 1000), cornerWidth: 226, cornerHeight: 226, transform: nil)
    context.addPath(tile)
    context.clip()

    fill(tile, room, from: 1000, to: 0)
    fill(polygon([CGPoint(x: 215, y: 520), CGPoint(x: 785, y: 520), CGPoint(x: 1130, y: -60), CGPoint(x: -130, y: -60)], radii: [1, 1, 1, 1]),
         glow, from: 440, to: 0)

    context.setFillColor(stand)
    context.fill([CGRect(x: 456, y: 160, width: 88, height: 222), CGRect(x: 236, y: 320, width: 60, height: 140)])
    context.fillEllipse(in: CGRect(x: 190, y: 246, width: 152, height: 152))
    context.addPath(CGPath(roundedRect: CGRect(x: 305, y: 106, width: 390, height: 98), cornerWidth: 49, cornerHeight: 49, transform: nil))
    context.fillPath()

    fill(polygon([CGPoint(x: 315, y: 870), CGPoint(x: 685, y: 870), CGPoint(x: 835, y: 440), CGPoint(x: 165, y: 440)], radii: [110, 110, 82, 82]),
         shadeColors, from: 870, to: 440)
    return NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
// No 16 and 32 pixel pictures: macOS 26 does not see that they are already rounded, and puts them in a grey frame.
// It makes small icons from the larger ones.
for size in [32, 128, 256, 512] {
    if size > 32 { try icon(size).write(to: folder.appendingPathComponent("icon_\(size)x\(size).png")) }
    try icon(size * 2).write(to: folder.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}

// MARK: Control Center only takes symbols: the same lamp, as an SF Symbols template.

func svg(_ path: CGPath) -> String {
    var d = ""
    path.applyWithBlock { element in
        let p = element.pointee.points
        func at(_ i: Int) -> String { String(format: "%.3f %.3f", p[i].x, p[i].y) }
        switch element.pointee.type {
        case .moveToPoint: d += "M\(at(0))"
        case .addLineToPoint: d += "L\(at(0))"
        case .addQuadCurveToPoint: d += "Q\(at(0)) \(at(1))"
        case .addCurveToPoint: d += "C\(at(0)) \(at(1)) \(at(2))"
        case .closeSubpath: d += "Z"
        @unknown default: break
        }
    }
    return d
}

// y grows downwards from the baseline; the lamp is centred on the capital letters (70.46 tall).
let side: CGFloat = 92
var flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: 0)
let lamp = Lamp.path(in: CGRect(x: 4, y: 35.23 - side / 2, width: side, height: side)).copy(using: &flip)!
let left: CGFloat = 1400
let guides = [("S", 696.0), ("M", 1126.0), ("L", 1556.0)].map { size, y in
    """
      <line id="Baseline-\(size)" x1="263" x2="3036" y1="\(y)" y2="\(y)" style="fill:none;stroke:#27AAE1"/>
      <line id="Capline-\(size)" x1="263" x2="3036" y1="\(y - 70.459)" y2="\(y - 70.459)" style="fill:none;stroke:#27AAE1"/>
    """
}.joined(separator: "\n")
let symbol = """
<?xml version="1.0" encoding="UTF-8"?>
<svg version="1.1" xmlns="http://www.w3.org/2000/svg" width="3300" height="2200">
 <g id="Notes"><text id="template-version" x="3036" y="1933" style="stroke:none;fill:black;font-family:sans-serif;font-size:13;text-anchor:end">Template v.3.0</text></g>
 <g id="Guides">
\(guides)
  <line id="left-margin-Regular-M" x1="\(left)" x2="\(left)" y1="1030.79" y2="1150.12" style="fill:none;stroke:#00AEEF"/>
  <line id="right-margin-Regular-M" x1="\(left + side + 8)" x2="\(left + side + 8)" y1="1030.79" y2="1150.12" style="fill:none;stroke:#00AEEF"/>
 </g>
 <g id="Symbols"><g id="Regular-M" transform="matrix(1 0 0 1 \(left) 1126)"><path d="\(svg(lamp))"/></g></g>
</svg>
"""
try symbol.write(to: URL(fileURLWithPath: CommandLine.arguments[2]), atomically: true, encoding: .utf8)
