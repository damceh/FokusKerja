import Foundation

enum NeedsYouEvaluator {
    /// Each session contributes only its latest event. Allow two seconds for transcript writes near the prompt.
    static func count(events: [AgentHookEvent], transcriptModified: [String: Date], now: Date) -> Int {
        let cutoff = now.addingTimeInterval(-AgentStateReducer.liveWindow)
        var count = 0
        for event in events where event.kind.startsNeedsYou && event.time > cutoff {
            let modified = transcriptModified[event.sessionID] ?? .distantPast
            if modified <= event.time.addingTimeInterval(2) { count += 1 }
        }
        return count
    }
}
