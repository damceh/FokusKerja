import AppKit

/// Plays a short list of images in a loop with Core Animation. The frame swap is a discrete
/// `contents` animation that the render server runs, so the app does no work per frame: a
/// SwiftUI `TimelineView` doing the same re-laid out the whole pill four times a second and cost
/// about 5 points of CPU.
///
/// The images live on a sublayer of our own. On a layer-backed view AppKit owns the view's own
/// layer and its `contents`, so animating those is not reliable.
final class SpriteLoopLayerView: NSView {
    static let animationKey = "sprite-loop"

    /// Carries the images and the animation.
    let spriteLayer = CALayer()

    private var playing: [CGImage] = []

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        spriteLayer.magnificationFilter = .nearest
        spriteLayer.minificationFilter = .nearest
        spriteLayer.contentsGravity = .resize
        spriteLayer.contentsScale = CGFloat(PixelSpriteImage.scale)
        spriteLayer.frame = bounds
        layer?.addSublayer(spriteLayer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not supported") }

    override func layout() {
        super.layout()
        // Without an explicit transaction the frame change would itself animate.
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        spriteLayer.frame = bounds
        CATransaction.commit()
    }

    /// Shows `images` one after another, `interval` seconds each. Does nothing when the images are
    /// the ones already playing, so a SwiftUI update never restarts the loop.
    func play(_ images: [CGImage], interval: TimeInterval) {
        guard images.count != playing.count || !zip(images, playing).allSatisfy({ $0 === $1 }) else { return }
        playing = images
        spriteLayer.removeAnimation(forKey: Self.animationKey)
        spriteLayer.contents = images.first
        guard images.count > 1 else { return }

        let animation = CAKeyframeAnimation(keyPath: "contents")
        animation.values = images
        // A discrete animation needs one more key time than values: each value holds until the next.
        animation.keyTimes = (0...images.count).map { NSNumber(value: Double($0) / Double(images.count)) }
        animation.calculationMode = .discrete
        animation.duration = interval * Double(images.count)
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        spriteLayer.add(animation, forKey: Self.animationKey)
    }
}
