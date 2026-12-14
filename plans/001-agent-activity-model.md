# 001 — Observe omp and Claude Code sessions and reduce them to one Agent State each

- **Status**: DONE
- **Commit**: 3411a5f
- **Severity**: MEDIUM
- **Category**: Missed opportunities (new feature, model layer; no UI, no motion)
- **Estimated scope**: ~6 new files under `Sources/FokusKerja/Core/Agents/`, 1 new test file, 1 small edit to `AppDelegate.swift`

## Problem

FokusKerja has no idea what the user's coding agents are doing. The feature "Agent Bots" (plans 002–005) needs a trustworthy, testable model of it first. Nothing in `Sources/FokusKerja/Core/` observes anything outside the app. Read `CONTEXT.md` (section "Agents") and `docs/adr/0001-observe-agent-sessions-passively.md` before starting; they fix the vocabulary and the privacy rule.

Real formats, verified on this machine (13 Dec 2026). Only entry *kinds* are shown here, never content.

**omp** — `~/.omp/agent/sessions/<cwd-slug>/<timestamp>_<id>.jsonl`, one JSON object per line. Top-level `type` values seen: `message`, `custom`, `model_usage`, `custom_message`, `title`, `title_change`, `session`, `model_change`, `thinking_level_change`, `credential_pin`. Only `type == "message"` entries matter; `custom` entries (e.g. `tool_execution_start`) appear after them and must be skipped when looking for the last message. A message has `message.role` in `assistant | user | toolResult | developer | fileMention`; assistant messages carry `message.stopReason` in `stop | toolUse | error | aborted`.

```jsonc
{"type":"message","message":{"role":"assistant","stopReason":"toolUse", ...}}
{"type":"message","message":{"role":"toolResult", ...}}
{"type":"custom","customType":"tool_execution_start", ...}   // skip: not a message
{"type":"message","message":{"role":"assistant","stopReason":"stop", ...}} // turn finished
```

**Claude Code** — `~/.claude/projects/<cwd-slug>/<session-uuid>.jsonl`. Top-level `type` values seen: `assistant`, `user`, `attachment`, `queue-operation`, `last-prompt`, `session-owner`, `cost-state`, `data-flow-records`, `atis-latch`. Only `assistant` and `user` matter; the tail of a finished session is often several metadata entries *after* the last assistant message. Assistant entries carry `message.stop_reason` in `tool_use | end_turn | stop_sequence` (others, e.g. `max_tokens`, can exist). Subagent entries have `"isSidechain": true` and must be ignored.

Sessions that stop writing are never cleaned up: `.lock.os` files from October still exist, so lock files are NOT a liveness signal. Liveness is file modification time.

## Target

Pure, testable reduction (all in `Core/Agents/`, no AppKit/SwiftUI imports except in the file-system source):

```swift
enum AgentKind: String, CaseIterable, Codable, Sendable { case omp, claudeCode }

/// What one session's *last message* says. The only thing that leaves the file reader.
enum AgentActivity: Equatable, Sendable { case working, finished, stopped }

/// Summary over all of an Agent's sessions.
enum AgentState: Equatable, Sendable {
    case asleep
    case working(sessions: Int)
    case waiting            // a turn ended and nothing is working
    case stopped            // last turn errored or was aborted
}
```

Classification table (the contract; implement exactly):

| Agent | Last message-class entry | Result |
| --- | --- | --- |
| omp | `assistant`, `stopReason` `toolUse` | `.working` |
| omp | `assistant`, `stopReason` `stop` | `.finished` |
| omp | `assistant`, `stopReason` `error` or `aborted` | `.stopped` |
| omp | `assistant`, any other/missing stopReason | `.working` |
| omp | `toolResult` or `user` | `.working` |
| omp | `developer`, `fileMention`, or any non-`message` entry | skipped (keep scanning backwards) |
| Claude Code | `assistant`, `stop_reason` `tool_use` | `.working` |
| Claude Code | `assistant`, `stop_reason` `end_turn` or `stop_sequence` | `.finished` |
| Claude Code | `assistant`, `stop_reason` `max_tokens` or `refusal` | `.stopped` |
| Claude Code | `assistant`, any other/missing stop_reason | `.working` |
| Claude Code | `user` | `.working` (tool results are `user` entries) |
| Claude Code | any other `type`, or `isSidechain == true` | skipped |
| both | no message-class entry in the readable tail | `nil` (unknown) |

Reduction rules (`AgentStateReducer.reduce(_ snapshots:, now:)`), constants as static lets:

- `liveWindow = 600` seconds. A session whose file was modified more than `liveWindow` ago is ignored entirely.
- Among live sessions: any `.working` → `.working(sessions: n)` where n counts live sessions that are `.working`; else any `.stopped` newer than every `.finished` → `.stopped`; else any `.finished` → `.waiting`; else `.asleep`.
- A live session with unknown activity (`nil`) counts as `.working` (it is writing, we just cannot read its last kind).

## Repo conventions to follow

- `@Observable` + `@MainActor` for the observer, like `Sources/FokusKerja/Core/Engine/TimerEngine.swift:21` (`@ObservationIgnored` for non-observed stored properties).
- Injectable clock `() -> Date` and a protocol seam instead of touching the real file system in tests; exemplar `Tests/FokusKerjaTests/TestSupport.swift` (`FakeClock`, `ScratchDefaults`, `RecordingFeedback`).
- New tests use Swift Testing (`@Test`, `#expect`). Existing XCTest files stay as they are.
- One primary type per file (AGENTS.md).

