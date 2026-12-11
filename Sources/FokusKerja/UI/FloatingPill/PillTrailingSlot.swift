import SwiftUI

/// Fixed 80×24 slot at the pill's trailing edge. Normally it crossfades between the mini ring
/// and the hover controls; in overtime it holds the Focus button instead.
struct PillTrailingSlot: View {
    let isHovering: Bool
    let isOvertime: Bool
    let progress: Double
    let tint: Color
    let onExpand: () -> Void

    static let width: CGFloat = 80

    var body: some View {
        ZStack(alignment: .trailing) {
            if isOvertime {
                PillOvertimeFocusButton()
            } else {
                PillProgressRing(progress: progress, tint: tint)
                    .padding(.trailing, 4)
                    .opacity(isHovering ? 0 : 1)
                PillHoverControls(onExpand: onExpand)
                    .opacity(isHovering ? 1 : 0)
                    .allowsHitTesting(isHovering)
            }
        }
        .frame(width: Self.width, height: 24, alignment: .trailing)
        .adaptiveAnimation(SpringCurves.hoverCrossfade, value: isHovering)
    }
}
