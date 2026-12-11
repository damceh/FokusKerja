import SwiftUI

/// Two micro-rows: flame + streak + multiplier, then `Lv.X` with a 64×2pt XP bar.
struct StreakLevelTelemetryView: View {
    @Environment(TimerEngine.self) private var engine

    var body: some View {
        let g = engine.gamification
        let required = GamificationState.xpRequiredForNextLevel(g.currentLevel)
        let draining = engine.isOvertime
        VStack(alignment: .trailing, spacing: 4) {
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
                MultiplierPill(gamification: g)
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
}
