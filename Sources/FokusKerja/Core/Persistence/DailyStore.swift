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
/// app starts fresh. The first copy is never overwritten; a later, different failure goes to a
/// second slot (`latestUnreadableKey(for:)`) that always holds the newest one.
final class DailyStore {
    static let defaultKey = "com.fokuskerja.macos.state.v1"

    /// Where the first undecodable data is kept for recovery. Never overwritten.
    static func unreadableKey(for key: String) -> String { key + ".unreadable" }

    /// Where the newest undecodable data is kept when it differs from the first copy.
    static func latestUnreadableKey(for key: String) -> String { unreadableKey(for: key) + ".latest" }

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
            Self.keepAside(data, error: error, defaults: defaults, key: key)
            return fresh
        }
    }

    /// Copies undecodable `data` aside. The first copy is the data that was lost, so it is never
    /// overwritten; a different later failure is kept in a second slot so it is not lost either.
    private static func keepAside(_ data: Data, error: any Error, defaults: UserDefaults, key: String) {
        let first = unreadableKey(for: key)
        let latest = latestUnreadableKey(for: key)
        let reason = String(describing: error)
        switch defaults.data(forKey: first) {
        case nil:
            defaults.set(data, forKey: first)
            logger.error("Saved state is unreadable and was kept aside: \(reason, privacy: .public)")
        case data:
            // The same data fails again on every launch until something is saved over it.
            logger.error("Saved state is still unreadable; the copy kept earlier is identical: \(reason, privacy: .public)")
        default:
            defaults.set(data, forKey: latest)
            logger.error("Saved state is unreadable again; kept as the latest copy next to the first: \(reason, privacy: .public)")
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
