import SwiftUI

struct ClaudeHookInstalledRow: View {
    @Environment(ClaudeHookStatus.self) private var status
    @State private var reviewingRemoval = false
    let preview: ClaudeHookInstaller.Preview
    let scrollToActions: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Graphite.gapXS) {
            if reviewingRemoval {
                Text("Remove these hooks from ~/.claude/settings.json?")
                ClaudeHookPreview(blocks: preview.removals, backupName: preview.backupName)
                    .onAppear(perform: scrollToActions)
            }
            HStack(spacing: Graphite.gapMD) {
                if reviewingRemoval {
                    Button("Confirm removal") { Task { await status.remove() } }
                    Spacer(minLength: 0)
                    Button("Cancel") {
                        reviewingRemoval = false
                        // Backing out of a removal started from the menu ends that request too.
                        status.cancelRemoval()
                    }
                } else {
                    Text("Needs-you hook active")
                    Spacer(minLength: 0)
                    Button("Remove hook") { reviewingRemoval = true }
                }
            }
            .frame(height: 28)
        }
    }
}
