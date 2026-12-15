import SwiftUI

/// One Agent's bot in one pose. Static: callers decide when the pose changes.
struct AgentBotView: View {
    let kind: AgentKind
    let pose: AgentBotPose
    /// Points per sprite cell, a whole number (2 in the pill, 3 in the popover).
    let cell: Int

    var body: some View {
        PixelSpriteView(
            sprite: AgentSprites.sprite(for: kind, pose: pose),
            palette: AgentSprites.palette(for: kind),
            cell: cell
        )
    }
}
