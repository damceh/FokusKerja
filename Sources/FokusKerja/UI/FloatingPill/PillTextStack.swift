import SwiftUI

/// Two locked lines: timer on top, mode / multiplier / XP below. The line heights are fixed
/// so the stack never changes size between states.
struct PillTextStack: View {
    let pill: PillPresentation

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(pill.timerText)
                .font(Graphite.Typography.pillTimer)
                .tracking(-0.3)
                .foregroundStyle(pill.isOvertime ? Graphite.systemRed : Graphite.textPrimary)
                .opacity(pill.isPaused ? 0.55 : 1)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(height: 18, alignment: .leading)
            Text(pill.subtitle)
                .font(Graphite.Typography.statusMicro)
                .foregroundStyle(pill.isOvertime ? Graphite.systemRed.opacity(0.85) : Graphite.textTertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(height: 12, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pill.isOvertime ? String(localized: "Overtime") : String(localized: "Time remaining"))
        .accessibilityValue("\(pill.timerText), \(pill.subtitle)")
    }
}
