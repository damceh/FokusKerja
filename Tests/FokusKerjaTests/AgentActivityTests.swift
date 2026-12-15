import Foundation
import Testing
@testable import FokusKerja

// MARK: - Fixtures (entry structure only; no real conversation text)

private enum Fixture {
    static func line(_ json: String) -> String { json }

    static func omp(role: String, stopReason: String? = nil) -> String {
        let stop = stopReason.map { #","stopReason":"\#($0)""# } ?? ""
        return #"{"type":"message","message":{"role":"\#(role)"\#(stop)}}"#
    }

    static let ompToolStart = #"{"type":"custom","customType":"tool_execution_start"}"#
    static let ompUsage = #"{"type":"model_usage"}"#

    static func claude(type: String, stopReason: String? = nil, sidechain: Bool = false) -> String {
        let stop = stopReason.map { #","stop_reason":"\#($0)""# } ?? #","stop_reason":null"#
        let side = sidechain ? #","isSidechain":true"# : ""
        return #"{"type":"\#(type)"\#(side),"message":{"role":"\#(type)"\#(stop)}}"#
    }

    static func claudeMeta(_ type: String) -> String { #"{"type":"\#(type)"}"# }

    static func claudeUser(_ content: String) -> String {
        #"{"type":"user","message":{"role":"user","content":"\#(content)"}}"#
    }

    static let claudeToolResult = #"{"type":"user","message":{"role":"user","content":[{"type":"tool_result"}]}}"#
    static let claudeClear = claudeUser("<command-name>/clear</command-name>")
    static let claudeCaveat = claudeUser("<local-command-caveat>x</local-command-caveat>")

    static func data(_ lines: [String]) -> Data {
        Data((lines.joined(separator: "\n") + "\n").utf8)
    }
}

// MARK: - Classification

struct TailClassifierTests {
    private func omp(_ lines: [String], mid: Bool = false) -> AgentActivity? {
        TailClassifier.classify(Fixture.data(lines), as: .omp, startedMidFile: mid)
    }

    private func claude(_ lines: [String], mid: Bool = false) -> AgentActivity? {
        TailClassifier.classify(Fixture.data(lines), as: .claudeCode, startedMidFile: mid)
    }

    @Test(arguments: [
        ("assistant", "toolUse", AgentActivity.working),
        ("assistant", "stop", .finished),
        ("assistant", "error", .stopped),
        ("assistant", "aborted", .stopped),
        ("assistant", "somethingNew", .working),
        ("toolResult", nil, .working),
        ("user", nil, .working),
    ] as [(String, String?, AgentActivity)])
    func ompLastMessageDecidesTheActivity(role: String, stop: String?, expected: AgentActivity) {
        #expect(omp([Fixture.omp(role: role, stopReason: stop)]) == expected)
    }

    @Test func ompAssistantWithoutAStopReasonIsStillWorking() {
        #expect(omp([Fixture.omp(role: "assistant")]) == .working)
    }

    @Test func ompSkipsEntriesThatAreNotMessages() {
        let lines = [
            Fixture.omp(role: "assistant", stopReason: "stop"),
            Fixture.ompToolStart,
            Fixture.ompUsage,
            Fixture.omp(role: "developer"),
            Fixture.omp(role: "fileMention"),
        ]
        #expect(omp(lines) == .finished)
    }

    @Test func ompLastMessageWinsOverEarlierOnes() {
        let lines = [Fixture.omp(role: "assistant", stopReason: "stop"), Fixture.omp(role: "user")]
        #expect(omp(lines) == .working)
    }

    @Test(arguments: [
        ("assistant", "tool_use", AgentActivity.working),
        ("assistant", "end_turn", .finished),
        ("assistant", "stop_sequence", .finished),
        ("assistant", "max_tokens", .stopped),
        ("assistant", "refusal", .stopped),
        ("assistant", "somethingNew", .working),
        ("user", nil, .working),
    ] as [(String, String?, AgentActivity)])
    func claudeLastMessageDecidesTheActivity(type: String, stop: String?, expected: AgentActivity) {
        #expect(claude([Fixture.claude(type: type, stopReason: stop)]) == expected)
    }

    @Test func claudeAssistantWithANullStopReasonIsStillStreaming() {
        #expect(claude([Fixture.claude(type: "assistant")]) == .working)
    }

    @Test func claudeSkipsTrailingMetadataAfterTheLastMessage() {
        let lines = [
            Fixture.claude(type: "assistant", stopReason: "end_turn"),
            Fixture.claudeMeta("last-prompt"),
            Fixture.claudeMeta("session-owner"),
            Fixture.claudeMeta("cost-state"),
            Fixture.claudeMeta("data-flow-records"),
        ]
        #expect(claude(lines) == .finished)
    }

    @Test func claudeIgnoresSubagentTraffic() {
        let lines = [
            Fixture.claude(type: "assistant", stopReason: "end_turn"),
            Fixture.claude(type: "assistant", stopReason: "tool_use", sidechain: true),
            Fixture.claude(type: "user", sidechain: true),
        ]
        #expect(claude(lines) == .finished)
    }

    @Test(arguments: [
        "<command-name>/clear</command-name>",
        "<local-command-caveat>x</local-command-caveat>",
        "<local-command-stdout>x</local-command-stdout>",
    ])
    func claudeLocalCommandsAreNotATurn(content: String) {
        let command = Fixture.claudeUser(content)
        #expect(claude([command]) == nil)
        #expect(claude([Fixture.claude(type: "assistant", stopReason: "end_turn"), command]) == .finished)
        #expect(claude([Fixture.claude(type: "assistant", stopReason: "tool_use"), command]) == .working)
    }

    @Test(arguments: [
        Fixture.claudeUser("<command-message>init</command-message>"),
        Fixture.claudeUser("a plain prompt"),
        Fixture.claudeToolResult,
    ])
    func claudePromptsAndToolResultsStartOrContinueATurn(entry: String) {
        #expect(claude([entry]) == .working)
        #expect(claude([Fixture.claude(type: "assistant", stopReason: "end_turn"), entry]) == .working)
    }

    @Test func aTailWithNoMessageIsUnknown() {
        #expect(omp([Fixture.ompToolStart, Fixture.ompUsage]) == nil)
        #expect(claude([Fixture.claudeMeta("last-prompt")]) == nil)
        #expect(omp([]) == nil)
    }

    @Test func aCutOffFirstLineIsIgnoredWhenTheTailStartedMidFile() {
        // The first line is the tail end of an older message; trusting it would misreport.
        let cut = #"ssage":{"role":"assistant","stopReason":"stop"}}"#
        let lines = [cut, Fixture.omp(role: "toolResult")]
        #expect(omp(lines, mid: true) == .working)
        #expect(omp([cut], mid: true) == nil)
    }

    @Test func aHalfWrittenLastLineFallsBackToTheMessageBeforeIt() {
        let data = Data((Fixture.omp(role: "assistant", stopReason: "stop") + "\n" + #"{"type":"message","mess"#).utf8)
        #expect(TailClassifier.classify(data, as: .omp, startedMidFile: false) == .finished)
    }

    /// The classifier returns an `AgentActivity`, a case with no payload, so message text cannot
    /// leave it. This pins that by feeding text that would be easy to leak.
    @Test func messageTextNeverSurvivesClassification() {
        let secret = "SECRET-SENTINEL-123"
        let line = #"{"type":"message","message":{"role":"assistant","stopReason":"stop","content":[{"type":"text","text":"\#(secret)"}]}}"#
        let result = TailClassifier.classify(Fixture.data([line]), as: .omp, startedMidFile: false)
        #expect(result == .finished)
        #expect(!String(describing: result).contains(secret))
    }
}

// MARK: - Reduction

struct AgentStateReducerTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func snapshot(_ activity: AgentActivity?, age: TimeInterval, path: String = UUID().uuidString) -> AgentSessionSnapshot {
        AgentSessionSnapshot(path: path, modified: now.addingTimeInterval(-age), activity: activity)
    }

    private func reduce(_ snapshots: [AgentSessionSnapshot]) -> AgentState {
        AgentStateReducer.reduce(snapshots, now: now)
    }

    @Test func noSessionsIsAsleep() {
        #expect(reduce([]) == .asleep)
    }

    @Test(arguments: [
        (AgentActivity.working, AgentState.working(sessions: 1)),
        (.finished, .waiting),
        (.stopped, .stopped),
    ] as [(AgentActivity, AgentState)])
    func aBlockedSessionOutranksPassiveActivity(activity: AgentActivity, passive: AgentState) {
        let snapshots = [snapshot(activity, age: 5)]
        #expect(AgentStateReducer.reduce(snapshots, needsYouSessions: 1, now: now) == .needsYou)
        #expect(AgentStateReducer.reduce(snapshots, needsYouSessions: 0, now: now) == passive)
    }

    @Test func blockedSessionsNeedNoTranscript() {
        #expect(AgentStateReducer.reduce([], needsYouSessions: 2, now: now) == .needsYou)
    }

    @Test func workingSessionsAreCounted() {
        #expect(reduce([snapshot(.working, age: 5), snapshot(.working, age: 60)]) == .working(sessions: 2))
    }

    @Test func workingBeatsFinished() {
        #expect(reduce([snapshot(.finished, age: 5), snapshot(.working, age: 100)]) == .working(sessions: 1))
    }

    @Test func aLiveFileWithAnUnreadableTailCountsAsWorking() {
        #expect(reduce([snapshot(nil, age: 5)]) == .working(sessions: 1))
    }

    @Test func anIdleSessionIsNotWorkingAndHidesNothing() {
        #expect(reduce([snapshot(.idle, age: 5)]) == .asleep)
        #expect(reduce([snapshot(.idle, age: 5), snapshot(.finished, age: 30)]) == .waiting)
    }

    @Test func finishedWithNothingWorkingIsWaiting() {
        #expect(reduce([snapshot(.finished, age: 30)]) == .waiting)
    }

    @Test func aStoppedSessionNewerThanEveryFinishedOneIsStopped() {
        #expect(reduce([snapshot(.finished, age: 200), snapshot(.stopped, age: 30)]) == .stopped)
    }

    @Test func aFinishedSessionNewerThanTheStoppedOneIsWaiting() {
        #expect(reduce([snapshot(.stopped, age: 200), snapshot(.finished, age: 30)]) == .waiting)
    }

    @Test func aLoneStoppedSessionIsStopped() {
        #expect(reduce([snapshot(.stopped, age: 30)]) == .stopped)
    }

    @Test func sessionsOlderThanTheLiveWindowAreIgnored() {
        let stale = AgentStateReducer.liveWindow + 1
        #expect(reduce([snapshot(.working, age: stale), snapshot(.finished, age: stale)]) == .asleep)
    }

    @Test func aStaleWorkingSessionDoesNotHideALiveFinishedOne() {
        let stale = AgentStateReducer.liveWindow + 1
        #expect(reduce([snapshot(.working, age: stale), snapshot(.finished, age: 20)]) == .waiting)
    }

    @Test func aSessionExactlyAtTheWindowEdgeIsNotLive() {
        #expect(reduce([snapshot(.working, age: AgentStateReducer.liveWindow)]) == .asleep)
    }
}

// MARK: - Observer

/// Serves session files from memory and records which kinds it was asked about.
private final class StubSessionSource: SessionFileSource, @unchecked Sendable {
    struct Entry { var modified: Date; var tail: Data; var startedMidFile: Bool }

    private let lock = NSLock()
    private var entries: [AgentKind: [String: Entry]] = [:]
    private var asked: Set<AgentKind> = []

    func set(_ kind: AgentKind, name: String = "a.jsonl", modified: Date, lines: [String], startedMidFile: Bool = false) {
        lock.withLock {
            entries[kind, default: [:]][name] = Entry(modified: modified, tail: Fixture.data(lines), startedMidFile: startedMidFile)
        }
    }

    private var gate: (entered: DispatchSemaphore, release: DispatchSemaphore)?

    func askedKinds() -> Set<AgentKind> { lock.withLock { asked } }

    /// Makes the next `recentSessionFiles` call block until `release` is signalled.
    func blockNextRead() -> (entered: DispatchSemaphore, release: DispatchSemaphore) {
        let pair = (entered: DispatchSemaphore(value: 0), release: DispatchSemaphore(value: 0))
        lock.withLock { gate = pair }
        return pair
    }

    func recentSessionFiles(for kind: AgentKind, modifiedAfter: Date) -> [(url: URL, modified: Date)] {
        let pending = lock.withLock {
            defer { gate = nil }
            return gate
        }
        pending?.entered.signal()
        _ = pending?.release.wait(timeout: .now() + 10)
        return lock.withLock {
            asked.insert(kind)
            return (entries[kind] ?? [:]).compactMap { name, entry in
                entry.modified > modifiedAfter ? (URL(fileURLWithPath: "/stub/\(kind.rawValue)/\(name)"), entry.modified) : nil
            }
        }
    }

    func tail(of url: URL, maxBytes: Int) -> (data: Data, startedMidFile: Bool)? {
        lock.withLock {
            let kind = AgentKind(rawValue: url.deletingLastPathComponent().lastPathComponent)
            guard let kind, let entry = entries[kind]?[url.lastPathComponent] else { return nil }
            return (entry.tail, entry.startedMidFile)
        }
    }
}

@MainActor
struct AgentObserverTests {
    private let clock = FakeClock(Date(timeIntervalSince1970: 1_800_000_000))
    private let source = StubSessionSource()
    private let hooks = StubHookEventSource()

    private func makeObserver() -> AgentObserver {
        AgentObserver(source: source, hooks: hooks, clock: { clock.now }, monitorsContinuously: false)
    }

    private let working = [Fixture.omp(role: "assistant", stopReason: "toolUse")]
    private let finished = [Fixture.omp(role: "assistant", stopReason: "stop")]

    @Test func everyAgentStartsAsleepAndNothingIsRead() async {
        let observer = makeObserver()
        await observer.refresh()
        #expect(AgentKind.allCases.allSatisfy { observer.states[$0] == .asleep })
        #expect(source.askedKinds().isEmpty)
        #expect(hooks.askedKinds.isEmpty)
        #expect(hooks.pruneDates.isEmpty)
    }

    @Test func enablingAnAgentPublishesItsState() async {
        source.set(.omp, modified: clock.now, lines: working)
        let observer = makeObserver()
        observer.setEnabled(.omp, true)
        await observer.refresh()
        #expect(observer.states[.omp] == .working(sessions: 1))
    }

    @Test(arguments: [
        (AgentKind.omp, [Fixture.ompToolStart, Fixture.ompUsage]),
        (.claudeCode, [Fixture.claudeMeta("last-prompt"), Fixture.claudeMeta("session-owner")]),
        (.claudeCode, [Fixture.claudeCaveat, Fixture.claudeClear]),
    ] as [(AgentKind, [String])])
    func aSessionWithoutATurnYetIsNotWorking(kind: AgentKind, lines: [String]) async {
        source.set(kind, modified: clock.now, lines: lines)
        let observer = makeObserver()
        observer.setEnabled(kind, true)
        await observer.refresh()
        #expect(observer.states[kind] == .asleep)
    }

    @Test func aLocalCommandAfterAFinishedTurnKeepsTheSessionFinished() async {
        let lines = [Fixture.claude(type: "assistant", stopReason: "end_turn"), Fixture.claudeCaveat, Fixture.claudeClear]
        source.set(.claudeCode, modified: clock.now, lines: lines)
        let observer = makeObserver()
        observer.setEnabled(.claudeCode, true)
        await observer.refresh()
        #expect(observer.states[.claudeCode] == .waiting)
    }

    @Test func aTailTooShortToShowAMessageStillCountsAsWorking() async {
        source.set(.omp, modified: clock.now, lines: [Fixture.ompUsage], startedMidFile: true)
        let observer = makeObserver()
        observer.setEnabled(.omp, true)
        await observer.refresh()
        #expect(observer.states[.omp] == .working(sessions: 1))
    }

    @Test func disablingOneAgentDuringAScanStillRefreshesTheOthers() async {
        source.set(.omp, modified: clock.now, lines: working)
        source.set(.claudeCode, modified: clock.now, lines: [Fixture.claude(type: "user")])
        let observer = AgentObserver(source: source, hooks: hooks, clock: { clock.now }, monitorsContinuously: true)
        observer.setEnabled(.omp, true)
        observer.setEnabled(.claudeCode, true)
        await eventually { observer.states[.omp] == .working(sessions: 1) && observer.states[.claudeCode] == .working(sessions: 1) }

        // The scan in flight is discarded when an Agent is switched off, so another must follow.
        source.set(.omp, modified: clock.now, lines: finished)
        let scan = source.blockNextRead()
        observer.requestRefresh()
        let entered = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            DispatchQueue.global().async {
                continuation.resume(returning: scan.entered.wait(timeout: .now() + 5) == .success)
            }
        }
        guard entered else {
            Issue.record("No scan reached the source, so the refresh could not be tested")
            scan.release.signal()
            return
        }
        observer.setEnabled(.claudeCode, false)
        scan.release.signal()
        await eventually { observer.states[.omp] == .waiting }
        #expect(observer.states[.claudeCode] == .asleep)
    }

    /// Polls until `condition` holds; records an issue after five seconds.
    private func eventually(_ condition: () -> Bool) async {
        let deadline = ContinuousClock.now + .seconds(5)
        while !condition() {
            guard ContinuousClock.now < deadline else {
                Issue.record("Timed out waiting for the observer to publish")
                return
            }
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    @Test func aDisabledAgentIsNeverReadAndStaysAsleep() async {
        source.set(.omp, modified: clock.now, lines: working)
        source.set(.claudeCode, modified: clock.now, lines: [Fixture.claude(type: "user")])
        let observer = makeObserver()
        observer.setEnabled(.omp, true)
        await observer.refresh()
        #expect(source.askedKinds() == [.omp])
        #expect(hooks.askedKinds.isEmpty)
        #expect(hooks.pruneDates.isEmpty)
        #expect(observer.states[.claudeCode] == .asleep)
    }

    @Test func aRequestBeatsWorkingUntilTheToolRunsAndOnlyTransitionsOnce() async {
        source.set(.claudeCode, modified: clock.now, lines: [Fixture.claude(type: "user")])
        let observer = makeObserver()
        var transitions: [AgentState] = []
        observer.onTransition = { _, _, new in transitions.append(new) }
        observer.setEnabled(.claudeCode, true)
        await observer.refresh()
        #expect(observer.states[.claudeCode] == .working(sessions: 1))

        hooks.set(.permissionRequest, at: clock.now)
        await observer.refresh()
        await observer.refresh()
        #expect(observer.states[.claudeCode] == .needsYou)
        #expect(transitions == [.needsYou])

        hooks.set(.postToolUse, at: clock.now)
        await observer.refresh()
        #expect(observer.states[.claudeCode] == .working(sessions: 1))
        #expect(transitions == [.needsYou, .working(sessions: 1)])
        #expect(hooks.askedKinds == [.claudeCode])
    }

    @Test func aRequestAtBaselineIsSilentAndExpiresWithoutATranscript() async {
        hooks.set(.elicitation, at: clock.now)
        let observer = makeObserver()
        var transitions: [AgentState] = []
        observer.onTransition = { _, _, new in transitions.append(new) }
        observer.setEnabled(.claudeCode, true)
        await observer.refresh()
        #expect(observer.states[.claudeCode] == .needsYou)
        #expect(transitions.isEmpty)

        clock.now.addTimeInterval(600)
        await observer.refresh()
        #expect(observer.states[.claudeCode] == .asleep)
        #expect(transitions == [.asleep])
    }

    @Test func onlyTheMatchingTranscriptClearsARequest() async {
        hooks.set(.permissionRequest, sessionID: "session-1", at: clock.now)
        clock.now.addTimeInterval(3)
        source.set(.claudeCode, name: "other.jsonl", modified: clock.now, lines: [Fixture.claude(type: "user")])
        let observer = makeObserver()
        observer.setEnabled(.claudeCode, true)
        await observer.refresh()
        #expect(observer.states[.claudeCode] == .needsYou)

        source.set(.claudeCode, name: "session-1.jsonl", modified: clock.now, lines: [Fixture.claude(type: "user")])
        await observer.refresh()
        #expect(observer.states[.claudeCode] == .working(sessions: 2))
    }

    @Test func hookPruningRunsOnceOnFirstClaudeScan() async {
        let observer = makeObserver()
        observer.setEnabled(.omp, true)
        await observer.refresh()
        #expect(hooks.pruneDates.isEmpty)

        let cutoff = clock.now.addingTimeInterval(-86400)
        observer.setEnabled(.claudeCode, true)
        await observer.refresh()
        observer.setEnabled(.claudeCode, false)
        clock.now.addTimeInterval(20)
        observer.setEnabled(.claudeCode, true)
        await observer.refresh()
        #expect(hooks.pruneDates == [cutoff])
        #expect(hooks.askedKinds == [.claudeCode])
    }

    @Test func theBaselineIsNotReportedAsATransition() async {
        source.set(.omp, modified: clock.now, lines: finished)
        let observer = makeObserver()
        var transitions: [AgentState] = []
        observer.onTransition = { _, _, new in transitions.append(new) }
        observer.setEnabled(.omp, true)
        await observer.refresh()
        #expect(observer.states[.omp] == .waiting)
        #expect(transitions.isEmpty)
    }

    @Test func aChangeAfterTheBaselineFiresOnceWithBothStates() async {
        source.set(.omp, modified: clock.now, lines: working)
        let observer = makeObserver()
        var transitions: [(AgentKind, AgentState, AgentState)] = []
        observer.onTransition = { transitions.append(($0, $1, $2)) }
        observer.setEnabled(.omp, true)
        await observer.refresh()

        clock.now.addTimeInterval(5)
        source.set(.omp, modified: clock.now, lines: finished)
        await observer.refresh()
        await observer.refresh()

        #expect(transitions.count == 1)
        #expect(transitions.first?.0 == .omp)
        #expect(transitions.first?.1 == .working(sessions: 1))
        #expect(transitions.first?.2 == .waiting)
    }

    @Test func aSessionAgesOutOfTheLiveWindow() async {
        source.set(.omp, modified: clock.now, lines: finished)
        let observer = makeObserver()
        var last: AgentState?
        observer.onTransition = { _, _, new in last = new }
        observer.setEnabled(.omp, true)
        await observer.refresh()

        clock.now.addTimeInterval(11 * 60)
        await observer.refresh()

        #expect(observer.states[.omp] == .asleep)
        #expect(last == .asleep)
    }

    @Test func disablingResetsToAsleepWithoutReportingATransition() async {
        source.set(.omp, modified: clock.now, lines: working)
        let observer = makeObserver()
        var fired = false
        observer.onTransition = { _, _, _ in fired = true }
        observer.setEnabled(.omp, true)
        await observer.refresh()

        observer.setEnabled(.omp, false)

        #expect(observer.states[.omp] == .asleep)
        #expect(observer.enabled.isEmpty)
        #expect(fired == false)
    }

    @Test func reEnablingStartsANewBaseline() async {
        source.set(.omp, modified: clock.now, lines: working)
        let observer = makeObserver()
        var fired = false
        observer.onTransition = { _, _, _ in fired = true }
        observer.setEnabled(.omp, true)
        await observer.refresh()
        observer.setEnabled(.omp, false)

        source.set(.omp, modified: clock.now, lines: finished)
        observer.setEnabled(.omp, true)
        await observer.refresh()

        #expect(observer.states[.omp] == .waiting)
        #expect(fired == false)
    }
}

// MARK: - Disk

struct FileSystemSessionSourceTests {
    private func makeRoot() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appending(path: "fk-agents-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }

    private func write(_ text: String, to url: URL, modified: Date) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
        try FileManager.default.setAttributes([.modificationDate: modified], ofItemAtPath: url.path)
    }

    @Test func listsOnlyRecentJsonlFilesOneProjectFolderDeep() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let now = Date()
        try write("{}\n", to: root.appending(path: "proj/new.jsonl"), modified: now)
        try write("{}\n", to: root.appending(path: "proj/old.jsonl"), modified: now.addingTimeInterval(-3600))
        try write("{}\n", to: root.appending(path: "proj/notes.txt"), modified: now)
        try write("{}\n", to: root.appending(path: "proj/.hidden.jsonl"), modified: now)
        try write("{}\n", to: root.appending(path: "proj/session/sub.jsonl"), modified: now)
        try write("{}\n", to: root.appending(path: "top.jsonl"), modified: now)

        let source = FileSystemSessionSource(root: { _ in root })
        let files = source.recentSessionFiles(for: .omp, modifiedAfter: now.addingTimeInterval(-600))

        #expect(files.map(\.url.lastPathComponent) == ["new.jsonl"])
    }

    @Test func aMissingRootListsNothing() {
        let source = FileSystemSessionSource(root: { _ in URL(fileURLWithPath: "/nonexistent-\(UUID().uuidString)") })
        #expect(source.recentSessionFiles(for: .claudeCode, modifiedAfter: .distantPast).isEmpty)
    }

    @Test func tailReturnsTheWholeSmallFileAndOnlyTheEndOfALargeOne() throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let file = root.appending(path: "p/s.jsonl")
        try write("first\nsecond\n", to: file, modified: Date())

        let source = FileSystemSessionSource(root: { _ in root })
        let whole = source.tail(of: file, maxBytes: 1024)
        #expect(whole.map { String(decoding: $0.data, as: UTF8.self) } == "first\nsecond\n")
        #expect(whole?.startedMidFile == false)

        let end = source.tail(of: file, maxBytes: 7)
        #expect(end.map { String(decoding: $0.data, as: UTF8.self) } == "second\n")
        #expect(end?.startedMidFile == true)
    }

    @Test func tailOfAMissingFileIsNil() {
        let source = FileSystemSessionSource(root: { _ in URL(fileURLWithPath: "/") })
        #expect(source.tail(of: URL(fileURLWithPath: "/nonexistent-\(UUID().uuidString).jsonl"), maxBytes: 10) == nil)
    }

    @MainActor
    @Test func aMessageLargerThanTheFirstTailIsFoundWithABiggerOne() async throws {
        let root = try makeRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let big = String(repeating: "x", count: 100_000)
        let message = #"{"type":"message","message":{"role":"assistant","stopReason":"stop","content":"\#(big)"}}"#
        try write(message + "\n" + Fixture.ompToolStart + "\n", to: root.appending(path: "p/s.jsonl"), modified: Date())

        let observer = AgentObserver(
            source: FileSystemSessionSource(root: { _ in root }),
            hooks: StubHookEventSource(),
            monitorsContinuously: false
        )
        observer.setEnabled(.omp, true)
        await observer.refresh()
        #expect(observer.states[.omp] == .waiting)
    }
}
