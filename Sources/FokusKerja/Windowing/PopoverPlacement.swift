import AppKit

/// Geometry for the menu bar popover: where it sits under the status item and how it resizes.
enum PopoverPlacement {
    static let edgeMargin: CGFloat = 8
    static let anchorGap: CGFloat = 2

    /// Frame of a popover `size` big, centered under `anchor` (the status item, in screen
    /// coordinates) and clamped to `visibleFrame` so it is never cut off at a screen edge.
    static func frame(size: CGSize, anchor: NSRect, visibleFrame: NSRect) -> NSRect {
        let centered = anchor.midX - size.width / 2
        let x = min(max(centered, visibleFrame.minX + edgeMargin), visibleFrame.maxX - size.width - edgeMargin)
        let top = min(anchor.minY, visibleFrame.maxY) - anchorGap
        return NSRect(x: x, y: top - size.height, width: size.width, height: size.height)
    }

    /// `frame` resized to `height` with its top edge fixed, so the popover grows downward.
    static func resized(_ frame: NSRect, toHeight height: CGFloat) -> NSRect {
        NSRect(x: frame.minX, y: frame.maxY - height, width: frame.width, height: height)
    }
}
