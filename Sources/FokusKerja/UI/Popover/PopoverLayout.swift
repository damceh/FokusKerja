import CoreGraphics

/// How tall the popover may get. The drawer grows the window downward, so it needs a ceiling:
/// past it the drawer's rows scroll instead of running off a short screen.
enum PopoverLayout {
    /// The window never grows past this, on any display.
    static let maximumHeight: CGFloat = 720

    /// Height of the drawer's title row plus the hairline above it; the rows sit below.
    static let drawerHeaderHeight: CGFloat = 40 + Graphite.hairlineWidth

    /// Room left for the drawer's rows once everything above them (`topHeight`) is placed.
    static func maximumDrawerRowsHeight(topHeight: CGFloat) -> CGFloat {
        max(0, maximumHeight - topHeight - drawerHeaderHeight)
    }
}
