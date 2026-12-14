import Foundation

/// Reduces an Agent's session snapshots to one `AgentState`.
enum AgentStateReducer {
    /// A session whose file was last written longer ago than this is not live.
    static let liveWindow: TimeInterval = 600

    static func reduce(_ snapshots: [AgentSessionSnapshot], needsYouSessions: Int = 0, now: Date) -> AgentState {
        if needsYouSessions > 0 { return .needsYou }

        let cutoff = now.addingTimeInterval(-liveWindow)
        let live = snapshots.filter { $0.modified > cutoff }

        // A live file whose last message is out of reach (one entry larger than the biggest tail
        // read) counts as working. An `.idle` session matches none of the cases below.
        let working = live.filter { $0.activity == .working || $0.activity == nil }.count
        if working > 0 { return .working(sessions: working) }

        let lastStopped = live.filter { $0.activity == .stopped }.map(\.modified).max()
        let lastFinished = live.filter { $0.activity == .finished }.map(\.modified).max()

        if let lastStopped, lastFinished.map({ lastStopped > $0 }) ?? true { return .stopped }
        if lastFinished != nil { return .waiting }
        return .asleep
    }
}
