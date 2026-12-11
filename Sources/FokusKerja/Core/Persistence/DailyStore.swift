import Foundation

/// Everything persisted between launches.
struct PersistedState: Codable, Equatable, Sendable {
    var session: SessionState
    var gamification: GamificationState
}

/// JSON-in-`UserDefaults` persistence with a calendar-day rollover.
///
/// On `load()`, if `gamification.lastActiveDate` is not today, the daily counters
/// (`dailyFocusSeconds`, `scrollingRemainingSeconds`, `isCleanDay`) are reset, and the streak
/// is zeroed when a whole calendar day passed without reaching the daily goal.
final class DailyStore {
    static let defaultKey = "com.fokuskerja.macos.state.v1"

    private let defaults: UserDefaults
    private let key: String
    private let calendar: Calendar
    private let now: () -> Date
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(
        defaults: UserDefaults = .standard,
        key: String = DailyStore.defaultKey,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { .now }
    ) {
        self.defaults = defaults
        self.key = key
        self.calendar = calendar
        self.now = now
    }

    /// Loads saved state, applying the daily reset. Missing or undecodable data yields fresh defaults.
    func load() -> PersistedState {
        guard
            let data = defaults.data(forKey: key),
            let state = try? decoder.decode(PersistedState.self, from: data)
        else {
            return PersistedState(session: SessionState(), gamification: GamificationState(lastActiveDate: now()))
        }
        return applyingDailyReset(state)
    }

    /// Returns `state` with the daily counters reset when its `lastActiveDate` is not today.
    func applyingDailyReset(_ state: PersistedState) -> PersistedState {
        let current = now()
        guard !calendar.isDate(state.gamification.lastActiveDate, inSameDayAs: current) else { return state }
        var reset = state
        reset.session.resetDailyCounters()
        reset.gamification.resetDailyFlags()
        reset.gamification.resetStreakIfBroken(now: current, calendar: calendar)
        reset.gamification.lastActiveDate = current
        return reset
    }

    func save(_ state: PersistedState) throws {
        defaults.set(try encoder.encode(state), forKey: key)
    }

    func clear() {
        defaults.removeObject(forKey: key)
    }
}
