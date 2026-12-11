import SwiftUI

/// Expandable footer for session durations, the daily focus goal and the scrolling allowance.
struct QuotasDrawerView: View {
    @Environment(TimerEngine.self) private var engine
    @Binding var isExpanded: Bool

    private static let rowHeight: CGFloat = 28
    private static let rowSpacing: CGFloat = 6
    private static let rowCount = 5
    private static let contentPadding: CGFloat = 16
    /// Extra popover height while expanded; the root view grows by exactly this much.
    static let expandedExtraHeight: CGFloat =
        CGFloat(rowCount) * rowHeight + CGFloat(rowCount - 1) * rowSpacing + contentPadding

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Graphite.hairline)
                .frame(height: Graphite.hairlineWidth)

            Button {
                withAnimation(SpringCurves.stateChange) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 11, weight: .medium))
                    Text("Quotas & Durations")
                        .font(Graphite.Typography.labelMD)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.up")
                        .font(.system(size: 10, weight: .semibold))
                        .rotationEffect(.degrees(isExpanded ? 0 : 180))
                }
                .foregroundStyle(Graphite.textTertiary)
                .padding(.horizontal, Graphite.popoverPadding + 2)
                .frame(height: 40)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Quotas and durations")
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")

            if isExpanded {
                rows
                    .padding(.horizontal, Graphite.popoverPadding + 2)
                    .padding(.top, 2)
                    .padding(.bottom, Self.contentPadding - 2)
                    .transition(.opacity)
            }
        }
    }

    private var rows: some View {
        let s = engine.session
        return VStack(spacing: Self.rowSpacing) {
            QuotaRow(
                title: TimerMode.focus.title, tint: TimerMode.focus.accentColor,
                valueText: TimeFormat.minutes(s.focusDurationSeconds),
                seconds: s.focusDurationSeconds, step: 5 * 60, range: 5 * 60...120 * 60,
                isEditable: engine.canEditQuota(for: .focus)
            ) { engine.setDuration($0, for: .focus) }

            QuotaRow(
                title: TimerMode.shortBreak.title, tint: TimerMode.shortBreak.accentColor,
                valueText: TimeFormat.minutes(s.shortBreakDurationSeconds),
                seconds: s.shortBreakDurationSeconds, step: 60, range: 60...30 * 60,
                isEditable: engine.canEditQuota(for: .shortBreak)
            ) { engine.setDuration($0, for: .shortBreak) }

            QuotaRow(
                title: TimerMode.coffee.title, tint: TimerMode.coffee.accentColor,
                valueText: TimeFormat.minutes(s.coffeeDurationSeconds),
                seconds: s.coffeeDurationSeconds, step: 5 * 60, range: 5 * 60...60 * 60,
                isEditable: engine.canEditQuota(for: .coffee)
            ) { engine.setDuration($0, for: .coffee) }

            QuotaRow(
                title: "Daily Focus Goal", tint: Graphite.systemBlue,
                valueText: TimeFormat.hoursMinutes(s.dailyFocusGoalSeconds),
                seconds: s.dailyFocusGoalSeconds, step: 30 * 60, range: 30 * 60...12 * 3600,
                isEditable: true
            ) { engine.setDailyFocusGoal($0) }

            QuotaRow(
                title: "Scrolling / day", tint: TimerMode.scrolling.accentColor,
                valueText: TimeFormat.minutes(s.scrollingAllowanceSeconds),
                seconds: s.scrollingAllowanceSeconds, step: 5 * 60, range: 0...120 * 60,
                isEditable: engine.canEditQuota(for: .scrolling)
            ) { engine.setScrollingAllowance($0) }
        }
    }
}

private struct QuotaRow: View {
    let title: String
    let tint: Color
    let valueText: String
    let seconds: Int
    let step: Int
    let range: ClosedRange<Int>
    let isEditable: Bool
    let onChange: (Int) -> Void

    var body: some View {
        HStack(spacing: Graphite.gapSM) {
            Circle().fill(tint).frame(width: 6, height: 6)
            Text(title)
                .font(Graphite.Typography.labelMD)
                .foregroundStyle(Graphite.textSecondary)
                .lineLimit(1)
            Spacer(minLength: 0)
            HStack(spacing: 2) {
                StepButton(symbol: "minus", label: "Decrease \(title)",
                           isEnabled: isEditable && seconds - step >= range.lowerBound) {
                    onChange(seconds - step)
                }
                Text(valueText)
                    .font(Graphite.Typography.labelSM)
                    .foregroundStyle(Graphite.textPrimary)
                    .frame(minWidth: 52)
                StepButton(symbol: "plus", label: "Increase \(title)",
                           isEnabled: isEditable && seconds + step <= range.upperBound) {
                    onChange(seconds + step)
                }
            }
        }
        .frame(height: 28)
        .help(isEditable ? "" : "Reset the running session to edit this")
        .accessibilityElement(children: .contain)
    }
}

private struct StepButton: View {
    let symbol: String
    let label: String
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Graphite.textPrimary)
                .frame(width: 24, height: 24)
                .background(
                    RoundedRectangle(cornerRadius: Graphite.innerRadius, style: .continuous)
                        .fill(Graphite.pillControl)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.tactilePress)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.35)
        .accessibilityLabel(label)
    }
}