## Steps

1. Create `Core/Agents/AgentKind.swift`, `AgentActivity.swift`, `AgentState.swift` with the enums above. Add to `AgentKind`: `var title: String` (`"omp"`, `"Claude Code"`) and `var sessionRoot: URL` (`~/.omp/agent/sessions`, `~/.claude/projects`, from `FileManager.default.homeDirectoryForCurrentUser`).
2. Create `Core/Agents/TailClassifier.swift`: `enum TailClassifier { static func classify(_ tail: Data, as kind: AgentKind) -> AgentActivity? }`. Split `tail` on `\n`, drop the first (possibly partial) line when the tail did not start at byte 0 (the caller passes `startedMidFile: Bool`), parse lines from the end with `JSONSerialization`, apply the table. The return type is an enum: no text may escape. Never log or store the lines.
3. Create `Core/Agents/AgentStateReducer.swift` with the reduction rules, and `struct AgentSessionSnapshot: Equatable { let path: String; let modified: Date; let activity: AgentActivity? }`.
4. Create `Core/Agents/SessionFileSource.swift`: `protocol SessionFileSource: Sendable { func recentSessionFiles(for kind: AgentKind, modifiedAfter: Date) -> [URL]; func tail(of url: URL, maxBytes: Int) -> (data: Data, startedMidFile: Bool)? }`. Real implementation `FileSystemSessionSource`: walk `kind.sessionRoot` (depth ≤ 3) with `FileManager.enumerator(at:includingPropertiesForKeys:[.contentModificationDateKey])`, keep `.jsonl` files newer than the cutoff, skip hidden files. `tail` reads the last `maxBytes` with `FileHandle`; if no complete line parses, the observer retries once with 4× the size, up to 1 MiB, then reports `nil`.
5. Create `Core/Agents/AgentObserver.swift` (`@MainActor @Observable final class`): properties `private(set) var states: [AgentKind: AgentState]`, `var enabled: Set<AgentKind>`; init takes `source: SessionFileSource`, `clock: () -> Date`. Methods `setEnabled(_ kind:, _ on:)`, `refresh()` (scan + classify + reduce for enabled kinds, off the main actor via a detached task, results applied on the main actor), `var onTransition: ((AgentKind, AgentState, AgentState) -> Void)?` called only when a kind's state changes. Triggering: one `FSEventStream` over the roots of *enabled* kinds with `kFSEventStreamCreateFlagFileEvents` and 1 s latency (event-driven, no polling) plus a 30 s `Timer` that calls `refresh()` so sessions age out of `liveWindow`. Stop the stream and timer when no kind is enabled. State for a disabled kind is always `.asleep`.
6. In `App/AppDelegate.swift` add `let agentObserver = AgentObserver(source: FileSystemSessionSource(), clock: { .now })` next to the other long-lived objects (see `AppDelegate.swift:9-12`). Do not start anything: nothing is enabled until plan 003 adds the opt-in.
7. Create `Tests/FokusKerjaTests/AgentActivityTests.swift` (Swift Testing) covering: every row of the classification table using inline JSONL fixtures that contain **only structure, no real text**; trailing metadata entries after the last message; a partial first line; a tail with no message entries → `nil`; reducer cases (two working sessions → `.working(sessions: 2)`, working beats finished, finished older than `liveWindow` → `.asleep`, stopped vs finished ordering, `nil` activity counts as working); `AgentObserver` with a stub `SessionFileSource` and `FakeClock` (enable → state appears, advance clock 11 min → `.asleep`, `onTransition` fires once per change, disabled kind stays `.asleep` and the source is never asked about it).
8. Add one privacy test: feed `TailClassifier` a fixture whose message text contains the sentinel `"SECRET-SENTINEL-123"` and assert the result is an `AgentActivity` (it cannot contain the sentinel by construction; the test documents the guarantee).

## Boundaries

- Do NOT add any UI, animation, notification or setting yet (plans 002–005).
- Do NOT touch `TimerEngine`, `GamificationEngine`, `FeedbackService` or any existing test.
- Do NOT open sockets, add third-party dependencies, or write anything outside the app's own `UserDefaults`.
- Do NOT read, store, log or print any message text from the files. Anything beyond the entry kind stays inside the parser's stack frame.
- If a real file no longer matches the formats above, STOP and report with the entry *kinds* you found, not their content.

## Verification

- **Mechanical**: `swift build` has zero warnings; `swift test --filter AgentActivityTests` passes; full `swift test` still passes (86 tests before this plan).
- **Live check** (the only way to prove the adapters match reality): temporarily enable `.omp` and `.claudeCode` from a debug call in `AppDelegate`, run `./scripts/run.sh`, print `agentObserver.states` once, confirm that with this omp session active the state is `.working`/`.waiting` and that an old Claude project is `.asleep`. Remove the debug call before finishing.
- **Done when**: all table rows have a passing test, the privacy test exists, no UI changed, and `git diff --stat` touches only `Core/Agents/`, `AppDelegate.swift` and the new test file.
