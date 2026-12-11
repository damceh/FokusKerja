import AppKit

/// Draws the Hero Focus Ring (faint track, progress arc from 12 o'clock, core dot) as an 18×18pt
/// template image. The drawing handler runs at the display's backing scale, so it stays sharp on
/// Retina, and as a template the system tints it for the menu bar's light or dark appearance.
enum FocusRingGlyph {
    static let size = NSSize(width: 18, height: 18)

    private static let ringRadius: CGFloat = 6.4
    private static let lineWidth: CGFloat = 2.2
    private static let coreDiameter: CGFloat = 2.2
    private static let trackAlpha: CGFloat = 0.32

    static func image(for state: MenuBarGlyphState) -> NSImage {
        let arcFraction = state.arcFraction
        let image = NSImage(size: size, flipped: false) { rect in
            let center = NSPoint(x: rect.midX, y: rect.midY)

            NSColor.black.withAlphaComponent(trackAlpha).setStroke()
            let track = NSBezierPath()
            track.appendArc(withCenter: center, radius: ringRadius, startAngle: 0, endAngle: 360)
            track.lineWidth = lineWidth
            track.stroke()

            if arcFraction > 0 {
                NSColor.black.setStroke()
                let arc = NSBezierPath()
                arc.appendArc(
                    withCenter: center,
                    radius: ringRadius,
                    startAngle: 90,
                    endAngle: 90 - 360 * arcFraction,
                    clockwise: true
                )
                arc.lineWidth = lineWidth
                arc.lineCapStyle = .round
                arc.stroke()
            }

            NSColor.black.setFill()
            NSBezierPath(ovalIn: NSRect(
                x: center.x - coreDiameter / 2,
                y: center.y - coreDiameter / 2,
                width: coreDiameter,
                height: coreDiameter
            )).fill()
            return true
        }
        image.isTemplate = true
        return image
    }
}
