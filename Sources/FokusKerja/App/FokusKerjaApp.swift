import SwiftUI

@main
struct FokusKerjaApp: App {
    var body: some Scene {
        MenuBarExtra {
            VStack(spacing: 12) {
                Text("FokusKerja")
                    .font(.headline)
                Text("Ready for Claude Code / Antigravity")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Divider()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
            }
            .padding(12)
            .frame(width: 240)
        } label: {
            Label("FokusKerja", systemImage: "timer")
        }
        .menuBarExtraStyle(.window)
    }
}
