import Foundation
import Testing
@testable import FokusKerja

struct AgentPresentationTests {
    private func presentation(_ state: AgentState, kind: AgentKind = .omp) -> AgentPresentation {
        AgentPresentation(kind: kind, state: state)
    }

    @Test(arguments: [
        (AgentState.asleep, AgentBotPose.sleep, "Asleep"),
        (.working(sessions: 1), .workA, "Working"),
        (.waiting, .done, "Waiting for you"),
        (.stopped, .stopped, "Stopped"),
    ] as [(AgentState, AgentBotPose, String)])
    func everyStateHasAPoseAndText(state: AgentState, pose: AgentBotPose, text: String) {
        let view = presentation(state)
        #expect(view.pose(frame: 0, animates: true) == pose)
        #expect(view.stateText == text)
    }

    @Test func needsYouHasItsOwnStaticPoseAndSpokenLabel() {
        let blocked = presentation(.needsYou, kind: .claudeCode)
        #expect(blocked.stateText == "Needs you")
        #expect(blocked.accessibilityLabel == "Claude Code needs you")
        #expect(blocked.mood != presentation(.waiting, kind: .claudeCode).mood)
        #expect(blocked.isWorking == false)
        #expect(blocked.pose(frame: 0, animates: false) == .needsYou)
        #expect(blocked.pose(frame: 1, animates: true) == .needsYou)
    }

    @Test func severalWorkingSessionsAreCountedInTheText() {
        #expect(presentation(.working(sessions: 2)).stateText == "Working ×2")
        #expect(presentation(.working(sessions: 3)).stateText == "Working ×3")
        #expect(presentation(.working(sessions: 1)).stateText == "Working")
    }

    @Test func aWorkingBotAlternatesItsTwoFramesWhenItAnimates() {
        let working = presentation(.working(sessions: 1))
        #expect(working.pose(frame: 0, animates: true) == .workA)
        #expect(working.pose(frame: 1, animates: true) == .workB)
        #expect(working.pose(frame: 2, animates: true) == .workA)
    }

    @Test func aWorkingBotStaysOnItsFirstFrameWhenItDoesNotAnimate() {
        let working = presentation(.working(sessions: 1))
        #expect([0, 1, 2, 3].allSatisfy { working.pose(frame: $0, animates: false) == .workA })
    }

    @Test func otherMoodsIgnoreTheFrame() {
        for state in [AgentState.asleep, .waiting, .stopped] {
            let view = presentation(state)
            #expect(view.pose(frame: 0, animates: true) == view.pose(frame: 1, animates: true))
        }
    }

    @Test func theMoodIgnoresTheSessionCountSoOnlyARealChangeCrossfades() {
        #expect(presentation(.working(sessions: 1)).mood == presentation(.working(sessions: 3)).mood)
        #expect(presentation(.working(sessions: 1)).mood != presentation(.waiting).mood)
    }

    @Test func onlyAWorkingAgentIsWorking() {
        #expect(presentation(.working(sessions: 1)).isWorking)
        #expect([AgentState.asleep, .waiting, .stopped].allSatisfy { !presentation($0).isWorking })
    }

    @Test func eachStateHasASpokenLabelNamingTheAgent() {
        #expect(presentation(.asleep).accessibilityLabel == "omp is asleep")
        #expect(presentation(.working(sessions: 1)).accessibilityLabel == "omp is working")
        #expect(presentation(.working(sessions: 2)).accessibilityLabel == "omp is working in 2 sessions")
        #expect(presentation(.waiting, kind: .claudeCode).accessibilityLabel == "Claude Code is waiting for you")
        #expect(presentation(.stopped, kind: .claudeCode).accessibilityLabel == "Claude Code stopped")
    }
}
