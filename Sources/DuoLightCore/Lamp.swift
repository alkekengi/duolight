import AppKit

/// The DuoLight mark: a chubby table lamp with a pull cord.
/// Shared by the menu bar, the toolbar and Control Center (Tools/make-icon.swift).
public enum Lamp {
    /// Drawn in an 800×800 box with the origin at the bottom left, then fitted to `rect`.
    public static func path(in rect: CGRect) -> CGPath {
        // Shade: a trapezoid with very round corners.
        let corners = [CGPoint(x: 195, y: 800), CGPoint(x: 605, y: 800), CGPoint(x: 750, y: 330), CGPoint(x: 50, y: 330)]
        let radii: [CGFloat] = [120, 120, 85, 85]
        let shade = CGMutablePath()
        shade.move(to: CGPoint(x: 400, y: 800))
        for i in [1, 2, 3, 0] {
            shade.addArc(tangent1End: corners[i], tangent2End: corners[(i + 1) % 4], radius: radii[i])
        }
        shade.closeSubpath()

        // Pull cord and ball.
        let cord = CGPath(rect: CGRect(x: 169, y: 210, width: 52, height: 140), transform: nil)
        let ball = CGPath(ellipseIn: CGRect(x: 130, y: 146, width: 130, height: 130), transform: nil)

        // Stem and base.
        let stem = CGPath(rect: CGRect(x: 354, y: 50, width: 92, height: 220), transform: nil)
        let base = CGPath(roundedRect: CGRect(x: 190, y: 0, width: 420, height: 100), cornerWidth: 50, cornerHeight: 50, transform: nil)

        // Union, so that overlapping pieces never cut holes in each other.
        let path = [cord, ball, stem, base].reduce(shade as CGPath) { $0.union($1) }

        let scale = min(rect.width, rect.height) / 800
        var fit = CGAffineTransform(translationX: rect.midX - 400 * scale, y: rect.midY - 400 * scale).scaledBy(x: scale, y: scale)
        return path.copy(using: &fit)!
    }

    /// Template image: macOS tints it to match what is around it.
    public static func image(size: CGFloat = 18) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.addPath(path(in: rect.insetBy(dx: 1, dy: 1)))
            context.fillPath()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "DuoLight"
        return image
    }
}
