import Foundation

struct GamificationState: Codable, Equatable, Sendable {
    var totalXP = 0
    var currentLevel = 1
    var streakDays = 0
    /// `true` until the first overtime of the day; voids the streak multiplier when `false`.
    var isCleanDay = true
    var lastActiveDate: Date

    init(lastActiveDate: Date = .now) {
        self.lastActiveDate = lastActiveDate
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

    /// `min(1.5, 1.0 + 0.1 * streakDays)` on a clean day, otherwise `1.0`.
    var cleanMultiplier: Double {
        guard isCleanDay else { return 1.0 }
        return min(1.5, 1.0 + Double(streakDays) * 0.1)
    }

    /// Clears the per-day flag. XP, level and streak are preserved.
    mutating func resetDailyFlags() {
        isCleanDay = true
    }
}
