import SwiftUI

/// Top row: daily goal progress (left), streak/multiplier + level telemetry (center-right),
/// floating-pill and settings buttons (far right).
struct HeaderTelemetryView: View {
    var isPillVisible = false
    /// `nil` disables the pill button until a floating pill is wired up.
    var onTogglePill: (() -> Void)?
    var onOpenSettings: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: Graphite.gapMD) {
            DailyGoalView()
            Spacer(minLength: 0)
            StreakLevelTelemetryView()
            HStack(spacing: 2) {
                HeaderIconButton(
                    symbol: "pip.enter",
                    label: isPillVisible ? String(localized: "Hide floating pill") : String(localized: "Show floating pill"),
                    tint: isPillVisible ? Graphite.systemBlue : Graphite.textTertiary,
                    help: isPillVisible ? String(localized: "Hide floating pill (⌘P)") : String(localized: "Show floating pill (⌘P)"),
                    action: onTogglePill
                )
                HeaderIconButton(
                    symbol: "gearshape",
                    label: String(localized: "Quotas and durations"),
                    tint: Graphite.textTertiary,
                    action: onOpenSettings
                )
            }
        }
        .frame(height: 36)
    }
}
