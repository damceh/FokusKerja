/// What one session's last message says. It is the only thing that leaves the file reader:
/// the transcript text itself is never kept.
enum AgentActivity: Equatable, Sendable {
    /// Mid-turn: a tool call is running, or a reply is on its way.
    case working
    /// The agent ended its turn and is waiting for the user.
    case finished
    /// The last turn ended with an error or was cut off.
    case stopped
    /// The whole file holds no turn yet: only setup entries or local commands such as `/clear`.
    case idle
}
