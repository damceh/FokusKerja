import SwiftUI

/// One Agent's bot at pill size (24 pt). It never loops: the pose changes only when the
/// Agent's mood does, and then as a short crossfade.
struct PillAgentBot: View {
    let presentation: AgentPresentation

    static let size = CGFloat(PixelSprite.side * 2)

    var body: some View {
        ZStack {
            AgentBotView(kind: presentation.kind, pose: PillAgentBots.pose(for: presentation), cell: 2)
                // A new identity per mood makes the change a crossfade.
                .id(presentation.mood)
                .transition(.opacity)
        }
        .frame(width: Self.size, height: Self.size)
        .adaptiveAnimation(SpringCurves.hoverCrossfade, value: presentation.mood)
        .nudgeHop(for: presentation.kind)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(presentation.accessibilityLabel)
    }
}
