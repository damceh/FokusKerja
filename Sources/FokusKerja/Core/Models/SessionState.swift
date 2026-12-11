import Foundation

/// Active timer session plus today's focus/scrolling counters.
///
/// Time is wall-clock based: `targetEndDate` is the source of truth and remaining
/// time is derived from the current date, never from a decremented counter.
struct SessionState: Codable, Equatable, Sendable {
    static let defaultDailyFocusGoalSeconds = 4 * 60 * 60

    var activeMode: TimerMode = .focus
    var plannedDurationSeconds: Int = TimerMode.focus.defaultDuration
    var sessionStartDate: Date?
    var targetEndDate: Date?

    var isRunning = false
    var isOvertime = false
    var overtimeSeconds = 0

    var dailyFocusSeconds = 0
    var dailyFocusGoalSeconds = SessionState.defaultDailyFocusGoalSeconds
    var scrollingRemainingSeconds = TimerMode.scrolling.defaultDuration

    var currentTask = ""

    /// Seconds left until `targetEndDate`, clamped at 0. Zero when no session is scheduled.
    func remainingSeconds(at now: Date) -> Int {
        guard let targetEndDate else { return 0 }
        return max(0, Int(targetEndDate.timeIntervalSince(now).rounded(.up)))
    }

    var dailyFocusProgress: Double {
        guard dailyFocusGoalSeconds > 0 else { return 0 }
        return min(1, Double(dailyFocusSeconds) / Double(dailyFocusGoalSeconds))
    }

    var hasReachedDailyFocusGoal: Bool {
        dailyFocusSeconds >= dailyFocusGoalSeconds
    }

    /// Clears the per-day counters. Goal and task are preserved.
    mutating func resetDailyCounters() {
        dailyFocusSeconds = 0
        scrollingRemainingSeconds = TimerMode.scrolling.defaultDuration
    }
}
