import SwiftUI

/// The five stepper rows inside the expanded quotas drawer.
struct QuotaRows: View {
    @Environment(TimerEngine.self) private var engine

    private static let rowSpacing: CGFloat = 4

    var body: some View {
        let s = engine.session
        VStack(spacing: Self.rowSpacing) {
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
                title: String(localized: "Daily Focus Goal"), tint: Graphite.systemBlue,
                valueText: TimeFormat.hoursMinutes(s.dailyFocusGoalSeconds),
                seconds: s.dailyFocusGoalSeconds, step: 30 * 60, range: 30 * 60...12 * 3600,
                isEditable: true
            ) { engine.setDailyFocusGoal($0) }

            QuotaRow(
                title: String(localized: "Scrolling / day"), tint: TimerMode.scrolling.accentColor,
                valueText: TimeFormat.minutes(s.scrollingAllowanceSeconds),
                seconds: s.scrollingAllowanceSeconds, step: 5 * 60, range: 0...120 * 60,
                isEditable: engine.canEditQuota(for: .scrolling)
            ) { engine.setScrollingAllowance($0) }
        }
    }
}
