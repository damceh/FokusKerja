import SwiftUI

/// Flat capsule progress bar: hairline track, solid tint fill, no glow.
struct GraphiteProgressBar: View {
    let progress: Double
    let tint: Color
    let width: CGFloat
    let height: CGFloat
    /// Set to `false` for values that change a little every tick (the daily goal bar).
    var animated = true

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Color.white.opacity(0.08))
            Capsule()
                .fill(tint)
                .frame(width: width * min(1, max(0, progress)))
        }
        .frame(width: width, height: height)
        .adaptiveAnimation(SpringCurves.ringTick, value: animated ? progress : 0)
        .accessibilityHidden(true)
    }
}
