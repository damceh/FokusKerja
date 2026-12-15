import Foundation
import Testing
@testable import FokusKerja

/// Saved progress must survive app updates: a state written by an older build has to keep loading,
/// and data that cannot be read must be set aside instead of silently replaced by a fresh state.
struct DailyStorePersistenceTests {
    /// 2026-05-13 12:26:40 UTC, as `JSONEncoder` writes dates (seconds since 2001-01-01).
    private static let savedAt = Date(timeIntervalSinceReferenceDate: 800_000_000)

    /// A state exactly as v0.2.0 wrote it. Frozen: never regenerate it from the current model.
    private static let v020JSON = """
    {
      "session": {
        "activeMode": "coffee", "plannedDurationSeconds": 600,
        "sessionStartDate": 799999400, "targetEndDate": 800000000, "pausedRemainingSeconds": 120.5,
        "isRunning": false, "isOvertime": true, "overtimeSeconds": 42, "isSnoozed": true,
        "overtimeDrainUnits": 3, "overtimeXPDrained": 45,
        "dailyFocusSeconds": 5400, "dailyFocusGoalSeconds": 14400, "scrollingRemainingSeconds": 700,
        "focusDurationSeconds": 3000, "shortBreakDurationSeconds": 240, "coffeeDurationSeconds": 600,
        "scrollingAllowanceSeconds": 1800, "currentTask": "Write the report"
      },
      "gamification": {
        "totalXP": 1234, "currentLevel": 2, "streakDays": 4, "isCleanDay": false,
        "lastActiveDate": 800000000, "lastStreakAwardDate": 799990000
      }
    }
    """

    private func makeStore(_ scratch: ScratchDefaults) -> DailyStore {
        DailyStore(defaults: scratch.defaults, now: { Self.savedAt })
    }

    @Test func aStateWrittenByV020StillLoads() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        scratch.defaults.set(Data(Self.v020JSON.utf8), forKey: DailyStore.defaultKey)

        let state = makeStore(scratch).load()

