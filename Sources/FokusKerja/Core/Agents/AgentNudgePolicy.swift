import Foundation

struct AgentNudgePolicy {
    static let cooldown: TimeInterval = 60

    private struct CooldownKey: Hashable {
        let kind: AgentKind
        let reason: AgentNudgeReason
    }

    private var lastNudge: [CooldownKey: Date] = [:]

    /// Records an accepted Nudge, so call only once per transition.
    mutating func shouldNudge(
        kind: AgentKind,
        old: AgentState,
        new: AgentState,
        mode: TimerMode,
        hasActiveSession: Bool,
        now: Date
    ) -> AgentNudgeReason? {
        guard hasActiveSession, mode == .scrolling || mode == .coffee else { return nil }

        let reason: AgentNudgeReason
        if case .working = old, new == .waiting {
            reason = .finished
        } else if new == .needsYou, old != .needsYou {
            reason = .needsYou
        } else {
            return nil
        }

        let key = CooldownKey(kind: kind, reason: reason)
        if let last = lastNudge[key], now.timeIntervalSince(last) < Self.cooldown { return nil }
        lastNudge[key] = now
        return reason
    }
}
