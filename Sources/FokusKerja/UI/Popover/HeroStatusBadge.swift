import SwiftUI

/// Status dot and mode label at the top of the hero ring.
struct HeroStatusBadge: View {
    @Environment(TimerEngine.self) private var engine

    private var statusText: String {
        if engine.isOvertime { return String(localized: "Overtime") }
        if engine.isPaused { return String(localized: "Paused") }
        return engine.activeMode.title
    }

    private var statusDot: Color {
        if engine.isOvertime { return Graphite.systemRed }
        if engine.isRunning { return engine.activeMode.accentColor }
        return Graphite.textMuted
    }

    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(statusDot).frame(width: 5, height: 5)
            Text(statusText.uppercased())
                .font(Graphite.Typography.statusMicro)
                .tracking(0.8)
                .foregroundStyle(Graphite.textTertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .contentTransition(.opacity)
        }
        .frame(height: 14)
        .adaptiveAnimation(SpringCurves.stateChange, value: statusDot)
        .adaptiveAnimation(SpringCurves.stateChange, value: statusText)
        .accessibilityHidden(true)
    }
}
