import SwiftUI

/// "Daily Goal", the tabular `2h 15m / 4h 00m` ratio and a 136×3pt progress bar.
struct DailyGoalView: View {
    @Environment(TimerEngine.self) private var engine

    private static let barWidth: CGFloat = 136

    var body: some View {
        let goal = engine.session.dailyFocusGoalSeconds
        let done = engine.liveDailyFocusSeconds
        VStack(alignment: .leading, spacing: 3) {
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
                width: Self.barWidth,
                height: 3,
                animated: false
            )
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Daily goal")
        .accessibilityValue("\(TimeFormat.hoursMinutes(done)) of \(TimeFormat.hoursMinutes(goal))")
    }
}
