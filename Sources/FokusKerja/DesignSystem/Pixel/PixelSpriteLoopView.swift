import SwiftUI

/// SwiftUI front for `SpriteLoopLayerView`: loops `frames` crisply at a whole-point `cell` size.
struct PixelSpriteLoopView: NSViewRepresentable {
    let frames: [PixelSprite]
    let palette: [Character: Color]
    let cell: Int
    let interval: TimeInterval

    func makeNSView(context: Context) -> SpriteLoopLayerView {
        SpriteLoopLayerView()
    }

    func updateNSView(_ view: SpriteLoopLayerView, context: Context) {
        let images = frames.compactMap { PixelSpriteImage.cgImage(for: $0, palette: palette, cell: cell) }
        view.play(images, interval: interval)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: SpriteLoopLayerView, context: Context) -> CGSize? {
        let side = CGFloat(PixelSprite.side * cell)
        return CGSize(width: side, height: side)
    }
}
