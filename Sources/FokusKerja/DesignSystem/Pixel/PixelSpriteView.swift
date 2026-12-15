import SwiftUI

/// Draws a `PixelSprite` crisply: one unsmoothed rectangle per run of same-colored cells.
///
/// `cell` is a whole number of points. A fractional cell would straddle device pixels and blur
/// the edges, so the type does not allow one.
struct PixelSpriteView: View {
    let sprite: PixelSprite
    let palette: [Character: Color]
    let cell: Int

    var body: some View {
        let side = CGFloat(PixelSprite.side * cell)
        Canvas { context, _ in
            let size = CGFloat(cell)
            for run in sprite.runs {
                guard let color = palette[run.key] else { continue }
                let rect = CGRect(
                    x: CGFloat(run.column) * size,
                    y: CGFloat(run.row) * size,
                    width: CGFloat(run.length) * size,
                    height: size
                )
                context.fill(Path(rect), with: .color(color), style: FillStyle(antialiased: false))
            }
        }
        .frame(width: side, height: side)
        // The owner describes what the sprite means; the pixels carry no information on their own.
        .accessibilityHidden(true)
    }
}
