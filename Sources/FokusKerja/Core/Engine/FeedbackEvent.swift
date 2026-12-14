import Foundation

enum FeedbackEvent {
    case focusCompleted(xp: Int)
    case breakCompleted(TimerMode)
    case overtimeStarted(TimerMode)
    /// An Agent ended its turn while the user was scrolling or on a break.
    case agentFinished(AgentKind)
    case agentNeedsYou(AgentKind)
}
