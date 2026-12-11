import SwiftUI

/// Pause, Resume or Start, depending on the session state.
struct PillPrimaryButton: View {
    @Environment(TimerEngine.self) private var engine

    var body: some View {
        if engine.isRunning {
            Button("Pause", systemImage: "pause.fill") { engine.pause() }
        } else if engine.isPaused {
            Button("Resume", systemImage: "play.fill") { engine.resume() }
        } else {
            Button("Start", systemImage: "play.fill") { engine.start() }
        }
    }
}
