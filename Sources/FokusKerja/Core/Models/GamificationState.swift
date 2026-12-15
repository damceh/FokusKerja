import Foundation

struct GamificationState: Codable, Equatable, Sendable {
    var totalXP = 0
    var currentLevel = 1
    var streakDays = 0
    /// `true` until the first overtime of the day; voids the streak multiplier when `false`.
    var isCleanDay = true
    var lastActiveDate: Date
    /// Day the streak last advanced; guards the once-per-calendar-day increment.
    var lastStreakAwardDate: Date?

    init(lastActiveDate: Date = .now) {
        self.lastActiveDate = lastActiveDate
    }

    /// Lenient: fields missing from older saved data take their defaults (see `LenientDecoding`).
    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = GamificationState()
        totalXP = try c.decode(.totalXP, default: defaults.totalXP)
        currentLevel = try c.decode(.currentLevel, default: defaults.currentLevel)
        streakDays = try c.decode(.streakDays, default: defaults.streakDays)
        isCleanDay = try c.decode(.isCleanDay, default: defaults.isCleanDay)
        // An unknown date must not look like "active today", or the daily reset would be skipped
        // and yesterday's counters would carry over. A date in the past always triggers the reset.
        lastActiveDate = try c.decode(.lastActiveDate, default: Date.distantPast)
        lastStreakAwardDate = try c.decodeIfPresent(Date.self, forKey: .lastStreakAwardDate)
    }

    /// XP needed to advance from `level` to `level + 1` (500 per level number).
    static func xpRequiredForNextLevel(_ level: Int) -> Int {
        500 * max(1, level)
    }

    /// Total XP at which `level` begins. XP never drains below this (level floor lock).
    static func levelFloorXP(_ level: Int) -> Int {
        let l = max(1, level)
        return 250 * l * (l - 1)
    }

    /// XP earned within the current level.
    var xpIntoLevel: Int {
        max(0, totalXP - Self.levelFloorXP(currentLevel))
    }

    /// Multiplier the current streak earns: `1.0 + min(streakDays * 0.1, 0.5)`.
    var streakMultiplier: Double {
        1.0 + min(Double(streakDays) * 0.1, 0.5)
    }

    /// `streakMultiplier` on a clean day, otherwise `1.0`.
    var cleanMultiplier: Double {
        isCleanDay ? streakMultiplier : 1.0
    }

    /// Clears the per-day flag. XP, level and streak are preserved.
    mutating func resetDailyFlags() {
        isCleanDay = true
    }

    /// Zeroes the streak when more than one calendar day separates `now` from the last
    /// day the daily goal was reached (a day was missed entirely).
    mutating func resetStreakIfBroken(now: Date, calendar: Calendar) {
        guard streakDays > 0, let last = lastStreakAwardDate else { return }
        let gap = calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: last), to: calendar.startOfDay(for: now)
        ).day ?? 0
        if gap > 1 { streakDays = 0 }
    }
}
