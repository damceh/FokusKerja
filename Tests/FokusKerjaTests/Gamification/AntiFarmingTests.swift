import Testing
@testable import FokusKerja

@Suite("Focus XP and the 80% anti-farming threshold")
struct AntiFarmingTests {
    private let engine = GamificationFixtures.engine

    /// (planned seconds, elapsed seconds, expected XP) with a clean day and no streak.
    @Test(arguments: [
        (1500, 0, 0),
        (1500, 600, 0),
        (1500, 1199, 0),
        (1500, 1200, 200),
        (1500, 1259, 200),
        (1500, 1260, 210),
        (1500, 1500, 250),
        (300, 239, 0),
        (300, 240, 40),
        (300, 300, 50),
        (3600, 2879, 0),
        (3600, 2880, 480),
        (3600, 3600, 600),
    ])
    func xpFollowsTheThreshold(planned: Int, elapsed: Int, expected: Int) {
        let xp = engine.focusXP(elapsedSeconds: elapsed, plannedSeconds: planned, gamification: GamificationFixtures.state())
        #expect(xp == expected)
    }

    /// Exactly 80% must count, one second less must not, whatever the planned length is
    /// (guards against floating point rounding in the comparison).
    @Test(arguments: [300, 600, 900, 1200, 1500, 1800, 2700, 3000, 3600, 4500, 5400, 7200])
    func exactlyEightyPercentEarnsFullXPAndOneSecondLessEarnsNone(planned: Int) {
        let threshold = planned * 4 / 5
        let state = GamificationFixtures.state()

        let atThreshold = engine.focusXP(elapsedSeconds: threshold, plannedSeconds: planned, gamification: state)
        let justBelow = engine.focusXP(elapsedSeconds: threshold - 1, plannedSeconds: planned, gamification: state)

        #expect(atThreshold == (threshold / 60) * 10)
        #expect(atThreshold > 0)
        #expect(justBelow == 0)
    }

    @Test func elapsedTimePastThePlanIsCappedAtThePlan() {
        let xp = engine.focusXP(elapsedSeconds: 1800, plannedSeconds: 1500, gamification: GamificationFixtures.state())
        #expect(xp == 250)
    }

    @Test(arguments: [(0, 600), (-1, -1), (1500, -30)])
    func degenerateInputsEarnNothing(planned: Int, elapsed: Int) {
        let xp = engine.focusXP(elapsedSeconds: elapsed, plannedSeconds: planned, gamification: GamificationFixtures.state())
        #expect(xp == 0)
    }

    @Test func awardingBelowTheThresholdLeavesTheStateUntouched() {
        var state = GamificationFixtures.state(xp: 400, level: 1, streak: 3)
        let before = state

        let awarded = engine.awardFocusXP(elapsedSeconds: 1199, plannedSeconds: 1500, to: &state)

        #expect(awarded == 0)
        #expect(state == before)
    }

    @Test func awardingAtTheThresholdAddsXPAndCanLevelUp() {
        var state = GamificationFixtures.state(xp: 400, level: 1)

        let awarded = engine.awardFocusXP(elapsedSeconds: 1500, plannedSeconds: 1500, to: &state)

        #expect(awarded == 250)
        #expect(state.totalXP == 650)
        #expect(state.currentLevel == 2)
    }
}
