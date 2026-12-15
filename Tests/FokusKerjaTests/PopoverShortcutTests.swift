import AppKit
import Testing
@testable import FokusKerja

struct PopoverShortcutMappingTests {
    private let space: UInt16 = 49
    private let returnKey: UInt16 = 36
    private let keypadEnter: UInt16 = 76
    private let p: UInt16 = 35

    @Test func spaceAloneStartsOrPauses() {
        #expect(PopoverShortcut(keyCode: space, modifiers: [], isEditingText: false) == .startPause)
    }

    @Test func spaceIsLeftToTheTextFieldWhileTheUserIsTyping() {
        #expect(PopoverShortcut(keyCode: space, modifiers: [], isEditingText: true) == nil)
    }

    @Test(arguments: [NSEvent.ModifierFlags.command, .option, .control, .shift])
    func spaceWithAnyModifierIsNotOurs(modifier: NSEvent.ModifierFlags) {
        #expect(PopoverShortcut(keyCode: space, modifiers: modifier, isEditingText: false) == nil)
    }

    @Test func capsLockDoesNotStopSpace() {
        #expect(PopoverShortcut(keyCode: space, modifiers: .capsLock, isEditingText: false) == .startPause)
    }

    @Test(arguments: [UInt16(36), UInt16(76)])
    func commandReturnIsBackToFocusOnBothReturnKeys(keyCode: UInt16) {
        #expect(PopoverShortcut(keyCode: keyCode, modifiers: .command, isEditingText: false) == .backToFocus)
        #expect(PopoverShortcut(keyCode: keyCode, modifiers: .command, isEditingText: true) == .backToFocus)
    }

    @Test func plainReturnIsNotOurs() {
        #expect(PopoverShortcut(keyCode: returnKey, modifiers: [], isEditingText: false) == nil)
        #expect(PopoverShortcut(keyCode: returnKey, modifiers: [], isEditingText: true) == nil)
    }

    @Test func commandPTogglesThePillEvenWhileTyping() {
        #expect(PopoverShortcut(keyCode: p, modifiers: .command, isEditingText: false) == .togglePill)
        #expect(PopoverShortcut(keyCode: p, modifiers: .command, isEditingText: true) == .togglePill)
    }

    @Test(arguments: [NSEvent.ModifierFlags([.command, .shift]), [.command, .option], [.command, .control], []])
    func commandPNeedsExactlyCommand(modifiers: NSEvent.ModifierFlags) {
        #expect(PopoverShortcut(keyCode: p, modifiers: modifiers, isEditingText: false) == nil)
    }

    @Test func aMouseEventIsIgnoredWithoutReadingItsKeyCode() throws {
        // `NSEvent.keyCode` raises for a non-key event, and AppKit then drops the event for good.
        let click = try #require(NSEvent.mouseEvent(
            with: .leftMouseDown, location: .zero, modifierFlags: [], timestamp: 0,
            windowNumber: 0, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
        ))

        #expect(PopoverShortcut(event: click, isEditingText: false) == nil)
    }

    @Test func otherKeysAreNotOurs() {
        #expect(PopoverShortcut(keyCode: 0, modifiers: [], isEditingText: false) == nil)
        #expect(PopoverShortcut(keyCode: 0, modifiers: .command, isEditingText: false) == nil)
    }
}

@MainActor
struct PopoverShortcutActionTests {
    private struct Setup {
        let engine: TimerEngine
        let scratch: ScratchDefaults
        let clock: FakeClock
        let pillToggles = LockedBox(0)
    }

    private func make() -> Setup {
        let scratch = ScratchDefaults()
        let clock = FakeClock(.now)
        let store = DailyStore(defaults: scratch.defaults, now: { clock.now })
        let engine = TimerEngine(store: store, feedback: RecordingFeedback(), clock: { clock.now })
        return Setup(engine: engine, scratch: scratch, clock: clock)
    }

    private func perform(_ shortcut: PopoverShortcut, _ s: Setup) -> Bool {
        shortcut.perform(on: s.engine, togglePill: { s.pillToggles.mutate { $0 += 1 } })
    }

    @Test func spaceStartsPausesAndResumes() {
        let s = make()
        defer { s.scratch.cleanUp() }

        #expect(perform(.startPause, s))
        #expect(s.engine.isRunning)

        #expect(perform(.startPause, s))
        #expect(s.engine.isPaused)

        #expect(perform(.startPause, s))
        #expect(s.engine.isRunning)
    }

    @Test func spaceDoesNothingInOvertimeButIsStillConsumed() {
        let s = make()
        defer { s.scratch.cleanUp() }
        s.engine.switchMode(to: .coffee)
        s.engine.start()
        s.clock.now.addTimeInterval(Double(TimerMode.coffee.defaultDuration) + 30)
        s.engine.tick()
        #expect(s.engine.isOvertime)

        #expect(perform(.startPause, s))

        #expect(s.engine.isOvertime)
    }

    @Test func backToFocusWorksOnlyInOvertime() {
        let s = make()
        defer { s.scratch.cleanUp() }
        s.engine.switchMode(to: .coffee)

        #expect(perform(.backToFocus, s))   // consumed, nothing to do
        #expect(s.engine.activeMode == .coffee)

        s.engine.start()
        s.clock.now.addTimeInterval(Double(TimerMode.coffee.defaultDuration) + 30)
        s.engine.tick()
        #expect(perform(.backToFocus, s))
        #expect(s.engine.isOvertime == false)
        #expect(s.engine.activeMode == .focus)
    }

    @Test func commandPTogglesThePill() {
        let s = make()
        defer { s.scratch.cleanUp() }

        #expect(perform(.togglePill, s))

        #expect(s.pillToggles.value == 1)
    }
}
