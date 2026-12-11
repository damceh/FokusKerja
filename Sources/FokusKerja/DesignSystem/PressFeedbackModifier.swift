import SwiftUI

/// Pressed-state feedback: a 0.97 scale normally, a dim to 70% opacity under Reduce Motion.
struct PressFeedbackModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isPressed: Bool

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed ? SpringCurves.pressScale(reduceMotion: reduceMotion) : 1)
            .opacity(isPressed ? SpringCurves.pressOpacity(reduceMotion: reduceMotion) : 1)
            .adaptiveAnimation(SpringCurves.pressFeedback, value: isPressed)
    }
}

extension View {
    func pressFeedback(isPressed: Bool) -> some View {
        modifier(PressFeedbackModifier(isPressed: isPressed))
    }
}
