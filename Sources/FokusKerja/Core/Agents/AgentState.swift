/// What an Agent is doing, summarised over all of its live sessions.
enum AgentState: Equatable, Sendable {
    /// No live session.
    case asleep
    /// At least one live session is mid-turn; `sessions` counts the ones that are.
    case working(sessions: Int)
    /// A turn ended and nothing is working: the agent is waiting for the user.
    case waiting
    /// At least one session is blocked on a user response.
    case needsYou
    /// The last turn errored or was cut off.
    case stopped
}
