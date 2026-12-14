import AppKit
import SwiftUI
import Testing
@testable import FokusKerja

@MainActor
struct PixelSpriteImageTests {
    private let palette: [Character: Color] = ["o": Color(hex: 0x5E2A7E), "b": Color(hex: 0xBF5AF2)]

    /// Rows are 12 characters wide, `.` transparent.
    private func sprite(_ painted: [Int: String]) -> PixelSprite {
        PixelSprite((0..<12).map { painted[$0] ?? String(repeating: ".", count: 12) })
    }

    /// RGBA of one device pixel of `image`, row 0 at the top.
    private func pixel(_ image: CGImage, x: Int, y: Int) -> (r: Int, g: Int, b: Int, a: Int) {
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let context = CGContext(
            data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8,
            bytesPerRow: image.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let i = (y * image.width + x) * 4
        return (Int(bytes[i]), Int(bytes[i + 1]), Int(bytes[i + 2]), Int(bytes[i + 3]))
    }

    @Test func theImageIsTwelveCellsSquareAtTwiceTheSize() throws {
        let image = try #require(PixelSpriteImage.cgImage(for: sprite([:]), palette: palette, cell: 3))
        #expect(image.width == 12 * 3 * PixelSpriteImage.scale)
        #expect(image.height == 12 * 3 * PixelSpriteImage.scale)
    }

    @Test func paintedCellsFillExactlyTheirPixelsAndTheRestStaysTransparent() throws {
        // A run of two `o` cells at row 3, columns 4 and 5. cell = 2, so 4 device pixels per cell.
        let image = try #require(PixelSpriteImage.cgImage(for: sprite([3: "....oo......"]), palette: palette, cell: 2))
        let unit = 2 * PixelSpriteImage.scale

        let first = pixel(image, x: 4 * unit, y: 3 * unit)
        let last = pixel(image, x: 6 * unit - 1, y: 4 * unit - 1)
        #expect(first == (0x5E, 0x2A, 0x7E, 255))
        #expect(last == (0x5E, 0x2A, 0x7E, 255))

        #expect(pixel(image, x: 4 * unit - 1, y: 3 * unit).a == 0)   // left of the run
        #expect(pixel(image, x: 6 * unit, y: 3 * unit).a == 0)       // right of the run
        #expect(pixel(image, x: 4 * unit, y: 3 * unit - 1).a == 0)   // row above
        #expect(pixel(image, x: 4 * unit, y: 4 * unit).a == 0)       // row below
    }

    @Test func row0IsTheTopOfTheImage() throws {
        let image = try #require(PixelSpriteImage.cgImage(for: sprite([0: "b..........."]), palette: palette, cell: 2))
        #expect(pixel(image, x: 0, y: 0).a == 255)
        #expect(pixel(image, x: 0, y: image.height - 1).a == 0)
    }

    @Test func theSameInputsGiveTheSameImageObject() throws {
        let one = try #require(PixelSpriteImage.cgImage(for: sprite([1: "obo........."]), palette: palette, cell: 2))
        let two = try #require(PixelSpriteImage.cgImage(for: sprite([1: "obo........."]), palette: palette, cell: 2))
        #expect(one === two)
    }

    @Test func aDifferentPaletteOrSizeGivesADifferentImage() throws {
        let base = sprite([1: "obo........."])
        let one = try #require(PixelSpriteImage.cgImage(for: base, palette: palette, cell: 2))
        let recolored = try #require(PixelSpriteImage.cgImage(for: base, palette: ["o": .red, "b": .blue], cell: 2))
        let bigger = try #require(PixelSpriteImage.cgImage(for: base, palette: palette, cell: 3))
        #expect(one !== recolored)
        #expect(one !== bigger)
    }

    @Test func aMalformedSpriteOrANonPositiveCellGivesNoImage() {
        #expect(PixelSpriteImage.cgImage(for: PixelSprite(["..."]), palette: palette, cell: 2) == nil)
        #expect(PixelSpriteImage.cgImage(for: sprite([:]), palette: palette, cell: 0) == nil)
    }

    @Test func everyBotSpriteRenders() {
        for kind in AgentKind.allCases {
            for pose in AgentBotPose.allCases {
                let image = PixelSpriteImage.cgImage(
                    for: AgentSprites.sprite(for: kind, pose: pose), palette: AgentSprites.palette(for: kind), cell: 2
                )
                #expect(image != nil, "\(kind) \(pose)")
            }
        }
    }
}

@MainActor
struct SpriteLoopLayerViewTests {
    private func images(_ count: Int) -> [CGImage] {
        (0..<count).map { index in
            let sprite = PixelSprite((0..<12).map { $0 == 0 ? String(repeating: "b", count: index + 1) + String(repeating: ".", count: 11 - index) : String(repeating: ".", count: 12) })
            return PixelSpriteImage.cgImage(for: sprite, palette: ["b": .red], cell: 2)!
        }
    }

