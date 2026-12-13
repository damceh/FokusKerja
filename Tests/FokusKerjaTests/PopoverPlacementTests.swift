import AppKit
import Testing
@testable import FokusKerja

@Suite("Popover placement")
struct PopoverPlacementTests {
    private let size = CGSize(width: 380, height: 500)
    private let screen = NSRect(x: 0, y: 0, width: 1440, height: 875)

    private func anchor(midX: CGFloat) -> NSRect {
        NSRect(x: midX - 16, y: 875, width: 32, height: 24)
    }

    @Test func isCenteredUnderTheStatusItemAndBelowItsBottomEdge() {
        let frame = PopoverPlacement.frame(size: size, anchor: anchor(midX: 800), visibleFrame: screen)

        #expect(frame.midX == 800)
        #expect(frame.maxY == 875 - PopoverPlacement.anchorGap)
        #expect(frame.size == size)
    }

    @Test(arguments: [1440.0, 1430.0, 1300.0])
    func isClampedToTheRightEdge(midX: CGFloat) {
        let frame = PopoverPlacement.frame(size: size, anchor: anchor(midX: midX), visibleFrame: screen)

        #expect(frame.maxX <= screen.maxX - PopoverPlacement.edgeMargin)
        #expect(frame.minX >= screen.minX + PopoverPlacement.edgeMargin)
    }

    @Test(arguments: [0.0, 20.0, 100.0])
    func isClampedToTheLeftEdge(midX: CGFloat) {
        let frame = PopoverPlacement.frame(size: size, anchor: anchor(midX: midX), visibleFrame: screen)

        #expect(frame.minX == screen.minX + PopoverPlacement.edgeMargin)
    }

    @Test func staysInsideAScreenThatDoesNotStartAtTheOrigin() {
        let secondScreen = NSRect(x: 1440, y: 100, width: 1920, height: 1000)
        let frame = PopoverPlacement.frame(
            size: size,
            anchor: NSRect(x: 3340, y: 1100, width: 32, height: 24),
            visibleFrame: secondScreen
        )

        #expect(frame.maxX == secondScreen.maxX - PopoverPlacement.edgeMargin)
        #expect(frame.maxY <= secondScreen.maxY)
    }

    @Test func neverRisesAboveTheVisibleArea() {
        // An anchor reported above the visible frame (menu bar taller than expected).
        let frame = PopoverPlacement.frame(
            size: size,
            anchor: NSRect(x: 700, y: 900, width: 32, height: 24),
            visibleFrame: screen
        )

        #expect(frame.maxY <= screen.maxY)
    }

    @Test(arguments: [500.0, 667.0, 420.0])
    func resizingKeepsTheTopEdgeAndTheWidth(height: CGFloat) {
        let start = PopoverPlacement.frame(size: size, anchor: anchor(midX: 800), visibleFrame: screen)

        let resized = PopoverPlacement.resized(start, toHeight: height)

        #expect(resized.maxY == start.maxY)
        #expect(resized.minX == start.minX)
        #expect(resized.width == start.width)
        #expect(resized.height == height)
    }
}
