import Foundation
import Testing
@testable import FokusKerja

// MARK: - Policy

struct AgentNudgePolicyTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func nudges(
        _ policy: inout AgentNudgePolicy,
        kind: AgentKind = .claudeCode,
        old: AgentState = .working(sessions: 1),
        new: AgentState = .waiting,
        mode: TimerMode = .scrolling,
        active: Bool = true,
        at date: Date? = nil
    ) -> AgentNudgeReason? {
        policy.shouldNudge(kind: kind, old: old, new: new, mode: mode, hasActiveSession: active, now: date ?? now)
    }

    @Test(arguments: [TimerMode.scrolling, .coffee])
    func anAgentFinishingDuringAScrollingOrCoffeeSessionNudges(mode: TimerMode) {
        var policy = AgentNudgePolicy()
        #expect(nudges(&policy, mode: mode) == .finished)
    }

    @Test(arguments: [AgentState.working(sessions: 1), .waiting, .stopped, .asleep], [TimerMode.scrolling, .coffee])
    func enteringNeedsYouNudgesFromAnyOtherState(old: AgentState, mode: TimerMode) {
        var policy = AgentNudgePolicy()
        #expect(nudges(&policy, old: old, new: .needsYou, mode: mode) == .needsYou)
    }

    @Test(arguments: [TimerMode.focus, .shortBreak])
    func focusAndShortBreakNeverNudge(mode: TimerMode) {
        var policy = AgentNudgePolicy()
        #expect(nudges(&policy, mode: mode) == nil)
        #expect(nudges(&policy, new: .needsYou, mode: mode) == nil)
    }

    @Test func noActiveSessionNeverNudges() {
        var policy = AgentNudgePolicy()
        #expect(nudges(&policy, active: false) == nil)
        #expect(nudges(&policy, new: .needsYou, active: false) == nil)
    }

    @Test(arguments: [
        (AgentState.asleep, AgentState.waiting),
        (.waiting, .working(sessions: 1)),
        (.working(sessions: 1), .stopped),
        (.working(sessions: 1), .asleep),
        (.working(sessions: 2), .working(sessions: 1)),
        (.stopped, .waiting),
        (.waiting, .waiting),
        (.needsYou, .needsYou),
        (.needsYou, .waiting),
        (.needsYou, .working(sessions: 1)),
    ] as [(AgentState, AgentState)])
    func otherTransitionsStaySilent(old: AgentState, new: AgentState) {
        var policy = AgentNudgePolicy()
        #expect(nudges(&policy, old: old, new: new) == nil)
    }

    @Test func severalWorkingSessionsEndingTogetherStillNudgeOnce() {
        var policy = AgentNudgePolicy()
        #expect(nudges(&policy, old: .working(sessions: 3)) == .finished)
    }

    @Test func aSecondFinishWithinTheCooldownIsSuppressed() {
        var policy = AgentNudgePolicy()
        #expect(nudges(&policy, at: now) == .finished)
        #expect(nudges(&policy, at: now.addingTimeInterval(AgentNudgePolicy.cooldown - 1)) == nil)
    }

    @Test func aFinishAfterTheCooldownNudgesAgain() {
        var policy = AgentNudgePolicy()
        #expect(nudges(&policy, at: now) == .finished)
        #expect(nudges(&policy, at: now.addingTimeInterval(AgentNudgePolicy.cooldown)) == .finished)
    }

    @Test func aSuppressedFinishDoesNotExtendTheCooldown() {
        var policy = AgentNudgePolicy()
        #expect(nudges(&policy, at: now) == .finished)
        #expect(nudges(&policy, at: now.addingTimeInterval(40)) == nil)
        // 60 s after the first nudge, not after the suppressed attempt.
        #expect(nudges(&policy, at: now.addingTimeInterval(61)) == .finished)
    }

    @Test func eachAgentHasItsOwnCooldown() {
        var policy = AgentNudgePolicy()
        #expect(nudges(&policy, kind: .omp, at: now) == .finished)
        #expect(nudges(&policy, kind: .claudeCode, at: now.addingTimeInterval(1)) == .finished)
    }

    @Test func aFinishAndAPermissionRequestHaveIndependentCooldowns() {
        var policy = AgentNudgePolicy()
        #expect(nudges(&policy) == .finished)
        #expect(nudges(&policy, old: .waiting, new: .needsYou, at: now.addingTimeInterval(5)) == .needsYou)
        #expect(nudges(&policy, at: now.addingTimeInterval(60)) == .finished)
        #expect(nudges(&policy, new: .needsYou, at: now.addingTimeInterval(64)) == nil)
        #expect(nudges(&policy, new: .needsYou, at: now.addingTimeInterval(65)) == .needsYou)
    }

    @Test func aRefusedAttemptDuringFocusDoesNotStartACooldown() {
        var policy = AgentNudgePolicy()
        #expect(nudges(&policy, mode: .focus, at: now) == nil)
        #expect(nudges(&policy, new: .needsYou, mode: .focus, at: now) == nil)
        #expect(nudges(&policy, new: .needsYou, at: now.addingTimeInterval(1)) == .needsYou)
        #expect(nudges(&policy, at: now.addingTimeInterval(2)) == .finished)
    }
}

