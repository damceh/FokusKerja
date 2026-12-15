import SwiftUI

/// Back to Focus plus the Snooze text button, shown instead of the standard controls in overtime.
struct HeroOvertimeControls: View {
    @Environment(TimerEngine.self) private var engine

    var body: some View {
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
            .help("Back to Focus (⌘↩)")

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
