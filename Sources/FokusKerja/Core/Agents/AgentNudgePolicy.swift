import Foundation

/// Decides when an Agent finishing deserves a Nudge: it ended a turn while the user is
/// scrolling or on a coffee break, and has not already tapped them in the last minute.
///
/// It reads state and never changes any: a Nudge is never a penalty, and the timer, XP and the
/// Scrolling Pool are not its business.
struct AgentNudgePolicy {
    /// An Agent that finishes several quick turns in a row taps the user once.
    static let cooldown: TimeInterval = 60

    private var lastNudge: [AgentKind: Date] = [:]

    /// `true` when `old` → `new` is a Nudge; records it, so only call this once per transition.
    mutating func shouldNudge(
        kind: AgentKind,
        old: AgentState,
        new: AgentState,
        mode: TimerMode,
        hasActiveSession: Bool,
        now: Date
    ) -> Bool {
        guard case .working = old, new == .waiting else { return false }
        guard hasActiveSession, mode == .scrolling || mode == .coffee else { return false }
        if let last = lastNudge[kind], now.timeIntervalSince(last) < Self.cooldown { return false }
        lastNudge[kind] = now
        return true
    }
}
