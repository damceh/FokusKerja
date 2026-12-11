import Foundation

/// Stateless XP / level / streak rules. All mutation goes through `inout GamificationState`.
struct GamificationEngine {
    static let xpPerFocusMinute = 10
    /// A focus session must reach this fraction of its planned duration to earn XP.
    static let antiFarmingThreshold = 0.8
    static let overtimeDrainPerMinute = 15

    var calendar: Calendar = .current

    // MARK: Focus XP

    /// XP for a focus session: `10 XP` per completed minute times `cleanMultiplier`,
    /// or `0` when the session ran for less than 80% of `plannedSeconds`.
    func focusXP(elapsedSeconds: Int, plannedSeconds: Int, gamification: GamificationState) -> Int {
        guard plannedSeconds > 0 else { return 0 }
        let elapsed = max(0, min(elapsedSeconds, plannedSeconds))
        guard Double(elapsed) >= Double(plannedSeconds) * Self.antiFarmingThreshold else { return 0 }
        let base = (elapsed / 60) * Self.xpPerFocusMinute
        return Int((Double(base) * gamification.cleanMultiplier).rounded())
    }

    /// Awards focus XP and returns the amount granted (`0` when under the threshold).
    @discardableResult
    func awardFocusXP(elapsedSeconds: Int, plannedSeconds: Int, to gamification: inout GamificationState) -> Int {
        let xp = focusXP(elapsedSeconds: elapsedSeconds, plannedSeconds: plannedSeconds, gamification: gamification)
        addXP(xp, to: &gamification)
        return xp
    }

    // MARK: Overtime

    /// Voids today's clean-day bonus.
    func markOvertime(_ gamification: inout GamificationState) {
        gamification.isCleanDay = false
    }

    /// Whole XP owed after `overtimeSeconds` of overtime (`-15 XP/m`, i.e. 1 XP per 4 s).
    func overtimeDrainXP(forOvertimeSeconds seconds: Int) -> Int {
        max(0, seconds) * Self.overtimeDrainPerMinute / 60
    }

    /// Removes up to `amount` XP, clamped at the current level floor. Returns the XP actually removed.
    @discardableResult
    func drainXP(_ amount: Int, from gamification: inout GamificationState) -> Int {
        guard amount > 0 else { return 0 }
        let before = gamification.totalXP
        addXP(-amount, to: &gamification)
        return before - gamification.totalXP
    }

    // MARK: XP, levels

    /// Applies `delta`, clamps at the level floor (no de-level, never negative), then levels up.
    func addXP(_ delta: Int, to gamification: inout GamificationState) {
        gamification.currentLevel = max(1, gamification.currentLevel)
        gamification.totalXP += delta
        gamification.totalXP = max(gamification.totalXP, GamificationState.levelFloorXP(gamification.currentLevel))
        while gamification.totalXP >= GamificationState.levelFloorXP(gamification.currentLevel + 1) {
            gamification.currentLevel += 1
        }
    }

    // MARK: Streak

    /// Adds one streak day when the daily focus goal is met, at most once per calendar day.
    /// Returns whether the streak advanced.
    @discardableResult
    func registerDailyGoal(for session: SessionState, in gamification: inout GamificationState, now: Date) -> Bool {
        guard session.hasReachedDailyFocusGoal else { return false }
        if let last = gamification.lastStreakAwardDate, calendar.isDate(last, inSameDayAs: now) {
            return false
        }
        gamification.streakDays += 1
        gamification.lastStreakAwardDate = now
        return true
    }
}
