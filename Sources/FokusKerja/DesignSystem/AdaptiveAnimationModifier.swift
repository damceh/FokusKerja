import SwiftUI

/// `animation(_:value:)` that swaps in `SpringCurves.reducedMotion` when Reduce Motion is on.
struct AdaptiveAnimationModifier<Value: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let animation: Animation
    let value: Value

    func body(content: Content) -> some View {
        content.animation(SpringCurves.resolved(animation, reduceMotion: reduceMotion), value: value)
    }
}

extension View {
    func adaptiveAnimation<Value: Equatable>(_ animation: Animation, value: Value) -> some View {
        modifier(AdaptiveAnimationModifier(animation: animation, value: value))
    }
}
