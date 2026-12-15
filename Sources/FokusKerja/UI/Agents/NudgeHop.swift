import SwiftUI

/// Hops a bot twice when its Agent nudges the user: up and down, twice, about half a second in
/// all. It plays once per Nudge, and never under Reduce Motion (the sound, the notification and
/// the pose change still tell the user).
private struct NudgeHopModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AgentNudgeModel.self) private var nudges

    let kind: AgentKind

    func body(content: Content) -> some View {
        let height = SpringCurves.nudgeHopHeight
        let leg = SpringCurves.nudgeHopDuration
        content.keyframeAnimator(
            initialValue: CGFloat(0),
            trigger: reduceMotion ? 0 : (nudges.pulse[kind] ?? 0)
        ) { view, offset in
            view.offset(y: offset)
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(-height, duration: leg)
                CubicKeyframe(0, duration: leg)
                CubicKeyframe(-height, duration: leg)
                CubicKeyframe(0, duration: leg)
            }
        }
    }
}

extension View {
    func nudgeHop(for kind: AgentKind) -> some View {
        modifier(NudgeHopModifier(kind: kind))
    }
}
