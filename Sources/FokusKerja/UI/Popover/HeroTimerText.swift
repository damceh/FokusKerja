import SwiftUI

/// The 44pt countdown, or the `+MM:SS` count-up in overtime.
struct HeroTimerText: View {
    @Environment(TimerEngine.self) private var engine

    var body: some View {
        let overtime = engine.isOvertime
        let text = overtime
            ? TimeFormat.overtime(engine.overtimeSeconds)
            : TimeFormat.clock(engine.remainingSeconds)
        Text(text)
            .font(Graphite.Typography.displayTimer)
            .tracking(-1.3)
            .foregroundStyle(overtime ? Graphite.systemRed : Graphite.textPrimary)
            .opacity(engine.isPaused ? 0.55 : 1)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .contentTransition(.numericText())
            .frame(width: 150, height: 48)
            .adaptiveAnimation(SpringCurves.stateChange, value: overtime)
            .adaptiveAnimation(SpringCurves.stateChange, value: engine.activeMode)
            .accessibilityLabel(overtime ? String(localized: "Overtime") : String(localized: "Time remaining"))
            .accessibilityValue(text)
    }
}
