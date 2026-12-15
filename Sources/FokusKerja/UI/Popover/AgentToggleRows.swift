import SwiftUI

/// The opt-in switches for Agent Bots, at the bottom of the quotas drawer. Each Agent is off
/// until the user turns it on, and the caption says exactly what is read.
struct AgentToggleRows: View {
    @Environment(AgentSettings.self) private var settings
    @Environment(ClaudeHookStatus.self) private var status
    @Environment(PopoverVisibility.self) private var visibility

    let isExpanded: Bool
    let onSetAgent: (AgentKind, Bool) -> Void
    let scrollToActions: () -> Void

    var body: some View {
        // A removal the user asked for shows the hook controls even with Claude Code switched off.
        let enabled = settings.enabled.contains(.claudeCode) || status.isRemovalRequested
        let open = isExpanded && visibility.isVisible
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

            Text("Reads agent activity, never stores conversation text.")
                .font(Graphite.Typography.statusMicro)
                .foregroundStyle(Graphite.textMuted)
                .fixedSize(horizontal: false, vertical: true)

            if !settings.enabled.isEmpty {
                Text(#""Needs you" is available for Claude Code only."#)
                    .font(Graphite.Typography.statusMicro)
                    .foregroundStyle(Graphite.textTertiary)
            }

            if status.isRemovalRequested {
                Text("Remove the hook, then FokusKerja asks before deleting its data.")
                    .font(Graphite.Typography.statusMicro)
                    .foregroundStyle(Graphite.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if enabled && open {
                ClaudeHookControls(scrollToActions: scrollToActions)
                    .padding(.bottom, Graphite.gapSM)
                    .id(ClaudeHookControls.anchor)
            }
        }
        .task(id: enabled && open) {
            await status.update(claudeEnabled: enabled, drawerOpen: open)
        }
        // Closing the drawer or the popover backs out of a requested removal.
        .onChange(of: open) { _, isOpen in
            if !isOpen { status.cancelRemoval() }
        }
    }
}
