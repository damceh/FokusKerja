import SwiftUI

/// 196pt progress ring with the countdown, status, inline XP delta and session controls.
/// Every slot inside the ring has a fixed height so state changes never shift the layout.
struct HeroRingView: View {
    @Environment(TimerEngine.self) private var engine

    private static let diameter: CGFloat = 196
    private static let strokeWidth: CGFloat = 2.5

    private var accent: Color {
        engine.isOvertime ? Graphite.systemRed : engine.activeMode.accentColor
    }

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.white.opacity(0.07), lineWidth: Self.strokeWidth)
            Circle()
                .inset(by: Self.strokeWidth / 2)
                .trim(from: 0, to: engine.progress)
                .stroke(accent, style: StrokeStyle(lineWidth: Self.strokeWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(engine.progress > 0 ? 1 : 0)
                .adaptiveAnimation(SpringCurves.ringTick, value: engine.hasActiveSession)
                .adaptiveAnimation(SpringCurves.stateChange, value: engine.isOvertime)
                .adaptiveAnimation(SpringCurves.stateChange, value: engine.activeMode)

            VStack(spacing: 0) {
                HeroStatusBadge()
                    .padding(.bottom, 2)
                HeroTimerText()
                HeroDeltaSlot()
                    .padding(.top, 2)
                    .padding(.bottom, 6)
                HeroControls()
            }
        }
        .frame(width: Self.diameter, height: Self.diameter)
    }
}
