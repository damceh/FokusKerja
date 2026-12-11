import SwiftUI

/// Top row: daily goal progress (left), streak/multiplier + level telemetry (center-right),
/// floating-pill and settings buttons (far right).
struct HeaderTelemetryView: View {
    @Environment(TimerEngine.self) private var engine

    var isPillVisible = false
    /// `nil` disables the pill button until a floating pill is wired up.
    var onTogglePill: (() -> Void)?
    var onOpenSettings: () -> Void

    private static let goalBarWidth: CGFloat = 136

    var body: some View {
        HStack(alignment: .center, spacing: Graphite.gapMD) {
            dailyGoal
            Spacer(minLength: 0)
            telemetry
            HStack(spacing: 2) {
                HeaderIconButton(
                    symbol: "pip.enter",
                    label: isPillVisible ? "Hide floating pill" : "Show floating pill",
                    tint: isPillVisible ? Graphite.systemBlue : Graphite.textTertiary,
                    action: onTogglePill
                )
                HeaderIconButton(
                    symbol: "gearshape",
                    label: "Quotas and durations",
                    tint: Graphite.textTertiary,
                    action: onOpenSettings
                )
            }
        }
        .frame(height: 36)
    }

    // MARK: Daily goal

    private var dailyGoal: some View {
        let goal = engine.session.dailyFocusGoalSeconds
        let done = engine.liveDailyFocusSeconds
        return VStack(alignment: .leading, spacing: 3) {
            Text("Daily Goal")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Graphite.textTertiary)
            Text("\(TimeFormat.hoursMinutes(done)) / \(TimeFormat.hoursMinutes(goal))")
                .font(Graphite.Typography.labelSM)
                .foregroundStyle(Graphite.textSecondary)
                .lineLimit(1)
            GraphiteProgressBar(
                progress: goal > 0 ? Double(done) / Double(goal) : 0,
                tint: Graphite.systemBlue,
                width: Self.goalBarWidth,
                height: 3
            )
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Daily goal")
        .accessibilityValue("\(TimeFormat.hoursMinutes(done)) of \(TimeFormat.hoursMinutes(goal))")
    }

    // MARK: Streak, multiplier, level

    private var telemetry: some View {
        let g = engine.gamification
        let required = GamificationState.xpRequiredForNextLevel(g.currentLevel)
        let draining = engine.isOvertime
        return VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: 6) {
                HStack(spacing: 2) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(Graphite.systemOrange)
                    Text("\(g.streakDays)d")
                        .font(Graphite.Typography.labelSM)
                        .foregroundStyle(Graphite.textSecondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Streak \(g.streakDays) days")
                multiplierPill(g)
            }
            HStack(spacing: 6) {
                Text("Lv.\(g.currentLevel)")
                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                    .foregroundStyle(Graphite.textTertiary)
                GraphiteProgressBar(
                    progress: Double(g.xpIntoLevel) / Double(required),
                    tint: draining ? Graphite.systemRed : Graphite.systemBlue,
                    width: 64,
                    height: 2
                )
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Level \(g.currentLevel)")
            .accessibilityValue("\(g.xpIntoLevel) of \(required) XP")
        }
    }

    private func multiplierPill(_ g: GamificationState) -> some View {
        let clean = g.isCleanDay
        return Text(TimeFormat.multiplier(g.streakMultiplier))
            .font(.system(size: 10, weight: .semibold).monospacedDigit())
            .strikethrough(!clean)
            .foregroundStyle(clean ? Graphite.systemGreen : Graphite.textMuted)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                Capsule().fill(clean ? Graphite.systemGreen.opacity(0.12) : Color.white.opacity(0.05))
            )
            .adaptiveAnimation(SpringCurves.stateChange, value: clean)
            .accessibilityLabel(clean ? "Multiplier \(TimeFormat.multiplier(g.streakMultiplier))" : "Multiplier lost today")
    }
}

private struct HeaderIconButton: View {
    let symbol: String
    let label: String
    let tint: Color
    let action: (() -> Void)?

    @State private var isHovering = false

    var body: some View {
        Button {
            action?()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 24, height: 24)
                .background(
                    RoundedRectangle(cornerRadius: Graphite.innerRadius, style: .continuous)
                        .fill(Color.white.opacity(isHovering && action != nil ? 0.07 : 0))
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.tactilePress)
        .disabled(action == nil)
        .opacity(action == nil ? 0.4 : 1)
        .onHover { isHovering = $0 }
        .adaptiveAnimation(SpringCurves.hoverCrossfade, value: isHovering)
        .accessibilityLabel(label)
        .help(label)
    }
}
