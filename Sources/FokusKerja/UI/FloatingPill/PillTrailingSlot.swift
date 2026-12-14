import SwiftUI

/// Fixed 80×24 slot at the pill's trailing edge. Normally it crossfades between the mini ring
/// and the hover controls; in overtime it holds the Focus button instead, which scales in from
/// the trailing edge (a plain fade under Reduce Motion).
struct PillTrailingSlot: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isHovering: Bool
    let isOvertime: Bool
    let progress: Double
    let isSessionActive: Bool
    let tint: Color
    let onExpand: () -> Void

    static let width: CGFloat = 80

    private var recoveryTransition: AnyTransition {
        reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.9, anchor: .trailing))
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            if isOvertime {
                PillOvertimeFocusButton()
                    .transition(recoveryTransition)
            } else {
                ZStack(alignment: .trailing) {
                    PillProgressRing(progress: progress, tint: tint, isSessionActive: isSessionActive)
                        .padding(.trailing, 4)
                        .opacity(isHovering ? 0 : 1)
                    PillHoverControls(onExpand: onExpand)
                        .opacity(isHovering ? 1 : 0)
                        .allowsHitTesting(isHovering)
                }
                .transition(.opacity)
            }
        }
        .frame(width: Self.width, height: 24, alignment: .trailing)
        .overlay(alignment: .leading) {
            PillAgentBots(isOvertime: isOvertime, isHovering: isHovering)
        }
        .adaptiveAnimation(SpringCurves.hoverCrossfade, value: isHovering)
        .adaptiveAnimation(SpringCurves.stateChange, value: isOvertime)
    }
}
