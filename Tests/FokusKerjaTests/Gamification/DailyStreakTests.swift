import Foundation
import Testing
@testable import FokusKerja

@Suite("Daily streak increment")
struct DailyStreakTests {
    private let engine = GamificationFixtures.engine

    private func session(focusSeconds: Int, goal: Int = 4 * 3600) -> SessionState {
        var session = SessionState()
        session.dailyFocusGoalSeconds = goal
        session.dailyFocusSeconds = focusSeconds
        return session
    }

    @Test(arguments: [
        (0, false), (3600, false), (14_399, false), (14_400, true), (14_401, true), (20_000, true),
    ])
    func advancesOnlyOnceTheDailyGoalIsReached(focusSeconds: Int, advances: Bool) {
        var state = GamificationFixtures.state(streak: 2)

        let result = engine.registerDailyGoal(
            for: session(focusSeconds: focusSeconds), in: &state, now: GamificationFixtures.date(day: 10)
        )

        #expect(result == advances)
        #expect(state.streakDays == (advances ? 3 : 2))
    }

    @Test func aCustomGoalIsRespected() {
        var state = GamificationFixtures.state()
        let now = GamificationFixtures.date(day: 10)

        #expect(engine.registerDailyGoal(for: session(focusSeconds: 3599, goal: 3600), in: &state, now: now) == false)
        #expect(engine.registerDailyGoal(for: session(focusSeconds: 3600, goal: 3600), in: &state, now: now) == true)
        #expect(state.streakDays == 1)
    }

    @Test func doesNotAdvanceTwiceOnTheSameCalendarDay() {
        var state = GamificationFixtures.state(streak: 4)
        let reached = session(focusSeconds: 5 * 3600)

        let first = engine.registerDailyGoal(for: reached, in: &state, now: GamificationFixtures.date(day: 10, hour: 9))
        let second = engine.registerDailyGoal(for: reached, in: &state, now: GamificationFixtures.date(day: 10, hour: 9, minute: 30))
        let late = engine.registerDailyGoal(for: reached, in: &state, now: GamificationFixtures.date(day: 10, hour: 23, minute: 59, second: 59))

        #expect(first == true)
        #expect(second == false)
        #expect(late == false)
        #expect(state.streakDays == 5)
    }

    @Test func advancesAgainOnTheNextCalendarDay() {
        var state = GamificationFixtures.state()
        let reached = session(focusSeconds: 4 * 3600)

        engine.registerDailyGoal(for: reached, in: &state, now: GamificationFixtures.date(day: 10))
        engine.registerDailyGoal(for: reached, in: &state, now: GamificationFixtures.date(day: 11))
        engine.registerDailyGoal(for: reached, in: &state, now: GamificationFixtures.date(day: 11, hour: 20))
        engine.registerDailyGoal(for: reached, in: &state, now: GamificationFixtures.date(day: 12))

        #expect(state.streakDays == 3)
    }

    @Test func midnightSeparatesTwoSecondsApartIntoTwoDays() {
        var state = GamificationFixtures.state()
        let reached = session(focusSeconds: 4 * 3600)

        engine.registerDailyGoal(for: reached, in: &state, now: GamificationFixtures.date(day: 10, hour: 23, minute: 59, second: 59))
        engine.registerDailyGoal(for: reached, in: &state, now: GamificationFixtures.date(day: 11, hour: 0, minute: 0, second: 1))

        #expect(state.streakDays == 2)
    }

    @Test func recordsTheDayTheStreakLastAdvanced() {
        var state = GamificationFixtures.state()
        let now = GamificationFixtures.date(day: 10, hour: 15)

        engine.registerDailyGoal(for: session(focusSeconds: 4 * 3600), in: &state, now: now)

        #expect(state.lastStreakAwardDate == now)
    }

    @Test func missingTheGoalNeverTouchesTheAwardDate() {
        var state = GamificationFixtures.state(streak: 2)

        engine.registerDailyGoal(for: session(focusSeconds: 100), in: &state, now: GamificationFixtures.date(day: 10))

        #expect(state.lastStreakAwardDate == nil)
        #expect(state.streakDays == 2)
    }
}
