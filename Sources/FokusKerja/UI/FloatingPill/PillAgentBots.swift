import SwiftUI

/// The Agent Bots in the pill's trailing slot, on the side away from the progress ring. It
/// draws nothing for an Agent that is asleep or switched off, so users who never opt in see an
/// unchanged pill.
///
/// The slot is a fixed 80 pt wide, so the bots only ever fill space that was already empty:
/// two 24 pt bots fit beside the 20 pt ring, and in overtime one fits beside the Focus button.
struct PillAgentBots: View {
    @Environment(AgentObserver.self) private var observer
    @Environment(AgentSettings.self) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isOvertime: Bool
    let isHovering: Bool

    /// In overtime the 59 pt Focus button leaves ~21 pt of the 80 pt slot, so a 24 pt bot would
    /// overlap it by ~3 pt. The overtime subtitle ends ~17 pt before the slot, so the bot steps
    /// left into that empty space (leaving ~5 pt to the button and ~10 pt to the text) instead of
    /// the button shrinking.
    static let overtimeShift: CGFloat = 8

    private var appearance: AnyTransition {
        reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.9))
    }

    var body: some View {
        let bots = Self.visibleBots(states: observer.states, enabled: settings.enabled, isOvertime: isOvertime)
        HStack(spacing: Graphite.gapXS) {
            ForEach(bots, id: \.kind) { bot in
                PillAgentBot(presentation: bot)
                    .transition(appearance)
            }
        }
        // The hover controls take the whole slot, so the bots step aside for them. In overtime
        // the Focus button does not change on hover and the bot stays.
        .opacity(isHovering && !isOvertime ? 0 : 1)
        .offset(x: isOvertime ? -Self.overtimeShift : 0)
        .allowsHitTesting(false)
        .adaptiveAnimation(SpringCurves.stateChange, value: isOvertime)
        .adaptiveAnimation(SpringCurves.stateChange, value: bots.map(\.kind))
        .adaptiveAnimation(SpringCurves.hoverCrossfade, value: isHovering)
    }

    // MARK: Selection

    /// The bots to draw, in `AgentKind` order.
    ///
    /// Only enabled Agents that are not asleep. In overtime only one fits, so the Agent the user
    /// most needs to see wins: waiting for them first, then working, then stopped.
    static func visibleBots(
        states: [AgentKind: AgentState],
        enabled: Set<AgentKind>,
        isOvertime: Bool
    ) -> [AgentPresentation] {
        let live = AgentKind.allCases.compactMap { kind -> AgentPresentation? in
            guard enabled.contains(kind) else { return nil }
            let presentation = AgentPresentation(kind: kind, state: states[kind] ?? .asleep)
            return presentation.mood == .asleep ? nil : presentation
        }
        guard isOvertime else { return live }

        for mood in [AgentPresentation.Mood.waiting, .working, .stopped] {
            if let match = live.first(where: { $0.mood == mood }) { return [match] }
        }
        return []
    }

    /// A working bot holds its first frame: the pill never loops.
    static func pose(for presentation: AgentPresentation) -> AgentBotPose {
        presentation.pose(frame: 0, animates: false)
    }
}
