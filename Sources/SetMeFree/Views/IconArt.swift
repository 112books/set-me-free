import AppKit

/// Vector drawing of the "chip with wings" logo. Coordinates are in a unit square (y up).
enum IconArt {
    // MARK: Glyph

    private static func p(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: x, y: y) }

    /// Right wing in unit coordinates; the left one is mirrored.
    private static func rightWing() -> NSBezierPath {
        let w = NSBezierPath()
        w.move(to: p(0.64, 0.63))
        w.curve(to: p(0.98, 0.86), controlPoint1: p(0.76, 0.76), controlPoint2: p(0.88, 0.84))
        w.curve(to: p(0.80, 0.64), controlPoint1: p(0.95, 0.74), controlPoint2: p(0.87, 0.67))
        w.curve(to: p(0.96, 0.62), controlPoint1: p(0.86, 0.66), controlPoint2: p(0.92, 0.65))
        w.curve(to: p(0.80, 0.53), controlPoint1: p(0.92, 0.56), controlPoint2: p(0.86, 0.53))
        w.curve(to: p(0.91, 0.45), controlPoint1: p(0.85, 0.52), controlPoint2: p(0.89, 0.49))
        w.curve(to: p(0.64, 0.43), controlPoint1: p(0.84, 0.40), controlPoint2: p(0.72, 0.40))
        w.close()
        return w
    }

    /// Draws the glyph filled with `color` into `rect`.
    static func drawGlyph(in rect: NSRect, color: NSColor) {
        guard let ctx = NSGraphicsContext.current else { return }
        ctx.saveGraphicsState()
        let t = NSAffineTransform()
        t.translateX(by: rect.minX, yBy: rect.minY)
        t.scaleX(by: rect.width, yBy: rect.height)
        t.concat()

        color.setFill()

        // Wings
        let right = rightWing()
        right.fill()
        let left = rightWing()
        var m = AffineTransform(scaleByX: -1, byY: 1)
        m.append(AffineTransform(translationByX: 1, byY: 0))
        left.transform(using: m)
        left.fill()

        // Chip body with the die punched out (even-odd fill)
        let body = NSBezierPath(roundedRect: NSRect(x: 0.31, y: 0.30, width: 0.38, height: 0.38),
                                xRadius: 0.07, yRadius: 0.07)
        body.append(NSBezierPath(roundedRect: NSRect(x: 0.415, y: 0.405, width: 0.17, height: 0.17),
                                 xRadius: 0.035, yRadius: 0.035))
        body.windingRule = .evenOdd
        body.fill()

        // Pins (top and bottom)
        for x in [0.3775, 0.4775, 0.5775] as [CGFloat] {
            NSBezierPath(roundedRect: NSRect(x: x, y: 0.66, width: 0.045, height: 0.11),
                         xRadius: 0.02, yRadius: 0.02).fill()
            NSBezierPath(roundedRect: NSRect(x: x, y: 0.21, width: 0.045, height: 0.11),
                         xRadius: 0.02, yRadius: 0.02).fill()
        }

        ctx.restoreGraphicsState()
    }

    // MARK: Menu bar

    /// Template (auto light/dark) when `tint` is nil; tinted otherwise (pressure warning).
    static func menuBarImage(tint: NSColor?) -> NSImage {
        let size = NSSize(width: 24, height: 18)
        let img = NSImage(size: size, flipped: false) { rect in
            // Glyph is roughly 1.0 wide x 0.56 tall (y 0.21...0.86); stretch to fill height.
            let h = rect.height / 0.70
            let glyphRect = NSRect(x: rect.midX - h / 2 * 1.25, y: -0.18 * h, width: h * 1.25, height: h)
            drawGlyph(in: glyphRect, color: tint ?? .black)
            return true
        }
        img.isTemplate = (tint == nil)
        img.accessibilityDescription = "Set Me Free"
        return img
    }

    // MARK: App icon

    static func appIcon(size: CGFloat) -> NSImage {
        NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            let inset = rect.width * 0.098
            let bg = rect.insetBy(dx: inset, dy: inset)
            let radius = bg.width * 0.225
            let shape = NSBezierPath(roundedRect: bg, xRadius: radius, yRadius: radius)

            // Drop shadow
            NSGraphicsContext.current?.saveGraphicsState()
            let shadow = NSShadow()
            shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
            shadow.shadowBlurRadius = rect.width * 0.02
            shadow.shadowOffset = NSSize(width: 0, height: -rect.width * 0.01)
            shadow.set()
            NSColor.black.setFill()
            shape.fill()
            NSGraphicsContext.current?.restoreGraphicsState()

            // Gradient background: teal -> indigo
            let gradient = NSGradient(colors: [
                NSColor(calibratedRed: 0.13, green: 0.80, blue: 0.72, alpha: 1),
                NSColor(calibratedRed: 0.24, green: 0.45, blue: 0.95, alpha: 1),
                NSColor(calibratedRed: 0.42, green: 0.25, blue: 0.85, alpha: 1),
            ])
            gradient?.draw(in: shape, angle: -60)

            // Glyph with soft shadow
            NSGraphicsContext.current?.saveGraphicsState()
            let gs = NSShadow()
            gs.shadowColor = NSColor.black.withAlphaComponent(0.25)
            gs.shadowBlurRadius = rect.width * 0.015
            gs.shadowOffset = NSSize(width: 0, height: -rect.width * 0.008)
            gs.set()
            let g = bg.insetBy(dx: bg.width * 0.08, dy: bg.width * 0.08)
            drawGlyph(in: g.offsetBy(dx: 0, dy: -g.height * 0.04), color: .white)
            NSGraphicsContext.current?.restoreGraphicsState()
            return true
        }
    }

    /// Writes a PNG of the app icon (used by scripts/make-icon.sh).
    static func writePNG(size: CGFloat, to path: String) {
        let img = appIcon(size: size)
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return }
        rep.size = NSSize(width: size, height: size)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        img.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
        NSGraphicsContext.restoreGraphicsState()
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
