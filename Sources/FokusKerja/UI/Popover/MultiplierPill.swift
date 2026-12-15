import SwiftUI

/// Streak multiplier: green while the day is clean, struck through and dimmed once voided.
struct MultiplierPill: View {
    let gamification: GamificationState

    var body: some View {
        let clean = gamification.isCleanDay
        let text = TimeFormat.multiplier(gamification.streakMultiplier)
        Text(text)
            .font(.system(size: 10, weight: .semibold).monospacedDigit())
            .strikethrough(!clean)
            .foregroundStyle(clean ? Graphite.systemGreen : Graphite.textMuted)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                Capsule().fill(clean ? Graphite.systemGreen.opacity(0.12) : Color.white.opacity(0.05))
            )
            .adaptiveAnimation(SpringCurves.stateChange, value: clean)
            .accessibilityLabel(clean ? String(localized: "Multiplier \(text)") : String(localized: "Multiplier lost today"))
    }
}
