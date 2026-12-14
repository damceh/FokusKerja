import Observation

/// Whether the popover is on screen. Views that loop only while it is open read this, so
/// nothing keeps running while the window is hidden.
@MainActor
@Observable
final class PopoverVisibility {
    var isVisible = false
}