        #expect(state.gamification.totalXP == 1234)
        #expect(state.gamification.currentLevel == 2)
        #expect(state.gamification.streakDays == 4)
        #expect(state.gamification.isCleanDay == false)
        #expect(state.gamification.lastStreakAwardDate == Date(timeIntervalSinceReferenceDate: 799_990_000))
        #expect(state.session.activeMode == .coffee)
        #expect(state.session.isOvertime)
        #expect(state.session.overtimeSeconds == 42)
        #expect(state.session.pausedRemainingSeconds == 120.5)
        #expect(state.session.dailyFocusSeconds == 5400)
        #expect(state.session.currentTask == "Write the report")
    }

    @Test func fieldsMissingFromSavedDataFallBackToDefaultsInsteadOfWipingProgress() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let older = """
        {
          "session": { "focusDurationSeconds": 1800 },
          "gamification": { "totalXP": 900, "currentLevel": 2, "streakDays": 3, "lastActiveDate": 800000000 }
        }
        """
        scratch.defaults.set(Data(older.utf8), forKey: DailyStore.defaultKey)

        let state = makeStore(scratch).load()

        #expect(state.gamification.totalXP == 900)
        #expect(state.gamification.currentLevel == 2)
        #expect(state.gamification.streakDays == 3)
        #expect(state.gamification.isCleanDay)
        #expect(state.session.focusDurationSeconds == 1800)
        #expect(state.session.coffeeDurationSeconds == TimerMode.coffee.defaultDuration)
        #expect(state.session.dailyFocusGoalSeconds == SessionState.defaultDailyFocusGoalSeconds)
        #expect(state.session.isRunning == false)
    }

    @Test func dataThatCannotBeReadIsKeptAsideAndTheAppStartsFresh() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let garbage = Data(#"{"session": "from a newer build""#.utf8)
        scratch.defaults.set(garbage, forKey: DailyStore.defaultKey)

        let state = makeStore(scratch).load()

        #expect(state.gamification.totalXP == 0)
        #expect(state.gamification.currentLevel == 1)
        #expect(scratch.defaults.data(forKey: DailyStore.unreadableKey(for: DailyStore.defaultKey)) == garbage)
    }

    @Test func missingDataStartsFreshWithoutKeepingAnythingAside() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }

        let state = makeStore(scratch).load()

        #expect(state.gamification.totalXP == 0)
        #expect(scratch.defaults.data(forKey: DailyStore.unreadableKey(for: DailyStore.defaultKey)) == nil)
    }

    @Test func readableDataIsNeverCopiedAside() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        scratch.defaults.set(Data(Self.v020JSON.utf8), forKey: DailyStore.defaultKey)

        _ = makeStore(scratch).load()

        #expect(scratch.defaults.data(forKey: DailyStore.unreadableKey(for: DailyStore.defaultKey)) == nil)
    }

    @Test func aMissingLastActiveDateStillTriggersTheDailyReset() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let noDate = """
        {
          "session": { "dailyFocusSeconds": 5400, "scrollingRemainingSeconds": 100 },
          "gamification": { "totalXP": 900, "currentLevel": 2, "isCleanDay": false }
        }
        """
        scratch.defaults.set(Data(noDate.utf8), forKey: DailyStore.defaultKey)

        // The real clock: a missing date must not be mistaken for "active today".
        let state = DailyStore(defaults: scratch.defaults).load()

        #expect(state.session.dailyFocusSeconds == 0)
        #expect(state.session.scrollingRemainingSeconds == state.session.scrollingAllowanceSeconds)
        #expect(state.gamification.isCleanDay)
        #expect(state.gamification.totalXP == 900)
    }

    @Test func aNullFieldCountsAsCorruptDataNotAsMissing() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let corrupt = Data(
            #"{"session":{},"gamification":{"totalXP":null,"currentLevel":3,"lastActiveDate":800000000}}"#.utf8
        )
        scratch.defaults.set(corrupt, forKey: DailyStore.defaultKey)

        let state = makeStore(scratch).load()

        // Falling back to a default would keep level 3 and zero the XP; this must start fresh instead.
        #expect(state.gamification.currentLevel == 1)
        #expect(scratch.defaults.data(forKey: DailyStore.unreadableKey(for: DailyStore.defaultKey)) == corrupt)
    }

    @Test func aMissingScrollingBalanceRefillsToTheUsersAllowance() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let older = #"{"session":{"scrollingAllowanceSeconds":3600},"gamification":{"lastActiveDate":800000000}}"#
        scratch.defaults.set(Data(older.utf8), forKey: DailyStore.defaultKey)

        let state = makeStore(scratch).load()

        #expect(state.session.scrollingAllowanceSeconds == 3600)
        #expect(state.session.scrollingRemainingSeconds == 3600)
    }

    @Test func theFirstUnreadableCopyIsNeverOverwritten() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let store = makeStore(scratch)
        let first = Data(#"{"first": "#.utf8)
        let second = Data(#"{"second": "#.utf8)

        scratch.defaults.set(first, forKey: DailyStore.defaultKey)
        _ = store.load()
        scratch.defaults.set(second, forKey: DailyStore.defaultKey)
        _ = store.load()

        #expect(scratch.defaults.data(forKey: DailyStore.unreadableKey(for: DailyStore.defaultKey)) == first)
    }

    @Test func aLaterUnreadableStateIsKeptInASecondSlot() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let store = makeStore(scratch)
        let first = Data(#"{"first": "#.utf8)
        let second = Data(#"{"second": "#.utf8)
        let third = Data(#"{"third": "#.utf8)
        let firstKey = DailyStore.unreadableKey(for: DailyStore.defaultKey)
        let latestKey = DailyStore.latestUnreadableKey(for: DailyStore.defaultKey)

        scratch.defaults.set(first, forKey: DailyStore.defaultKey)
        _ = store.load()
        scratch.defaults.set(second, forKey: DailyStore.defaultKey)
        _ = store.load()
        #expect(scratch.defaults.data(forKey: firstKey) == first)
        #expect(scratch.defaults.data(forKey: latestKey) == second)

        scratch.defaults.set(third, forKey: DailyStore.defaultKey)
        _ = store.load()
        #expect(scratch.defaults.data(forKey: firstKey) == first)
        #expect(scratch.defaults.data(forKey: latestKey) == third)
    }

    @Test func theSameUnreadableDataOnEveryLaunchIsKeptOnce() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let store = makeStore(scratch)
        let garbage = Data(#"{"broken": "#.utf8)

        scratch.defaults.set(garbage, forKey: DailyStore.defaultKey)
        _ = store.load()
        _ = store.load()

        #expect(scratch.defaults.data(forKey: DailyStore.unreadableKey(for: DailyStore.defaultKey)) == garbage)
        #expect(scratch.defaults.data(forKey: DailyStore.latestUnreadableKey(for: DailyStore.defaultKey)) == nil)
    }
}
