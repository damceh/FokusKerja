import SwiftUI

/// One Agent's bot at pill size (24 pt). It moves like the popover's bot: a hop when its Agent
/// starts working, a two-frame loop while it works, a crossfade between moods. The loop runs
/// only while the pill is on screen.
struct PillAgentBot: View {
    @Environment(PillEntranceModel.self) private var entrance

    let presentation: AgentPresentation

    static let size = CGFloat(PixelSprite.side * 2)

    var body: some View {
        AgentBotStage(presentation: presentation, cell: 2, isOnScreen: entrance.isPresented)
            .nudgeHop(for: presentation.kind)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(presentation.accessibilityLabel)
    }
}
