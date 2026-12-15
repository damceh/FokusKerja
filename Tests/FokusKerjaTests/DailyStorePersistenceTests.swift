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
}