// MARK: - Nudger

@MainActor
struct AgentNudgerTests {
    let scratch = ScratchDefaults()
    let clock = FakeClock(Date(timeIntervalSince1970: 1_800_000_000))
    let feedback = RecordingFeedback()
    let model = AgentNudgeModel()
    let engine: TimerEngine
    let nudger: AgentNudger

    init() {
        let clock = clock
        let feedback = feedback
        let store = DailyStore(defaults: scratch.defaults, now: { clock.now })
        let engine = TimerEngine(store: store, feedback: feedback, clock: { clock.now })
        self.engine = engine
        nudger = AgentNudger(engine: engine, feedback: feedback, model: model, clock: { clock.now })
    }

    private func finish(_ kind: AgentKind = .omp) {
        nudger.handle(kind: kind, old: .working(sessions: 1), new: .waiting)
    }

    @Test func aFinishWhileScrollingPlaysOneNudge() {
        defer { scratch.cleanUp() }
        engine.switchMode(to: .scrolling)
        engine.start()
        feedback.reset()

        finish()

        #expect(feedback.events.count == 1)
        guard case .agentFinished(.omp)? = feedback.events.first else {
            Issue.record("expected agentFinished(.omp), got \(feedback.events)")
            return
        }
        #expect(model.pulse[.omp] == 1)
        #expect(model.pulse[.claudeCode] == nil)
    }

    @Test func aBlockedSessionNudgesOnceWithoutChangingTheTimerOrRewards() {
        defer { scratch.cleanUp() }
        engine.switchMode(to: .scrolling)
        engine.start()
        clock.now.addTimeInterval(120)
        engine.tick()
        feedback.reset()
        let session = engine.session
        let gamification = engine.gamification

        let working = AgentState.working(sessions: 1)
        let blocked = AgentStateReducer.reduce([], needsYouSessions: 1, now: clock.now)
        nudger.handle(kind: .claudeCode, old: working, new: blocked)
        nudger.handle(kind: .claudeCode, old: blocked, new: working)
        nudger.handle(kind: .claudeCode, old: working, new: blocked)

        #expect(feedback.events.count == 1)
        guard case .agentNeedsYou(.claudeCode)? = feedback.events.first else {
            Issue.record("Expected a Claude Code permission nudge, got \(feedback.events)")
            return
        }
        #expect(model.pulse == [.claudeCode: 1])
        #expect(engine.session == session)
        #expect(engine.gamification == gamification)
    }

    @Test func aFinishDuringCoffeeOvertimeNudges() {
        defer { scratch.cleanUp() }
        engine.switchMode(to: .coffee)
        engine.start()
        clock.now.addTimeInterval(TimeInterval(TimerMode.coffee.defaultDuration + 30))
        engine.tick()
        #expect(engine.isOvertime)
        feedback.reset()

        finish(.claudeCode)

        #expect(feedback.events.count == 1)
        #expect(model.pulse[.claudeCode] == 1)
    }

    @Test func aFinishDuringFocusIsSilent() {
        defer { scratch.cleanUp() }
        engine.start()
        feedback.reset()
        finish()
        #expect(feedback.events.isEmpty)
        #expect(model.pulse.isEmpty)
    }

    @Test func aFinishWithNoSessionIsSilent() {
        defer { scratch.cleanUp() }
        engine.switchMode(to: .scrolling)
        feedback.reset()
        finish()
        #expect(feedback.events.isEmpty)
    }

    @Test func aPausedSessionStillCountsAsActive() {
        defer { scratch.cleanUp() }
        engine.switchMode(to: .scrolling)
        engine.start()
        engine.pause()
        feedback.reset()
        finish()
        #expect(feedback.events.count == 1)
    }

    @Test func theCooldownSpansTheClockNotTheCallCount() {
        defer { scratch.cleanUp() }
        engine.switchMode(to: .scrolling)
        engine.start()
        feedback.reset()

        finish()
        clock.now.addTimeInterval(30)
        finish()
        #expect(feedback.events.count == 1)

        clock.now.addTimeInterval(31)
        finish()
        #expect(feedback.events.count == 2)
        #expect(model.pulse[.omp] == 2)
    }

