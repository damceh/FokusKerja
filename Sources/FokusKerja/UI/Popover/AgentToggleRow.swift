import SwiftUI

/// One Agent's switch, with its sleeping bot as the icon. Two of these share a row.
struct AgentToggleRow: View {
    let kind: AgentKind
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: Graphite.gapSM) {
            AgentBotView(kind: kind, pose: .sleep, cell: 2)
            Text(kind.title)
                .font(Graphite.Typography.labelMD)
                .foregroundStyle(Graphite.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Spacer(minLength: 0)
            Toggle(kind.title, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .tint(AgentSprites.palette(for: kind)["b"])
        }
        .frame(maxWidth: .infinity)
        .frame(height: 28)
    }
}
