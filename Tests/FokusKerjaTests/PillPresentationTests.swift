import Foundation
import Testing
@testable import FokusKerja

@MainActor
struct PillPresentationTests {
    let scratch = ScratchDefaults()
    let clock = FakeClock()
    let feedback = RecordingFeedback()

    private func makeEngine() -> TimerEngine {
        let store = DailyStore(defaults: scratch.defaults, now: { clock.now })
        return TimerEngine(store: store, feedback: feedback, clock: { clock.now })
    }

    @Test func runningFocusShowsCountdownAndMultiplier() {
        defer { scratch.cleanUp() }
        let engine = makeEngine()
        engine.start()
        clock.now.addTimeInterval(6 * 60 + 42)
        engine.tick()

        let pill = PillPresentation(engine: engine)
        #expect(pill.timerText == "18:18")
        #expect(pill.subtitle == "Focus • \(TimeFormat.multiplier(1.0))")
        #expect(pill.isOvertime == false)
    }

    @Test(arguments: [TimerMode.coffee, .scrolling])
    func overtimeShowsCountUpAndDrainRate(mode: TimerMode) {
        defer { scratch.cleanUp() }
        let engine = makeEngine()
        engine.switchMode(to: mode)
        engine.start()
        clock.now.addTimeInterval(TimeInterval(mode.defaultDuration + 4 * 60 + 32))
        engine.tick()

        let pill = PillPresentation(engine: engine)
        #expect(engine.isOvertime == true)
        #expect(pill.isOvertime == true)
        #expect(pill.timerText == "+04:32")
        #expect(pill.subtitle == "-15 XP/m • Overtime")
    }

    @Test func returningToFocusLeavesOvertimeAndRestoresTheNormalReadout() {
        defer { scratch.cleanUp() }
        let engine = makeEngine()
        engine.switchMode(to: .coffee)
        engine.start()
        clock.now.addTimeInterval(TimeInterval(TimerMode.coffee.defaultDuration + 10))
        engine.tick()
        #expect(PillPresentation(engine: engine).isOvertime == true)

        engine.returnToFocus()

        let pill = PillPresentation(engine: engine)
        #expect(pill.isOvertime == false)
        #expect(pill.timerText == "25:00")
        // Overtime earlier today voided the clean-day bonus, which the pill must keep showing.
        #expect(pill.subtitle == "Focus • \(TimeFormat.multiplier(1.0))")
    }
}
