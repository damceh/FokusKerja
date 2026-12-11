import Testing
@testable import FokusKerja

@Suite("Progressive level curve")
struct LevelCurveTests {
    private let engine = GamificationFixtures.engine

    @Test(arguments: [1, 2, 3, 4, 5, 10])
    func levelCostIsFiveHundredTimesTheLevel(level: Int) {
        #expect(GamificationState.xpRequiredForNextLevel(level) == 500 * level)
    }

    @Test(arguments: Array(1...25))
    func eachLevelFloorIsTheSumOfEveryEarlierLevelCost(level: Int) {
        let expected = (1..<level).reduce(0) { $0 + 500 * $1 }
        #expect(GamificationState.levelFloorXP(level) == expected)
        #expect(GamificationState.levelFloorXP(level + 1) - GamificationState.levelFloorXP(level)
                == GamificationState.xpRequiredForNextLevel(level))
    }

    /// (starting level, starting XP, XP gained, expected level, expected total XP)
    @Test(arguments: [
        (1, 0, 499, 1, 499),
        (1, 0, 500, 2, 500),
        (1, 400, 100, 2, 500),
        (2, 500, 999, 2, 1499),
        (2, 500, 1000, 3, 1500),
        (3, 1500, 1500, 4, 3000),
        // One award spanning several thresholds.
        (1, 0, 1500, 3, 1500),
        (1, 0, 3200, 4, 3200),
        (1, 450, 4600, 5, 5050),
        (2, 500, 2500, 4, 3000),
        (1, 0, 12_000, 7, 12_000),
    ])
    func awardsRaiseTheLevelAcrossAsManyThresholdsAsTheyCover(
        level: Int, startXP: Int, gained: Int, expectedLevel: Int, expectedXP: Int
    ) {
        var state = GamificationFixtures.state(xp: startXP, level: level)

        engine.addXP(gained, to: &state)

        #expect(state.currentLevel == expectedLevel)
        #expect(state.totalXP == expectedXP)
        #expect(state.totalXP >= GamificationState.levelFloorXP(state.currentLevel))
        #expect(state.totalXP < GamificationState.levelFloorXP(state.currentLevel + 1))
    }

    @Test func aHugeFocusAwardLevelsUpMoreThanOnce() {
        var state = GamificationFixtures.state(xp: 0, level: 1, streak: 5)

        // 4 hours at 10 XP/min with the 1.5x streak cap is 3600 XP: level 1 -> 4.
        let awarded = engine.awardFocusXP(elapsedSeconds: 4 * 3600, plannedSeconds: 4 * 3600, to: &state)

        #expect(awarded == 3600)
        #expect(state.currentLevel == 4)
        #expect(state.xpIntoLevel == 600)
    }

    @Test func xpIntoLevelCountsFromTheCurrentFloor() {
        let state = GamificationFixtures.state(xp: 1700, level: 3)
        #expect(state.xpIntoLevel == 200)
    }

    @Test func drainingNeverLowersTheLevelEvenAfterALevelUp() {
        var state = GamificationFixtures.state(xp: 400, level: 1)
        engine.addXP(150, to: &state)
        #expect(state.currentLevel == 2)

        engine.drainXP(10_000, from: &state)

        #expect(state.currentLevel == 2)
        #expect(state.totalXP == 500)
    }
}
