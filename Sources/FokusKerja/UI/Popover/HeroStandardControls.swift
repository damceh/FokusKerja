import SwiftUI

/// Start / Pause / Resume plus Reset.
struct HeroStandardControls: View {
    @Environment(TimerEngine.self) private var engine

    var body: some View {
        HStack(spacing: Graphite.gapSM) {
            if engine.isRunning {
                Button { engine.pause() } label: { Label("Pause", systemImage: "pause.fill") }
                    .buttonStyle(HeroPillButtonStyle(iconTint: engine.activeMode.accentColor))
                    .help("Pause (Space)")
            } else if engine.isPaused {
                Button { engine.resume() } label: { Label("Resume", systemImage: "play.fill") }
                    .buttonStyle(HeroPillButtonStyle(iconTint: engine.activeMode.accentColor))
                    .help("Resume (Space)")
            } else {
                Button { engine.start() } label: { Label("Start", systemImage: "play.fill") }
                    .buttonStyle(HeroPillButtonStyle(iconTint: engine.activeMode.accentColor))
                    .help("Start (Space)")
            }
            Button { engine.reset() } label: { Label("Reset", systemImage: "arrow.counterclockwise") }
                .buttonStyle(HeroPillButtonStyle(iconTint: Graphite.textTertiary))
                .disabled(!engine.hasActiveSession)
        }
        .fixedSize()
    }
}
