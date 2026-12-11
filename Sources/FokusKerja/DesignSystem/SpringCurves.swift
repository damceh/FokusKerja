import SwiftUI

/// Motion presets from `DESIGN.md`. SwiftUI springs retarget from the current
/// value and velocity, so animations using these stay interruptible.
///
/// With Reduce Motion on, every curve collapses to a short ease and press feedback dims
/// instead of scaling, so nothing travels across the screen and state changes read as fades.
enum SpringCurves {
    static let stateChange = Animation.spring(response: 0.25, dampingFraction: 0.85)
    static let ringTick = Animation.easeOut(duration: 0.25)
    static let pressFeedback = Animation.easeOut(duration: 0.10)
    static let hoverCrossfade = Animation.easeInOut(duration: 0.15)
    static let reducedMotion = Animation.easeInOut(duration: 0.15)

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

/// Tactile press feedback: scales to `SpringCurves.pressScale` while pressed.
struct TactilePressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .pressFeedback(isPressed: configuration.isPressed)
    }
}

extension ButtonStyle where Self == TactilePressButtonStyle {
    static var tactilePress: TactilePressButtonStyle { TactilePressButtonStyle() }
}
