import SwiftUI

/// Pause/Resume/Start, Stop and Expand: three 24×24 buttons that replace the mini ring on hover.
struct PillHoverControls: View {
    @Environment(TimerEngine.self) private var engine
    let onExpand: () -> Void

    var body: some View {
        HStack(spacing: Graphite.gapXS) {
            primaryButton
            Button("Stop", systemImage: "stop.fill") { engine.reset() }
                .disabled(!engine.hasActiveSession)
            Button("Expand", systemImage: "arrow.up.left.and.arrow.down.right", action: onExpand)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(PillIconButtonStyle())
    }

    @ViewBuilder
    private var primaryButton: some View {
        if engine.isRunning {
            Button("Pause", systemImage: "pause.fill") { engine.pause() }
        } else if engine.isPaused {
            Button("Resume", systemImage: "play.fill") { engine.resume() }
        } else {
            Button("Start", systemImage: "play.fill") { engine.start() }
        }
    }
}
