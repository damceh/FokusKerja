import SwiftUI

struct ClaudeHookOfferCard: View {
    @Environment(ClaudeHookStatus.self) private var status
    @State private var showsChanges = false
    let preview: ClaudeHookInstaller.Preview
    let scrollToActions: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Graphite.gapSM) {
            Text("Let Claude Code tell FokusKerja when it needs you?")
                .font(Graphite.Typography.labelMD)
                .accessibilityAddTraits(.isHeader)
            Text(#"Adds 7 small hooks to ~/.claude/settings.json so the bot can show "Needs you" the moment Claude asks for permission. A backup is made first, nothing else in the file changes, and you can remove it any time."#)
                .font(Graphite.Typography.statusMicro)
                .foregroundStyle(Graphite.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if showsChanges {
                ClaudeHookPreview(blocks: preview.additions, backupName: preview.backupName)
                    .onAppear(perform: scrollToActions)
            }
            HStack(spacing: Graphite.gapMD) {
                Button(showsChanges ? String(localized: "Hide changes") : String(localized: "Show changes")) { showsChanges.toggle() }
                    .frame(height: 28)
                Spacer(minLength: 0)
                Button("Not now") { status.decline() }
                    .foregroundStyle(Graphite.textSecondary)
                    .frame(height: 28)
                Button {
                    Task { await status.install() }
                } label: {
                    Text("Add hook")
                        .foregroundStyle(showsChanges ? Graphite.canvas : Graphite.textTertiary)
                        .padding(.horizontal, Graphite.gapMD)
                        .frame(height: 28)
                        .background(showsChanges ? Graphite.systemBlue : Graphite.pillControl, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.tactilePress)
                .disabled(!showsChanges)
                .help(showsChanges
                    ? String(localized: "Back up settings.json and add the hook")
                    : String(localized: "Show changes before adding the hook"))
            }
        }
        .padding(Graphite.gapMD)
        .background(Graphite.card, in: RoundedRectangle(cornerRadius: Graphite.innerRadius, style: .continuous))
    }
}
