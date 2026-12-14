import CoreGraphics
import Testing
@testable import FokusKerja

@MainActor
struct PillAgentBotsTests {
    private func bots(
        _ states: [AgentKind: AgentState],
        enabled: Set<AgentKind> = Set(AgentKind.allCases),
        overtime: Bool = false
    ) -> [AgentKind] {
        PillAgentBots.visibleBots(states: states, enabled: enabled, isOvertime: overtime).map(\.kind)
    }

    @Test func nothingIsDrawnWhenNoAgentIsEnabled() {
        let live: [AgentKind: AgentState] = [.omp: .working(sessions: 1), .claudeCode: .waiting]
        #expect(bots(live, enabled: []).isEmpty)
    }

    @Test func nothingIsDrawnWhenEveryAgentIsAsleep() {
        #expect(bots([.omp: .asleep, .claudeCode: .asleep]).isEmpty)
        #expect(bots([:]).isEmpty)
    }

    @Test func aSwitchedOffAgentIsNeverDrawnEvenIfItsStateIsLive() {
        let live: [AgentKind: AgentState] = [.omp: .working(sessions: 1), .claudeCode: .working(sessions: 1)]
        #expect(bots(live, enabled: [.claudeCode]) == [.claudeCode])
    }

    @Test func bothLiveAgentsAreDrawnInAgentOrder() {
        let live: [AgentKind: AgentState] = [.claudeCode: .waiting, .omp: .working(sessions: 2)]
        #expect(bots(live) == [.omp, .claudeCode])
    }

    @Test func aSleepingAgentLeavesRoomForTheOther() {
        #expect(bots([.omp: .asleep, .claudeCode: .stopped]) == [.claudeCode])
    }

    @Test func overtimeKeepsOnlyOneBot() {
        let live: [AgentKind: AgentState] = [.omp: .working(sessions: 1), .claudeCode: .working(sessions: 1)]
        #expect(bots(live, overtime: true) == [.omp])
    }

    @Test func overtimePrefersTheAgentThatIsWaitingForTheUser() {
        #expect(bots([.omp: .working(sessions: 1), .claudeCode: .waiting], overtime: true) == [.claudeCode])
        #expect(bots([.omp: .stopped, .claudeCode: .waiting], overtime: true) == [.claudeCode])
    }

    @Test func overtimePrefersWorkingOverStopped() {
        #expect(bots([.omp: .stopped, .claudeCode: .working(sessions: 1)], overtime: true) == [.claudeCode])
    }

    @Test func overtimeTiesGoToTheFirstAgent() {
        #expect(bots([.omp: .waiting, .claudeCode: .waiting], overtime: true) == [.omp])
        #expect(bots([.omp: .stopped, .claudeCode: .stopped], overtime: true) == [.omp])
    }

    @Test func overtimeWithNoLiveAgentDrawsNothing() {
        #expect(bots([.omp: .asleep], overtime: true).isEmpty)
    }

    @Test func aWorkingBotNeverLeavesItsFirstFrame() {
        let working = AgentPresentation(kind: .omp, state: .working(sessions: 3))
        #expect(PillAgentBots.pose(for: working) == .workA)
    }

    @Test func otherMoodsUseTheirOwnPoses() {
        #expect(PillAgentBots.pose(for: .init(kind: .omp, state: .waiting)) == .done)
        #expect(PillAgentBots.pose(for: .init(kind: .claudeCode, state: .stopped)) == .stopped)
    }

    @Test func twoBotsAndTheRingFitInTheSlotAndOneBotFitsBesideTheFocusButton() {
        let twoBots = 2 * PillAgentBot.size + Graphite.gapXS
        let ring: CGFloat = 16 + 4
        #expect(twoBots + ring <= PillTrailingSlot.width)
        #expect(PillAgentBot.size < PillTrailingSlot.width)
    }
}
