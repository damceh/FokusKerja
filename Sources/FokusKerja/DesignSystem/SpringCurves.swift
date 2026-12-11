import SwiftUI

/// Motion presets from `DESIGN.md`. SwiftUI springs retarget from the current
/// value and velocity, so animations using these stay interruptible.
enum SpringCurves {
    static let stateChange = Animation.spring(response: 0.25, dampingFraction: 0.85)
    static let ringTick = Animation.easeOut(duration: 0.25)
    static let pressFeedback = Animation.easeOut(duration: 0.10)
    static let hoverCrossfade = Animation.easeInOut(duration: 0.15)

    static let pressScale: CGFloat = 0.97
}

/// Tactile press feedback: scales to `SpringCurves.pressScale` while pressed.
struct TactilePressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? SpringCurves.pressScale : 1)
            .animation(SpringCurves.pressFeedback, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == TactilePressButtonStyle {
    static var tactilePress: TactilePressButtonStyle { TactilePressButtonStyle() }
}
