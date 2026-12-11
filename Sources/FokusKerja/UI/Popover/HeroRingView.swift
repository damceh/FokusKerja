import SwiftUI

/// 196pt progress ring with the countdown, status, inline XP delta and session controls.
/// Every slot inside the ring has a fixed height so state changes never shift the layout.
struct HeroRingView: View {
    @Environment(TimerEngine.self) private var engine

    private static let diameter: CGFloat = 196
    private static let strokeWidth: CGFloat = 2.5
    private static let controlsHeight: CGFloat = 46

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
                .animation(SpringCurves.ringTick, value: engine.progress)
                .animation(SpringCurves.stateChange, value: engine.isOvertime)

            VStack(spacing: 0) {
                statusBadge
                    .padding(.bottom, 2)
                timerText
                deltaSlot
                    .padding(.top, 2)
                    .padding(.bottom, 6)
                controls
            }
        }
        .frame(width: Self.diameter, height: Self.diameter)
    }

    // MARK: Status

    private var statusText: String {
        if engine.isOvertime { return "Overtime" }
        if engine.isPaused { return "Paused" }
        return engine.activeMode.title
    }

    private var statusDot: Color {
        if engine.isOvertime { return Graphite.systemRed }
        if engine.isRunning { return engine.activeMode.accentColor }
        return Graphite.textMuted
    }

    private var statusBadge: some View {
        HStack(spacing: 5) {
            Circle().fill(statusDot).frame(width: 5, height: 5)
            Text(statusText.uppercased())
                .font(Graphite.Typography.statusMicro)
                .tracking(0.8)
                .foregroundStyle(Graphite.textTertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(height: 14)
        .animation(SpringCurves.stateChange, value: statusDot)
        .accessibilityHidden(true)
    }

    // MARK: Timer

    private var timerText: some View {
        let overtime = engine.isOvertime
        let text = overtime
            ? TimeFormat.overtime(engine.overtimeSeconds)
            : TimeFormat.clock(engine.remainingSeconds)
        return Text(text)
            .font(Graphite.Typography.displayTimer)
            .tracking(-1.3)
            .foregroundStyle(overtime ? Graphite.systemRed : Graphite.textPrimary)
            .opacity(engine.isPaused ? 0.55 : 1)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(width: 150, height: 48)
            .animation(SpringCurves.stateChange, value: overtime)
            .accessibilityLabel(overtime ? "Overtime" : "Time remaining")
            .accessibilityValue(text)
    }

    // MARK: Inline XP delta (fixed 18pt)

    private var deltaSlot: some View {
        ZStack {
            if let xp = engine.recentXPDelta {
                deltaCapsule("+\(xp) XP", tint: Graphite.systemGreen)
                    .transition(.opacity)
            } else if engine.isOvertime {
                deltaCapsule(overtimeDeltaText, tint: Graphite.systemRed)
                    .transition(.opacity)
            }
        }
        .frame(height: 18)
        .animation(SpringCurves.stateChange, value: engine.recentXPDelta)
        .animation(SpringCurves.stateChange, value: engine.isOvertime)
    }

    private var overtimeDeltaText: String {
        let rate = "-\(GamificationEngine.overtimeDrainPerMinute) XP/m"
        let drained = engine.currentOvertimeXPDrained
        return drained > 0 ? "\(rate) · -\(drained)" : rate
    }

    private func deltaCapsule(_ text: String, tint: Color) -> some View {
        Text(text)
            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
            .foregroundStyle(tint)
            .lineLimit(1)
            .padding(.horizontal, 8)
            .frame(height: 18)
            .background(Capsule().fill(tint.opacity(0.12)))
    }

    // MARK: Controls (fixed 46pt)

    private var controls: some View {
        ZStack(alignment: .top) {
            if engine.isOvertime {
                overtimeControls.transition(.opacity)
            } else {
                standardControls.transition(.opacity)
            }
        }
        .frame(height: Self.controlsHeight, alignment: .top)
        .animation(SpringCurves.stateChange, value: engine.isOvertime)
    }

    private var standardControls: some View {
        HStack(spacing: Graphite.gapSM) {
            if engine.isRunning {
                Button { engine.pause() } label: { Label("Pause", systemImage: "pause.fill") }
                    .buttonStyle(HeroPillButtonStyle(iconTint: engine.activeMode.accentColor))
            } else if engine.isPaused {
                Button { engine.resume() } label: { Label("Resume", systemImage: "play.fill") }
                    .buttonStyle(HeroPillButtonStyle(iconTint: engine.activeMode.accentColor))
            } else {
                Button { engine.start() } label: { Label("Start", systemImage: "play.fill") }
                    .buttonStyle(HeroPillButtonStyle(iconTint: engine.activeMode.accentColor))
            }
            Button { engine.reset() } label: { Label("Reset", systemImage: "arrow.counterclockwise") }
                .buttonStyle(HeroPillButtonStyle(iconTint: Graphite.textTertiary))
                .disabled(!engine.hasActiveSession)
        }
        .fixedSize()
    }

    private var overtimeControls: some View {
        VStack(spacing: 2) {
            Button { engine.returnToFocus() } label: {
                Text("Back to Focus")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Graphite.canvas)
                    .padding(.horizontal, 14)
                    .frame(height: 28)
                    .background(Capsule().fill(Graphite.systemBlue))
                    .contentShape(Capsule())
            }
            .buttonStyle(.tactilePress)

            Button { engine.snoozeOvertime() } label: {
                Text("Snooze \(TimerEngine.defaultSnoozeMinutes)m")
                    .font(Graphite.Typography.labelSM)
                    .foregroundStyle(Graphite.textTertiary)
                    .frame(height: 16)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.tactilePress)
        }
    }
}

/// Recessed-graphite pill used for Start / Pause / Resume / Reset.
private struct HeroPillButtonStyle: ButtonStyle {
    let iconTint: Color
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(PillLabelStyle(iconTint: iconTint))
            .font(Graphite.Typography.labelMD)
            .foregroundStyle(Graphite.textPrimary)
            .padding(.horizontal, 12)
            .frame(height: 28)
            .background(Capsule().fill(Graphite.pillControl))
            .contentShape(Capsule())
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? SpringCurves.pressScale : 1)
            .animation(SpringCurves.pressFeedback, value: configuration.isPressed)
    }
}

private struct PillLabelStyle: LabelStyle {
    let iconTint: Color

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) {
            configuration.icon
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(iconTint)
            configuration.title
        }
    }
}
