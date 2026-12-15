import SwiftUI

struct ClaudeHookPreview: View {
    let blocks: [String]
    let backupName: String

    var body: some View {
        VStack(alignment: .leading, spacing: Graphite.gapXS) {
            ScrollView {
                Text(verbatim: blocks.joined(separator: "\n"))
                    .font(Graphite.Typography.statusMicro.monospaced())
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Graphite.gapSM)
            }
            .frame(height: 80)
            .background(Graphite.recessed, in: RoundedRectangle(cornerRadius: Graphite.gapXS))
            Text("Backup: \(backupName)")
                .font(Graphite.Typography.statusMicro)
                .foregroundStyle(Graphite.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
