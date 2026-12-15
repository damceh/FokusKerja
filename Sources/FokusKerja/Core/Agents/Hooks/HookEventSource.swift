import Foundation

protocol HookEventSource: Sendable {
    /// The directory to watch, or nil for an in-memory source.
    var directory: URL? { get }
    func events(for kind: AgentKind) -> [AgentHookEvent]
    func prune(olderThan cutoff: Date)
}
