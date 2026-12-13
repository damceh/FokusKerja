import SwiftUI

/// Reads the floating pill's state so the popover's PiP button reflects it, then hands the rest
/// to `PopoverRootView`.
struct PopoverHostView: View {
    let pill: FloatingPanelController
    let onTogglePill: () -> Void
    let onWindowHeightChange: (CGFloat) -> Void

    var body: some View {
        PopoverRootView(
            isPillVisible: pill.isPillVisible,
            onTogglePill: onTogglePill,
            onWindowHeightChange: onWindowHeightChange
        )
    }
}
