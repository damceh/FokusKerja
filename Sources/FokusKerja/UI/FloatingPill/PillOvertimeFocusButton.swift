import SwiftUI

/// Compact "Focus" call to action that takes over the trailing slot during overtime.
struct PillOvertimeFocusButton: View {
    @Environment(TimerEngine.self) private var engine

    var body: some View {
        Button {
            engine.returnToFocus()
        } label: {
            Text("Focus")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Graphite.canvas)
                .padding(.horizontal, 12)
                .frame(height: 24)
                .background(Capsule().fill(Graphite.systemBlue))
                .contentShape(Capsule())
        }
        .buttonStyle(.tactilePress)
        .accessibilityLabel("Back to Focus")
    }
}
