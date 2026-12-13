import AppKit

/// Alpha fades for panels, driven by `NSAnimationContext` (SwiftUI cannot animate a window).
@MainActor
enum WindowFade {
    static var prefersReducedMotion: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    /// Fades `window` to `alpha`. Returns when the animation finishes or is replaced by another
    /// animation on the same window.
    static func fade(
        _ window: NSWindow,
        to alpha: CGFloat,
        duration: TimeInterval,
        timing: CAMediaTimingFunctionName
    ) async {
        await NSAnimationContext.runAnimationGroup { context in
            context.duration = duration
            context.timingFunction = CAMediaTimingFunction(name: timing)
            window.animator().alphaValue = alpha
        }
    }
}
