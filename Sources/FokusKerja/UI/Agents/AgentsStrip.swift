import SwiftUI

/// The popover's row of Agent Bots, one equal column per enabled Agent. Only shown when at
/// least one Agent is enabled, so users who never opt in see no change.
struct AgentsStrip: View {
    @Environment(AgentObserver.self) private var observer
    @Environment(AgentSettings.self) private var settings

    static let height: CGFloat = 52

    var body: some View {
        HStack(spacing: Graphite.gapSM) {
            ForEach(AgentKind.allCases.filter { settings.enabled.contains($0) }, id: \.self) { kind in
                AgentBotCell(presentation: AgentPresentation(kind: kind, state: observer.states[kind] ?? .asleep))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, Graphite.gapSM)
        .frame(height: Self.height)
        .background(RoundedRectangle(cornerRadius: Graphite.innerRadius, style: .continuous).fill(Graphite.card))
    }
}
