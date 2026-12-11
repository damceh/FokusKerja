import Testing
@testable import FokusKerja

@Suite("Overtime XP drain and the level floor lock")
struct OvertimeDrainTests {
    private let engine = GamificationFixtures.engine

    @Test(arguments: [
        (0, 0), (3, 0), (4, 1), (59, 14), (60, 15), (61, 15), (120, 30), (300, 75), (3600, 900),
    ])
    func drainsFifteenXPPerMinute(overtimeSeconds: Int, expected: Int) {
        #expect(engine.overtimeDrainXP(forOvertimeSeconds: overtimeSeconds) == expected)
    }

    @Test func negativeOvertimeDrainsNothing() {
        #expect(engine.overtimeDrainXP(forOvertimeSeconds: -90) == 0)
    }

    @Test func drainingReportsTheXPActuallyRemoved() {
        var state = GamificationFixtures.state(xp: 100)

        let removed = engine.drainXP(40, from: &state)

        #expect(removed == 40)
        #expect(state.totalXP == 60)
    }

    @Test func xpNeverGoesNegativeOnLevelOne() {
        var state = GamificationFixtures.state(xp: 10)

        let removed = engine.drainXP(150, from: &state)

        #expect(state.totalXP == 0)
        #expect(removed == 10)
    }

    /// XP at the start of each level: L2 = 500, L3 = 1500, L4 = 3000.
    @Test(arguments: [
        (2, 500, 650, 500),
        (2, 700, 10_000, 500),
        (3, 1600, 500, 1500),
        (3, 1500, 1, 1500),
        (4, 3100, 99_999, 3000),
    ])
    func drainStopsAtTheCurrentLevelFloor(level: Int, startXP: Int, drain: Int, expectedXP: Int) {
        var state = GamificationFixtures.state(xp: startXP, level: level)

        let removed = engine.drainXP(drain, from: &state)

        #expect(state.totalXP == expectedXP)
        #expect(state.currentLevel == level)
        #expect(removed == startXP - expectedXP)
    }

    @Test(arguments: [0, 1, 5, 20, 33, 34, 35, 60, 240])
    func minuteByMinuteOvertimeFollowsTheRateUntilTheFloor(minutes: Int) {
        var state = GamificationFixtures.state(xp: 1000, level: 2)
        let owed = engine.overtimeDrainXP(forOvertimeSeconds: minutes * 60)

        engine.drainXP(owed, from: &state)

        #expect(state.totalXP == max(500, 1000 - 15 * minutes))
        #expect(state.currentLevel == 2)
    }

    @Test(arguments: [0, -1, -500])
    func nonPositiveDrainChangesNothing(amount: Int) {
        var state = GamificationFixtures.state(xp: 300, level: 1)
        let before = state

        let removed = engine.drainXP(amount, from: &state)

        #expect(removed == 0)
        #expect(state == before)
    }

    @Test func overtimeNeverResetsTheStreak() {
        var state = GamificationFixtures.state(xp: 600, level: 2, streak: 6)

        engine.markOvertime(&state)
        engine.drainXP(engine.overtimeDrainXP(forOvertimeSeconds: 3600), from: &state)

        #expect(state.streakDays == 6)
        #expect(state.totalXP == 500)
        #expect(state.currentLevel == 2)
    }
}