    @Test func twoImagesLoopForeverAsAHardSwapAtTheGivenInterval() throws {
        let view = SpriteLoopLayerView(frame: .init(x: 0, y: 0, width: 48, height: 48))
        let frames = images(2)
        view.play(frames, interval: 0.25)

        let animation = try #require(view.spriteLayer.animation(forKey: SpriteLoopLayerView.animationKey) as? CAKeyframeAnimation)
        #expect(animation.calculationMode == .discrete)
        #expect(animation.duration == 0.5)
        #expect(animation.repeatCount == .infinity)
        #expect(animation.keyTimes == [0, 0.5, 1])
        #expect(animation.values?.count == 2)
        #expect(view.spriteLayer.contents as AnyObject === frames[0])
    }

    @Test func theImagesAreDrawnWithoutSmoothing() {
        let view = SpriteLoopLayerView(frame: .init(x: 0, y: 0, width: 48, height: 48))
        #expect(view.spriteLayer.magnificationFilter == .nearest)
        #expect(view.spriteLayer.minificationFilter == .nearest)
    }

    @Test func playingTheSameImagesAgainDoesNotRestartTheLoop() {
        let view = SpriteLoopLayerView(frame: .init(x: 0, y: 0, width: 48, height: 48))
        let frames = images(2)
        view.play(frames, interval: 0.25)
        view.spriteLayer.contents = nil   // stand-in for "the animation has moved on"
        view.play(frames, interval: 0.25)
        #expect(view.spriteLayer.contents == nil)
    }

    @Test func newImagesReplaceTheOldLoop() {
        let view = SpriteLoopLayerView(frame: .init(x: 0, y: 0, width: 48, height: 48))
        view.play(images(2), interval: 0.25)
        let others = images(3)
        view.play(others, interval: 0.25)
        #expect(view.spriteLayer.contents as AnyObject === others[0])
        let animation = view.spriteLayer.animation(forKey: SpriteLoopLayerView.animationKey) as? CAKeyframeAnimation
        #expect(animation?.values?.count == 3)
    }

    @Test func oneImageIsShownStillWithNoAnimation() {
        let view = SpriteLoopLayerView(frame: .init(x: 0, y: 0, width: 48, height: 48))
        view.play(images(2), interval: 0.25)
        let single = images(1)
        view.play(single, interval: 0.25)
        #expect(view.spriteLayer.contents as AnyObject === single[0])
        #expect(view.spriteLayer.animation(forKey: SpriteLoopLayerView.animationKey) == nil)
    }

    @Test func playingNothingStopsTheLoop() {
        let view = SpriteLoopLayerView(frame: .init(x: 0, y: 0, width: 48, height: 48))
        view.play(images(2), interval: 0.25)
        view.play([], interval: 0.25)
        #expect(view.spriteLayer.animation(forKey: SpriteLoopLayerView.animationKey) == nil)
    }
}