    @Test func aNudgeChangesNothingAboutTheTimerXPOrTheScrollingPool() {
        defer { scratch.cleanUp() }
        engine.switchMode(to: .scrolling)
        engine.start()
        clock.now.addTimeInterval(120)
        engine.tick()
        let session = engine.session
        let gamification = engine.gamification

        finish()
        finish(.claudeCode)

        #expect(engine.session == session)
        #expect(engine.gamification == gamification)
    }
}

// MARK: - From session file to feedback

@MainActor
struct AgentNudgeEndToEndTests {
    let scratch = ScratchDefaults()
    let clock = FakeClock(Date())
    let feedback = RecordingFeedback()
    let model = AgentNudgeModel()

    private func write(_ line: String, to file: URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data((line + "\n").utf8).write(to: file)
        try FileManager.default.setAttributes([.modificationDate: clock.now], ofItemAtPath: file.path)
    }

    @Test func permissionRequestAndToolUseDriveOneNudgeAndReturnToWorking() async throws {
        defer { scratch.cleanUp() }
        let home = FileManager.default.temporaryDirectory.appending(path: "fk-hook-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: home) }
        let projects = home.appending(path: ".claude/projects")
        let events = home.appending(path: "Library/Application Support/FokusKerja/agent-events/claude")
        try write(#"{"type":"assistant","message":{"role":"assistant","stop_reason":"tool_use"}}"#,
                  to: projects.appending(path: "project/session-1.jsonl"))

        let store = DailyStore(defaults: scratch.defaults, now: { clock.now })
        let engine = TimerEngine(store: store, feedback: feedback, clock: { clock.now })
        engine.switchMode(to: .scrolling)
        engine.start()
        feedback.reset()

        let observer = AgentObserver(
            source: FileSystemSessionSource(root: { _ in projects }),
            hooks: FileSystemHookEventSource(root: events),
            clock: { clock.now },
            monitorsContinuously: false
        )
        let nudger = AgentNudger(engine: engine, feedback: feedback, model: model, clock: { clock.now })
        observer.onTransition = { kind, old, new in nudger.handle(kind: kind, old: old, new: new) }
        observer.setEnabled(.claudeCode, true)
        await observer.refresh()
        #expect(observer.states[.claudeCode] == .working(sessions: 1))
        #expect(feedback.events.isEmpty)

        try runClaudeHook(home: home, payload: #"{"session_id":"session-1","hook_event_name":"PermissionRequest"}"#)
        await observer.refresh()
        #expect(observer.states[.claudeCode] == .needsYou)
        #expect(feedback.events.count == 1)
        guard case .agentNeedsYou(.claudeCode)? = feedback.events.first else {
            Issue.record("Expected a permission nudge for Claude Code")
            return
        }
        #expect(model.pulse == [.claudeCode: 1])

        try runClaudeHook(home: home, payload: #"{"session_id":"session-1","hook_event_name":"PostToolUse"}"#)
        await observer.refresh()
        #expect(observer.states[.claudeCode] == .working(sessions: 1))
        #expect(feedback.events.count == 1)
        #expect(model.pulse == [.claudeCode: 1])
    }

    @Test func anOmpTurnEndingWhileScrollingNudgesOnceAndTheFirstReadDoesNot() async throws {
        defer { scratch.cleanUp() }
        let root = FileManager.default.temporaryDirectory.appending(path: "fk-nudge-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appending(path: "proj/session.jsonl")
        try write(#"{"type":"message","message":{"role":"assistant","stopReason":"toolUse"}}"#, to: file)

        let store = DailyStore(defaults: scratch.defaults, now: { clock.now })
        let engine = TimerEngine(store: store, feedback: feedback, clock: { clock.now })
        engine.switchMode(to: .scrolling)
        engine.start()
        feedback.reset()

        let observer = AgentObserver(
            source: FileSystemSessionSource(root: { _ in root }),
            hooks: StubHookEventSource(),
            clock: { clock.now },
            monitorsContinuously: false
        )
        let nudger = AgentNudger(engine: engine, feedback: feedback, model: model, clock: { clock.now })
        observer.onTransition = { kind, old, new in nudger.handle(kind: kind, old: old, new: new) }

        // Baseline: an agent already mid-turn when it is switched on is not news.
        observer.setEnabled(.omp, true)
        await observer.refresh()
        #expect(observer.states[.omp] == .working(sessions: 1))
        #expect(feedback.events.isEmpty)

        // The turn ends.
        clock.now.addTimeInterval(5)
        try write(#"{"type":"message","message":{"role":"assistant","stopReason":"stop"}}"#, to: file)
        await observer.refresh()
        await observer.refresh()

        #expect(observer.states[.omp] == .waiting)
        #expect(feedback.events.count == 1)
        #expect(model.pulse[.omp] == 1)
    }
}
