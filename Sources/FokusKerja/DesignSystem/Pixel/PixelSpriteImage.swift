import AppKit
import SwiftUI

/// Renders a `PixelSprite` to a bitmap, one unsmoothed square per cell, at 2x so Retina shows
/// exactly one device pixel per drawn pixel. The same sprite, palette and size always give the
/// same image object, so callers can compare images by identity.
@MainActor
enum PixelSpriteImage {
    static let scale = 2

    private static let cache = NSCache<NSString, CGImage>()

    static func cgImage(for sprite: PixelSprite, palette: [Character: Color], cell: Int) -> CGImage? {
        guard sprite.isWellFormed, cell > 0 else { return nil }
        let colors = palette.mapValues { NSColor($0).usingColorSpace(.sRGB) ?? .clear }
        let key = ([sprite.rows.joined(separator: "/"), String(cell)]
            + colors.sorted { $0.key < $1.key }.map { "\($0.key)\($0.value)" }).joined(separator: "|") as NSString
        if let cached = cache.object(forKey: key) { return cached }

        let unit = cell * scale
        let side = PixelSprite.side * unit
        guard let context = CGContext(
            data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.setShouldAntialias(false)

        for run in sprite.runs {
            guard let color = colors[run.key] else { continue }
            context.setFillColor(color.cgColor)
            // Core Graphics counts rows from the bottom; row 0 of the sprite is its top.
            context.fill(CGRect(
                x: run.column * unit,
                y: (PixelSprite.side - 1 - run.row) * unit,
                width: run.length * unit,
                height: unit
            ))
        }
        guard let image = context.makeImage() else { return nil }
        cache.setObject(image, forKey: key)
        return image
    }
}
