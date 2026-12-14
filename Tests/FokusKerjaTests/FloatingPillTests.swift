import AppKit
import Testing
@testable import FokusKerja

@MainActor
struct FloatingPanelControllerTests {
    let scratch = ScratchDefaults()
    let engine: TimerEngine

    init() {
        _ = NSApplication.shared
        let store = DailyStore(defaults: scratch.defaults)
        engine = TimerEngine(store: store, feedback: RecordingFeedback())
    }

    private func makeController(animates: Bool = false, onExpand: @escaping () -> Void = {}) -> FloatingPanelController {
        let agents = IdleAgents(defaults: scratch.defaults)
        return FloatingPanelController(
            engine: engine,
            agentObserver: agents.observer,
            agentSettings: agents.settings,
            agentNudges: agents.nudges,
            defaults: scratch.defaults,
            animates: animates,
            onExpand: onExpand
        )
    }

    // MARK: Without animation (the visibility logic itself)

    @Test func togglingShowsThenHidesThePanel() {
        defer { scratch.cleanUp() }
        let controller = makeController()
        #expect(controller.isPillVisible == false)
        #expect(controller.isPanelOnScreen == false)

        controller.toggle()
        #expect(controller.isPillVisible == true)
        #expect(controller.isPanelOnScreen == true)

        controller.toggle()
        #expect(controller.isPillVisible == false)
        #expect(controller.isPanelOnScreen == false)
    }

    @Test func expandHidesThePillAndAsksForThePopoverOnce() {
        defer { scratch.cleanUp() }
        var expandCount = 0
        let controller = makeController { expandCount += 1 }

        controller.setVisible(true)
        controller.expand()

        #expect(controller.isPillVisible == false)
        #expect(controller.isPanelOnScreen == false)
        #expect(expandCount == 1)
    }

    @Test func settingTheCurrentVisibilityAgainChangesNothing() {
        defer { scratch.cleanUp() }
        let controller = makeController()
        controller.setVisible(false)
        #expect(controller.isPanelOnScreen == false)

        controller.setVisible(true)
        controller.setVisible(true)
        #expect(controller.isPillVisible == true)
        #expect(controller.isPanelOnScreen == true)
    }

    // MARK: With the fade (the panel stays on screen until the fade-out ends)

    @Test(.timeLimit(.minutes(1)))
    func fadingInLeavesThePanelOnScreenAndFullyOpaque() async {
        defer { scratch.cleanUp() }
        let controller = makeController(animates: true)

        controller.setVisible(true)
        #expect(controller.isPillVisible == true)
        await controller.waitForTransition()

        #expect(controller.isPanelOnScreen == true)
    }

    @Test(.timeLimit(.minutes(1)))
    func fadingOutRemovesThePanelOnlyWhenTheFadeFinishes() async {
        defer { scratch.cleanUp() }
        let controller = makeController(animates: true)
        controller.setVisible(true)
        await controller.waitForTransition()

        controller.setVisible(false)
        #expect(controller.isPillVisible == false)
        #expect(controller.isPanelOnScreen == true)

        await controller.waitForTransition()
        #expect(controller.isPanelOnScreen == false)
    }

    @Test(.timeLimit(.minutes(1)))
    func hidingBeforeTheFadeInEndsStillEndsHidden() async {
        defer { scratch.cleanUp() }
        let controller = makeController(animates: true)

        controller.setVisible(true)
        controller.setVisible(false)
        await controller.waitForTransition()

        #expect(controller.isPillVisible == false)
        #expect(controller.isPanelOnScreen == false)
    }

    @Test(.timeLimit(.minutes(1)))
    func showingBeforeTheFadeOutEndsKeepsThePanelUp() async {
        defer { scratch.cleanUp() }
        let controller = makeController(animates: true)
        controller.setVisible(true)
        await controller.waitForTransition()

        controller.setVisible(false)
        controller.setVisible(true)
        await controller.waitForTransition()

        #expect(controller.isPillVisible == true)
        #expect(controller.isPanelOnScreen == true)
    }
}
