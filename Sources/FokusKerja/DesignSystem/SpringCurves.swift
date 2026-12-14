import SwiftUI

/// Motion presets from `DESIGN.md`. SwiftUI springs retarget from the current
/// value and velocity, so animations using these stay interruptible.
///
/// With Reduce Motion on, every curve collapses to a short ease and press feedback dims
/// instead of scaling, so nothing travels across the screen and state changes read as fades.
enum SpringCurves {
    static let stateChange = Animation.spring(response: 0.25, dampingFraction: 0.85)
    /// Drawer reveal: slower than `stateChange` because it travels farther, and critically damped
    /// so the glass never overshoots the window edge.
    static let drawerReveal = Animation.spring(response: 0.3, dampingFraction: 1.0)
    static let ringTick = Animation.easeOut(duration: 0.25)
    static let pressFeedback = Animation.easeOut(duration: 0.10)
    static let hoverCrossfade = Animation.easeInOut(duration: 0.15)
    static let reducedMotion = Animation.easeInOut(duration: 0.15)

    /// Window fades (`NSAnimationContext`): leaving is quicker than arriving.
    static let windowFadeOutDuration: TimeInterval = 0.14
    static let windowFadeInDuration: TimeInterval = 0.18

    /// Agent bot working loop: two frames swapped hard (no easing), only while the popover is
    /// open. Four frames a second reads as "thinking" without drawing the eye.
    static let agentBotFrameInterval: TimeInterval = 0.25

    static let pressScale: CGFloat = 0.97
    static let reducedPressOpacity: Double = 0.7

    static func resolved(_ animation: Animation, reduceMotion: Bool) -> Animation {
        reduceMotion ? reducedMotion : animation
    }

    static func pressScale(reduceMotion: Bool) -> CGFloat {
        reduceMotion ? 1 : pressScale
    }

    static func pressOpacity(reduceMotion: Bool) -> Double {
        reduceMotion ? reducedPressOpacity : 1
    }
}
