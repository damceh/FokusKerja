import SwiftUI

/// The opt-in switches for Agent Bots, at the bottom of the quotas drawer. Each Agent is off
/// until the user turns it on, and the caption says exactly what is read.
struct AgentToggleRows: View {
    @Environment(AgentSettings.self) private var settings

    let onSetAgent: (AgentKind, Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Agent Bots (optional)")
                .font(Graphite.Typography.statusMicro)
                .foregroundStyle(Graphite.textMuted)
                .frame(height: 12, alignment: .leading)

            HStack(spacing: Graphite.gapSM) {
                ForEach(AgentKind.allCases, id: \.self) { kind in
                    AgentToggleRow(
                        kind: kind,
                        isOn: Binding(
                            get: { settings.enabled.contains(kind) },
                            set: { onSetAgent(kind, $0) }
                        )
                    )
                }
            }

            Text("Reads only working or finished, never conversation text.")
                .font(Graphite.Typography.statusMicro)
                .foregroundStyle(Graphite.textMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
