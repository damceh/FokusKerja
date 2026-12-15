import Foundation
import os

/// JSON-in-`UserDefaults` persistence with a calendar-day rollover.
///
/// On `load()`, if `gamification.lastActiveDate` is not today, the daily counters
/// (`dailyFocusSeconds`, `scrollingRemainingSeconds`, `isCleanDay`) are reset, and the streak
/// is zeroed when a whole calendar day passed without reaching the daily goal.
///
/// Saved progress must never vanish silently: models decode leniently (a missing field takes its
/// default), and data that still cannot be decoded is copied to `unreadableKey(for:)` before the
/// app starts fresh. An existing copy is never overwritten.
final class DailyStore {
    static let defaultKey = "com.fokuskerja.macos.state.v1"

    /// Where undecodable data is kept for recovery.
    static func unreadableKey(for key: String) -> String { key + ".unreadable" }

    private static let logger = Logger(subsystem: "com.fokuskerja.macos", category: "persistence")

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

    /// Loads saved state, applying the daily reset. Missing data yields fresh defaults; undecodable
    /// data is first copied to `unreadableKey(for:)`, then yields fresh defaults.
    func load() -> PersistedState {
        let fresh = PersistedState(session: SessionState(), gamification: GamificationState(lastActiveDate: now()))
        guard let data = defaults.data(forKey: key) else { return fresh }
        do {
            return applyingDailyReset(try decoder.decode(PersistedState.self, from: data))
        } catch {
            // Keep the first copy: it is the data that was lost, and later failures are more likely
            // to be fallout from it than something worth more.
            let aside = Self.unreadableKey(for: key)
            if defaults.data(forKey: aside) == nil { defaults.set(data, forKey: aside) }
            Self.logger.error("Saved state is unreadable and was kept aside: \(String(describing: error), privacy: .public)")
            return fresh
        }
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
