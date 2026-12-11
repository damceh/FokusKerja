import SwiftUI

/// Flat capsule progress bar: hairline track, solid tint fill, no glow.
struct GraphiteProgressBar: View {
    let progress: Double
    let tint: Color
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Color.white.opacity(0.08))
            Capsule()
                .fill(tint)
                .frame(width: width * min(1, max(0, progress)))
        }
        .frame(width: width, height: height)
        .adaptiveAnimation(SpringCurves.ringTick, value: progress)
        .accessibilityHidden(true)
    }
}
