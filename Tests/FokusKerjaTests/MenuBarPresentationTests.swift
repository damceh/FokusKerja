import AppKit
import Testing
@testable import FokusKerja

@Suite("Menu bar glyph and countdown")
struct MenuBarGlyphStateTests {
    @Test(arguments: [
        (MenuBarGlyphState.idle, 0.75),
        (.active(progress: 0), 0),
        (.active(progress: 0.4), 0.4),
        (.paused(progress: 0.4), 0.4),
        (.active(progress: 1.7), 1),
        (.active(progress: -0.2), 0),
        (.overtime, 1),
    ])
    func arcFractionPerState(state: MenuBarGlyphState, expected: Double) {
        #expect(state.arcFraction == expected)
    }

    @Test(arguments: [MenuBarGlyphState.idle, .active(progress: 0.5), .paused(progress: 0.5), .overtime])
    func glyphIsAnEighteenPointTemplateImage(state: MenuBarGlyphState) {
        let image = FocusRingGlyph.image(for: state)
        #expect(image.isTemplate == true)
        #expect(image.size == NSSize(width: 18, height: 18))
    }
}

@MainActor
struct MenuBarPresentationTests {
    let scratch = ScratchDefaults()
    let clock = FakeClock()

    private func makeEngine() -> TimerEngine {
        let store = DailyStore(defaults: scratch.defaults, now: { clock.now })
        return TimerEngine(store: store, feedback: RecordingFeedback(), clock: { clock.now })
    }

    @Test func idleShowsTheBrandMarkAndNoCountdown() {
        defer { scratch.cleanUp() }
        let presentation = MenuBarPresentation(engine: makeEngine())

        #expect(presentation.glyph == .idle)
        #expect(presentation.title == nil)
        #expect(presentation.isPaused == false)
    }

    @Test func aRunningSessionFollowsProgressAndShowsTheCountdown() {
        defer { scratch.cleanUp() }
        let engine = makeEngine()
        engine.start()
        clock.now.addTimeInterval(6 * 60 + 42)
        engine.tick()

        let presentation = MenuBarPresentation(engine: engine)

        #expect(presentation.title == "18:18")
        guard case .active(let progress) = presentation.glyph else {
            Issue.record("expected .active, got \(presentation.glyph)")
            return
        }
        #expect(abs(progress - 402.0 / 1500.0) < 0.001)
    }

    @Test func pausingFreezesTheArcAndTheCountdown() throws {
        defer { scratch.cleanUp() }
        let engine = makeEngine()
        engine.start()
        clock.now.addTimeInterval(300)
        engine.tick()
        engine.pause()
        let paused = MenuBarPresentation(engine: engine)

        clock.now.addTimeInterval(120)
        engine.tick()
        let later = MenuBarPresentation(engine: engine)

        #expect(paused.isPaused == true)
        #expect(paused.title == "20:00")
        #expect(later == paused)
        guard case .paused = paused.glyph else {
            Issue.record("expected .paused, got \(paused.glyph)")
            return
        }
    }

    @Test(arguments: [TimerMode.coffee, .scrolling])
    func overtimeClosesTheRingAndCountsUp(mode: TimerMode) {
        defer { scratch.cleanUp() }
        let engine = makeEngine()
        engine.switchMode(to: mode)
        engine.start()
        clock.now.addTimeInterval(TimeInterval(mode.defaultDuration + 4 * 60 + 32))
        engine.tick()

        let presentation = MenuBarPresentation(engine: engine)

        #expect(presentation.glyph == .overtime)
        #expect(presentation.title == "+04:32")
        #expect(presentation.isPaused == false)
    }
}
