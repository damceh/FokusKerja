import SwiftUI

/// One bot with its motion: a hop when its Agent starts working, a hard two-frame loop while it
/// works, and a short crossfade when its mood changes.
///
/// The loop exists only while the bot's window is on screen (`isOnScreen`), the Agent is working
/// and Reduce Motion is off. In every other case the bot is a plain static view, so nothing is
/// animating. The popover passes its visibility, the pill passes whether
/// it is presented.
struct AgentBotStage: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var wakes = 0

    let presentation: AgentPresentation
    let cell: Int
    let isOnScreen: Bool

    var body: some View {
        let loops = isOnScreen && presentation.isWorking && !reduceMotion
        ZStack {
            AgentBotFrames(presentation: presentation, cell: cell, loops: loops)
                // A new identity per mood makes the change a crossfade; the frame swap inside a
                // mood keeps its identity and so never animates.
                .id(presentation.mood)
                .transition(.opacity)
        }
        .frame(width: CGFloat(PixelSprite.side * cell), height: CGFloat(PixelSprite.side * cell))
        .adaptiveAnimation(SpringCurves.hoverCrossfade, value: presentation.mood)
        .keyframeAnimator(initialValue: CGFloat(0), trigger: reduceMotion ? 0 : wakes) { view, offset in
            view.offset(y: offset)
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(-SpringCurves.agentWakeHopHeight, duration: SpringCurves.nudgeHopDuration)
                CubicKeyframe(0, duration: SpringCurves.nudgeHopDuration)
            }
        }
        .onChange(of: presentation.mood) { _, mood in
            if mood == .working { wakes += 1 }
        }
    }
}

private struct AgentBotFrames: View {
    let presentation: AgentPresentation
    let cell: Int
    let loops: Bool

    var body: some View {
        if loops {
            // Core Animation swaps the two frames, so the app does no work per frame.
            PixelSpriteLoopView(
                frames: AgentPresentation.workingPoses.map { AgentSprites.sprite(for: presentation.kind, pose: $0) },
                palette: AgentSprites.palette(for: presentation.kind),
                cell: cell,
                interval: SpringCurves.agentBotFrameInterval
            )
        } else {
            AgentBotView(kind: presentation.kind, pose: presentation.pose(frame: 0, animates: false), cell: cell)
        }
    }
}
