import Testing
@testable import FokusKerja

@Suite("Clean streak multiplier")
struct StreakMultiplierTests {
    private let engine = GamificationFixtures.engine

    @Test(arguments: [
        (0, 1.0), (1, 1.1), (2, 1.2), (3, 1.3), (4, 1.4), (5, 1.5), (6, 1.5), (10, 1.5), (365, 1.5),
    ])
    func grows0point1PerDayAndStopsAt1point5(streakDays: Int, expected: Double) {
        let state = GamificationFixtures.state(streak: streakDays)
        #expect(GamificationFixtures.approximatelyEqual(state.cleanMultiplier, expected))
        #expect(GamificationFixtures.approximatelyEqual(state.streakMultiplier, expected))
    }

    @Test(arguments: [0, 1, 3, 5, 9])
    func overtimeVoidsTheBonusButKeepsTheStreak(streakDays: Int) {
        var state = GamificationFixtures.state(streak: streakDays)

        engine.markOvertime(&state)

        #expect(state.isCleanDay == false)
        #expect(GamificationFixtures.approximatelyEqual(state.cleanMultiplier, 1.0))
        #expect(state.streakDays == streakDays)
        // The streak's own multiplier is still reported, so the UI can show it struck through.
        #expect(GamificationFixtures.approximatelyEqual(state.streakMultiplier, min(1.5, 1.0 + 0.1 * Double(streakDays))))
    }

    /// A 25 minute session is 250 base XP.
    @Test(arguments: [(0, 250), (1, 275), (2, 300), (3, 325), (4, 350), (5, 375), (8, 375)])
    func multiplierScalesFocusXPOnACleanDay(streakDays: Int, expected: Int) {
        let state = GamificationFixtures.state(streak: streakDays)
        let xp = engine.focusXP(elapsedSeconds: 1500, plannedSeconds: 1500, gamification: state)
        #expect(xp == expected)
    }

    @Test(arguments: [0, 3, 8])
    func focusXPDropsToTheBaseRateOnceTheDayIsNotClean(streakDays: Int) {
        let state = GamificationFixtures.state(streak: streakDays, isClean: false)
        let xp = engine.focusXP(elapsedSeconds: 1500, plannedSeconds: 1500, gamification: state)
        #expect(xp == 250)
    }

    @Test func aNewDayRestoresTheBonus() {
        var state = GamificationFixtures.state(streak: 4, isClean: false)
        #expect(GamificationFixtures.approximatelyEqual(state.cleanMultiplier, 1.0))

        state.resetDailyFlags()

        #expect(state.isCleanDay == true)
        #expect(GamificationFixtures.approximatelyEqual(state.cleanMultiplier, 1.4))
    }
}
