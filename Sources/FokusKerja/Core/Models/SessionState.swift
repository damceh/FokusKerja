import Foundation

/// Active timer session plus today's focus/scrolling counters.
///
/// Time is wall-clock based: `targetEndDate` is the source of truth while running and
/// remaining time is derived from the current date, never from a decremented counter.
/// While paused, the exact remainder is kept in `pausedRemainingSeconds`.
struct SessionState: Codable, Equatable, Sendable {
    static let defaultDailyFocusGoalSeconds = 4 * 60 * 60

    var activeMode: TimerMode = .focus
    var plannedDurationSeconds: Int = TimerMode.focus.defaultDuration
    var sessionStartDate: Date?
    var targetEndDate: Date?
    var pausedRemainingSeconds: Double?

    var isRunning = false
    var isOvertime = false
    var overtimeSeconds = 0
    /// `true` while running a snooze grace period; the scrolling pool is already spent.
    var isSnoozed = false
    /// Nominal XP owed for the current overtime stretch (15 XP per minute).
    var overtimeDrainUnits = 0
    /// XP actually removed during the current overtime stretch (after the level floor clamp).
    var overtimeXPDrained = 0

    var dailyFocusSeconds = 0
    var dailyFocusGoalSeconds = SessionState.defaultDailyFocusGoalSeconds
    var scrollingRemainingSeconds = TimerMode.scrolling.defaultDuration
    var focusDurationSeconds = TimerMode.focus.defaultDuration
    var shortBreakDurationSeconds = TimerMode.shortBreak.defaultDuration
    var coffeeDurationSeconds = TimerMode.coffee.defaultDuration
    /// Daily scrolling pool; `scrollingRemainingSeconds` is refilled to this each day.
    var scrollingAllowanceSeconds = TimerMode.scrolling.defaultDuration

    var currentTask = ""

    init() {}

    /// Lenient: fields missing from older saved data take their defaults (see `LenientDecoding`).
    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // One source of truth: a missing field takes the value the property declares above.
        let d = SessionState()
        activeMode = try c.decode(.activeMode, default: d.activeMode)
        plannedDurationSeconds = try c.decode(.plannedDurationSeconds, default: d.plannedDurationSeconds)
        sessionStartDate = try c.decodeIfPresent(Date.self, forKey: .sessionStartDate)
        targetEndDate = try c.decodeIfPresent(Date.self, forKey: .targetEndDate)
        pausedRemainingSeconds = try c.decodeIfPresent(Double.self, forKey: .pausedRemainingSeconds)
        isRunning = try c.decode(.isRunning, default: d.isRunning)
        isOvertime = try c.decode(.isOvertime, default: d.isOvertime)
        overtimeSeconds = try c.decode(.overtimeSeconds, default: d.overtimeSeconds)
        isSnoozed = try c.decode(.isSnoozed, default: d.isSnoozed)
        overtimeDrainUnits = try c.decode(.overtimeDrainUnits, default: d.overtimeDrainUnits)
        overtimeXPDrained = try c.decode(.overtimeXPDrained, default: d.overtimeXPDrained)
        dailyFocusSeconds = try c.decode(.dailyFocusSeconds, default: d.dailyFocusSeconds)
        dailyFocusGoalSeconds = try c.decode(.dailyFocusGoalSeconds, default: d.dailyFocusGoalSeconds)
        focusDurationSeconds = try c.decode(.focusDurationSeconds, default: d.focusDurationSeconds)
        shortBreakDurationSeconds = try c.decode(.shortBreakDurationSeconds, default: d.shortBreakDurationSeconds)
        coffeeDurationSeconds = try c.decode(.coffeeDurationSeconds, default: d.coffeeDurationSeconds)
        scrollingAllowanceSeconds = try c.decode(.scrollingAllowanceSeconds, default: d.scrollingAllowanceSeconds)
        // The balance refills to the user's own allowance, not to the built-in constant.
        scrollingRemainingSeconds = try c.decode(.scrollingRemainingSeconds, default: scrollingAllowanceSeconds)
        currentTask = try c.decode(.currentTask, default: d.currentTask)
    }

    /// Seconds left until `targetEndDate`, clamped at 0. Zero when no session is scheduled.
    func remainingSeconds(at now: Date) -> Int {
        guard let targetEndDate else { return 0 }
        return max(0, Int(targetEndDate.timeIntervalSince(now).rounded(.up)))
    }

    /// Configured session length for `mode`. For `.scrolling` this is the daily allowance.
    func duration(for mode: TimerMode) -> Int {
        switch mode {
        case .focus: focusDurationSeconds
        case .shortBreak: shortBreakDurationSeconds
        case .coffee: coffeeDurationSeconds
        case .scrolling: scrollingAllowanceSeconds
        }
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
        scrollingRemainingSeconds = scrollingAllowanceSeconds
    }
}
