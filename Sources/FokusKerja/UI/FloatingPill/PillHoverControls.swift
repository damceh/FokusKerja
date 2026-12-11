import SwiftUI

/// Pause/Resume/Start, Stop and Expand: three 24×24 buttons that replace the mini ring on hover.
struct PillHoverControls: View {
    @Environment(TimerEngine.self) private var engine
    let onExpand: () -> Void

    var body: some View {
        HStack(spacing: Graphite.gapXS) {
            PillPrimaryButton()
            Button("Stop", systemImage: "stop.fill") { engine.reset() }
                .disabled(!engine.hasActiveSession)
            Button("Expand", systemImage: "arrow.up.left.and.arrow.down.right", action: onExpand)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(PillIconButtonStyle())
    }
}
