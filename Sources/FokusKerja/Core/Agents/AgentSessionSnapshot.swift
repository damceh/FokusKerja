import Foundation

/// One session file as last seen: when it was written and what its last message said.
struct AgentSessionSnapshot: Equatable, Sendable {
    let path: String
    let modified: Date
    /// `nil` when the readable tail held no classifiable message.
    let activity: AgentActivity?
}
