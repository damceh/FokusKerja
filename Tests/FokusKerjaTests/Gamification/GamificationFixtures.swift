import Foundation
@testable import FokusKerja

enum GamificationFixtures {
    /// Gregorian UTC calendar so day boundaries do not depend on the machine's time zone.
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    static var engine: GamificationEngine {
        GamificationEngine(calendar: calendar)
    }

    static func state(
        xp: Int = 0,
        level: Int = 1,
        streak: Int = 0,
        isClean: Bool = true
    ) -> GamificationState {
        var state = GamificationState(lastActiveDate: Date(timeIntervalSince1970: 0))
        state.totalXP = xp
        state.currentLevel = level
        state.streakDays = streak
        state.isCleanDay = isClean
        return state
    }

    static func date(day: Int, hour: Int = 12, minute: Int = 0, second: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 6, day: day, hour: hour, minute: minute, second: second))!
    }

    static func approximatelyEqual(_ lhs: Double, _ rhs: Double) -> Bool {
        abs(lhs - rhs) < 1e-9
    }
}
