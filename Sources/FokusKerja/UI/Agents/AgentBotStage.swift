import SwiftUI

/// One bot with its motion: a hard two-frame loop while the Agent works, and a short crossfade
/// when its mood changes.
///
/// The loop exists only while the popover is visible, the Agent is working and Reduce Motion is
/// off. In every other case the bot is a plain static view: no timeline is created, so nothing
/// wakes the app.
struct AgentBotStage: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(PopoverVisibility.self) private var visibility

    let presentation: AgentPresentation
    let cell: Int

    var body: some View {
        let loops = visibility.isVisible && presentation.isWorking && !reduceMotion
        ZStack {
            AgentBotFrames(presentation: presentation, cell: cell, loops: loops)
                // A new identity per mood makes the change a crossfade; the frame swap inside a
                // mood keeps its identity and so never animates.
                .id(presentation.mood)
                .transition(.opacity)
        }
        .frame(width: CGFloat(PixelSprite.side * cell), height: CGFloat(PixelSprite.side * cell))
        .adaptiveAnimation(SpringCurves.hoverCrossfade, value: presentation.mood)
    }
}

private struct AgentBotFrames: View {
    let presentation: AgentPresentation
    let cell: Int
    let loops: Bool

    var body: some View {
        if loops {
            TimelineView(.periodic(from: .now, by: SpringCurves.agentBotFrameInterval)) { context in
                bot(frame: AgentPresentation.frame(at: context.date), animates: true)
            }
        } else {
            bot(frame: 0, animates: false)
        }
    }

    private func bot(frame: Int, animates: Bool) -> some View {
        AgentBotView(kind: presentation.kind, pose: presentation.pose(frame: frame, animates: animates), cell: cell)
    }
}
