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

    @Test func togglingShowsThenHidesThePanel() {
        defer { scratch.cleanUp() }
        let controller = FloatingPanelController(engine: engine, defaults: scratch.defaults)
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
        let controller = FloatingPanelController(engine: engine, defaults: scratch.defaults) { expandCount += 1 }

        controller.setVisible(true)
        controller.expand()

        #expect(controller.isPillVisible == false)
        #expect(controller.isPanelOnScreen == false)
        #expect(expandCount == 1)
    }

    @Test func settingTheCurrentVisibilityAgainChangesNothing() {
        defer { scratch.cleanUp() }
        let controller = FloatingPanelController(engine: engine, defaults: scratch.defaults)
        controller.setVisible(false)
        #expect(controller.isPanelOnScreen == false)

        controller.setVisible(true)
        controller.setVisible(true)
        #expect(controller.isPillVisible == true)
        #expect(controller.isPanelOnScreen == true)
    }
}
