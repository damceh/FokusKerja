import SwiftUI

/// 16pt flat progress ring shown in the pill's idle (non-hover) slot.
struct PillProgressRing: View {
    let progress: Double
    let tint: Color
    /// The ring animates only when a session starts or ends; per-tick progress updates are
    /// far too small to see and would otherwise restart an animation four times a second.
    let isSessionActive: Bool

    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.10), lineWidth: 2)
            Circle()
                .trim(from: 0, to: min(1, max(0, progress)))
                .stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: 16, height: 16)
        .adaptiveAnimation(SpringCurves.ringTick, value: isSessionActive)
        .accessibilityHidden(true)
    }
}
