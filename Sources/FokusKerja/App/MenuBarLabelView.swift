import SwiftUI

/// Monochrome timer icon with a live tabular countdown (`24:18`, `+04:32`) while a session exists.
struct MenuBarLabelView: View {
    let engine: TimerEngine

    private var title: String? {
        guard engine.hasActiveSession else { return nil }
        return engine.isOvertime
            ? TimeFormat.overtime(engine.overtimeSeconds)
            : TimeFormat.clock(engine.remainingSeconds)
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "timer")
            if let title {
                Text(title).monospacedDigit()
            }
        }
    }
}
