import SwiftUI

/// A bot with its name and state, in fixed-height lines so a state change never moves anything.
struct AgentBotCell: View {
    @Environment(PopoverVisibility.self) private var visibility

    let presentation: AgentPresentation

    var body: some View {
        HStack(spacing: Graphite.gapSM) {
            AgentBotStage(presentation: presentation, cell: 3, isOnScreen: visibility.isVisible)
                .nudgeHop(for: presentation.kind)
            VStack(alignment: .leading, spacing: 0) {
                Text(presentation.name)
                    .font(Graphite.Typography.labelMD)
                    .foregroundStyle(Graphite.textPrimary)
                    .lineLimit(1)
                    .frame(height: 16, alignment: .leading)
                Text(presentation.stateText)
                    .font(Graphite.Typography.statusMicro)
                    .foregroundStyle(Graphite.textTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(height: 12, alignment: .leading)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(presentation.accessibilityLabel)
    }
}
