# 006 — "Needs you": an optional Claude Code hook that tells FokusKerja when it is waiting for permission

- **Status**: TODO (decisions made; four slices, each reviewed and committed on its own)
- **Commit**: 89ee9af
- **Severity**: MEDIUM
- **Category**: Missed opportunities (accuracy upgrade; the only part of Agent Bots that writes outside the app)
- **Estimated scope**: ~25 new files in four slices, edits to the Agent Bots files from plans 001–005, `docs/adr/0002`, `CONTEXT.md`, `DESIGN.md`, `README.md`

Depends on: **001–005 done**. Read first: `CONTEXT.md` (Agents), `docs/adr/0001-observe-agent-sessions-passively.md`, `docs/adr/0002-optional-claude-code-hook.md`.

## Problem

Passive observation (ADR 0001) cannot tell "the agent finished" from "the agent is blocked on a permission prompt": both stop writing to the transcript. The second is the moment the user most needs a Nudge. Claude Code reports it exactly, through hooks (verified against the Claude Code hooks documentation):

- **`PermissionRequest`** fires the instant Claude is about to ask for permission. (`Notification` with `permission_prompt` is NOT used: it fires only after ~6 s of no typing.) **`Elicitation`** is the same for forms Claude asks the user to fill.
- A `command` hook with **`"async": true`** runs in the background and cannot block or slow Claude Code.
- Hook input is JSON on stdin with at least `session_id`, `transcript_path`, `cwd`, `hook_event_name`. A Claude Code transcript is `<session_id>.jsonl`, so hook events and passive snapshots join on the session id.

The user's `~/.claude/settings.json` (58 KB, mode 0600, not a symlink) already carries 17 Orca and rtk hook commands across most events, `permissions`, plugins and a status line. Claude Code runs every hook group of an event, so a new group coexists with them. Orca's own precedent: a script in its own folder (`~/.orca/agent-hooks/claude-hook.sh`) referenced from `settings.json`.

## Decisions (made with the user on 14 Dec 2026; do NOT reopen)

| # | Decision |
| --- | --- |
| 1 | **The app installs the hook itself, only after an explicit in-app confirmation.** Safeguards, all mandatory: exact preview of the change before confirming; timestamped backup before every write (keep the 3 newest); atomic write with JSON validation, aborting if the result differs from the original in anything but our entries; only ever append entries owned by FokusKerja (identified by a fixed marker) and never write twice; a "Remove hook" action that removes exactly those entries the same safe way; "Not now" breaks nothing (passive status keeps working). |
| 1b | The confirmation is an **inline card in the quotas drawer** (non-modal). Never `NSAlert`: a system dialog takes key focus and the popover closes itself when it loses key. |
| 2 | **Command hook that writes a file.** No `http` hook, no socket, no port: the README's "no network access" stays true. |
| 3 | **`"async": true`**, and the script always exits 0 (`... || true`). Claude Code is never slowed or interrupted; at worst "needs you" does not appear. |
| 3b | Events installed: `PermissionRequest`, `Elicitation` (start "needs you"); `PostToolUse`, `PostToolUseFailure`, `Stop`, `UserPromptSubmit`, `SessionEnd` (end it). Cost to accept: `PostToolUse` runs the script once per tool call (async, a few ms each). |
| 4a | "Needs you" expires after **10 minutes** without a closing event (`AgentStateReducer.liveWindow`, 600 s). |
| 4b | A **new pose** for both species (wide eyes, small open mouth, a yellow `!`), state text `Needs you`, in the popover strip and the pill. |
| 4c | "Needs you" triggers a Nudge with **the same rules as plan 005**: only while a Scrolling or Coffee session is running, at most once a minute per agent per reason. During Focus the bot only changes pose, silently. Same `Tink` sound, different notification text. |
| 5 | **Claude Code only.** omp stays passive; the README and the drawer say so plainly. No parity is promised. |

## Slices

Execute and review in this order. Each slice ends green (`swift build` zero warnings, `swift test` passing) and is committed alone. A slice may not rely on a later one.

| Slice | What | Touches the user's real files? |
| --- | --- | --- |
| **006a** | The `needsYou` state, its pose, texts and Nudge, driven by a fake event source | No |
| **006b** | The hook channel: the shell script, the per-session event files, the reducer and the observer reading them | No (tests use a temp HOME) |
| **006c** | `ClaudeSettingsEditor`: pure install/remove/preview on the text of `settings.json` | No (tests use fixtures and a COPY) |
| **006d** | Installer, status, the inline consent card, docs | Only when the user confirms in the app |

**Hard rule for every slice:** during development NEVER read, edit or back up the real `~/.claude/settings.json`, NEVER run the installer against it, and NEVER write into the real `~/Library/Application Support/FokusKerja/`. Use temp directories. The first real install is the user's own QA step.

## Slice 006a: the `needsYou` state, its pose, texts and Nudge

Driven by a fake source in tests only. No hook, no file, no installer yet.

### Current code (plan 001–005, commit 89ee9af)

```swift
// Core/Agents/AgentState.swift
enum AgentState: Equatable, Sendable { case asleep; case working(sessions: Int); case waiting; case stopped }

// Core/Agents/AgentStateReducer.swift
static func reduce(_ snapshots: [AgentSessionSnapshot], now: Date) -> AgentState

// Core/Agents/AgentNudgePolicy.swift
mutating func shouldNudge(kind:old:new:mode:hasActiveSession:now:) -> Bool   // working -> waiting only

// UI/Agents/AgentPresentation.swift: Mood { asleep, working, waiting, stopped }
// UI/Agents/AgentBotPose.swift: enum AgentBotPose: CaseIterable { sleep, workA, workB, done, stopped }
// UI/FloatingPill/PillAgentBots.swift: overtime priority [.waiting, .working, .stopped]
// Core/Engine/FeedbackEvent.swift: focusCompleted, breakCompleted, overtimeStarted, agentFinished(AgentKind)
```

### Target

1. `AgentState` gains `case needsYou`.
2. `AgentStateReducer.reduce(_:needsYouSessions: Int = 0, now:)`: if `needsYouSessions > 0` the result is `.needsYou`, ahead of everything else (a session blocked on the user outranks one that is working). With `0` the function behaves exactly as today.
3. `AgentPresentation`: `Mood.needsYou`; `stateText` = `"Needs you"`; `accessibilityLabel` = `"<name> needs you"`; `pose(frame:animates:)` returns `.needsYou` (never loops); `isWorking` stays false.
4. `AgentBotPose.needsYou` and two new grids in `AgentSprites` (draft art, same keys as the other poses: `o` outline, `b` body, `w` eye white, `k` pupil, `a` spark). Both are 12 × 12; they must be viewed at 24 pt and 36 pt before finishing and redrawn if the `!` or the face is unreadable:

Orbit (omp):

```text
.....aa....a
.....oo....a
.oooooooooo.
.obwwbbwwboa
.obwkbbkwbo.
.obbboobbbo.
.obbboobbbo.
.obbbbbbbbo.
.oooooooooo.
...o....o...
...oo..oo...
............
```

Ember (Claude Code):

```text
..o......o.a
..oo....oo.a
.oboooooobo.
.obwwbbwwboa
.obwkbbkwbo.
.obbboobbbo.
.obbboobbboo
.obbbbbbbboo
.oooooooooo.
..oo....oo..
............
............
```

5. `PillAgentBots.visibleBots`: a `needsYou` bot is drawn like any non-asleep bot; in overtime the single bot is chosen in the order `[.needsYou, .waiting, .working, .stopped]`.
6. `AgentNudgePolicy.shouldNudge` returns `AgentNudgeReason?` (`.finished`, `.needsYou`):
   - `.finished`: `old` is `.working`, `new` is `.waiting` (unchanged rule).
   - `.needsYou`: `new == .needsYou` and `old != .needsYou` (from any other state).
   - Both still require `hasActiveSession` and `mode == .scrolling || .coffee`.
   - The 60 s cooldown is keyed by `(kind, reason)`, so a finish does not suppress a later "needs you" and vice versa. A refused attempt still starts no cooldown.
7. `FeedbackEvent.agentNeedsYou(AgentKind)`. `FeedbackService`: sound `Tink`; notification title `"<kind.title> needs you"`, body `"Waiting for your permission."`.
8. `AgentNudger.handle` sends `.agentFinished` or `.agentNeedsYou` according to the reason and calls `model.recordNudge(for:)` for both (the hop is the same).
9. `DESIGN.md`: add the pose and the `!` to the Agent Bots section. Nothing else is documented until 006d.

### Steps

1. The enum cases above, compiler-guided (every exhaustive `switch` over `AgentState`, `AgentBotPose`, `AgentPresentation.Mood` and `FeedbackEvent` must be updated; there is no `default:` to hide a missed one).
2. Reducer parameter, presentation, pose, sprites, pill selection.
3. Policy reason type and cooldown keying; nudger and feedback event.
4. Tests (Swift Testing): update `AgentNudgePolicyTests` and `AgentNudgerTests` to the new return type; add reducer tests (`needsYouSessions: 1` beats a working session; `0` changes nothing; it beats waiting and stopped); presentation tests (text, label, pose, `isWorking == false`, mood differs from `.waiting`); pill tests (needsYou drawn, wins in overtime over waiting); policy tests (needsYou from working, waiting, stopped and asleep nudges during Scrolling/Coffee; not from `.needsYou` to `.needsYou`; not during Focus/Short Break/no session; cooldown independent per reason and per agent); nudger tests (`.agentNeedsYou` recorded once, `pulse` incremented, engine session and gamification unchanged). Existing `AgentSpriteTests` already covers every (kind, pose) pair for size, palette keys and distinctness.

### Verification

- `swift build` zero warnings; `swift test` green.
- Throwaway test that renders all 6 poses of both species with `ImageRenderer` at `cell = 3` on `Graphite.popover` and `cell = 2` on `Graphite.card`, to `/tmp`; look at it, then delete the test. Confirm `needsYou` is clearly different from `done`, `workA` and `stopped` at 24 pt.
- **Done when**: nothing outside `Core/Agents`, `UI/Agents`, `UI/FloatingPill/PillAgentBots.swift`, `Core/Engine/Feedback*`, `DESIGN.md` and the tests changed; no file under `~/Library` or `~/.claude` was read or written.

## Slice 006b: the hook channel

The script, the per-session event files, and the observer reading them. Nothing installs the script into Claude Code yet.

### Target

**Files on disk (all under the app's own folder, `~/Library/Application Support/FokusKerja/`):**

- `claude-hook.sh`: the script, mode `0755`, first lines `#!/bin/sh` and `# FokusKerja agent hook v1`.
- `agent-events/claude/<session_id>.json`: ONE small file per session, overwritten atomically by each event (last event wins), so it never grows and needs no rotation. Content, exactly one line: `{"e":"<Event>","s":"<session_id>","t":<unix seconds>}`.

**The script**, verbatim (it must stay POSIX `sh`, depend only on `cat`, `grep`, `head`, `sed`, `date`, `mkdir`, `mv`, `printf`, `rm`, and must never write anything but those three fields; the `grep -o` patterns do not match text inside JSON strings, because there the quotes are escaped as `\"`, and the first match is the top-level field, which Claude Code emits before `tool_input`):

```sh
#!/bin/sh
# FokusKerja agent hook v1. Records only the event name, the session id and the time,
# one small file per session. It never reads or stores anything else from the payload.
dir="$HOME/Library/Application Support/FokusKerja/agent-events/claude"
payload=$(cat 2>/dev/null) || exit 0
event=$(printf '%s' "$payload" | grep -o '"hook_event_name"[[:space:]]*:[[:space:]]*"[A-Za-z]*"' | head -n 1 | sed 's/.*"\([A-Za-z]*\)"$/\1/')
session=$(printf '%s' "$payload" | grep -o '"session_id"[[:space:]]*:[[:space:]]*"[A-Za-z0-9_-]*"' | head -n 1 | sed 's/.*"\([A-Za-z0-9_-]*\)"$/\1/')
case "$event" in
  PermissionRequest|Elicitation|PostToolUse|PostToolUseFailure|Stop|UserPromptSubmit|SessionEnd) ;;
  *) exit 0 ;;
esac
[ -n "$session" ] || exit 0
mkdir -p "$dir" 2>/dev/null || exit 0
tmp="$dir/.$session.$$"
printf '{"e":"%s","s":"%s","t":%s}\n' "$event" "$session" "$(date +%s)" > "$tmp" 2>/dev/null \
  && mv -f "$tmp" "$dir/$session.json" 2>/dev/null
rm -f "$tmp" 2>/dev/null
exit 0
```

**Swift side** (`Core/Agents/Hooks/`, one primary type per file):

- `AgentHookEvent`: `Kind` enum (`permissionRequest`, `elicitation`, `postToolUse`, `postToolUseFailure`, `stop`, `userPromptSubmit`, `sessionEnd`) with `startsNeedsYou` true only for the first two; `sessionID`; `time`. `static func parse(_ data: Data) -> AgentHookEvent?` is strict: unknown event, a session id not matching `[A-Za-z0-9_-]{1,128}`, a missing or non-integer `t`, or anything that is not that exact object returns `nil`.
- `HookEventSource` protocol (`Sendable`): `func events(for kind: AgentKind) -> [AgentHookEvent]`. `FileSystemHookEventSource(root:)` lists `*.json` in `agent-events/<kind>/` (hidden temp files ignored), parses, drops what does not parse, and has `prune(olderThan:)` that deletes event files older than 24 h. Only Claude Code has events; `.omp` returns `[]` and is never listed.
- `NeedsYouEvaluator.count(events:transcriptModified:now:) -> Int`: an event counts when `kind.startsNeedsYou` and `now - time < AgentStateReducer.liveWindow` and the session's transcript was not written after it (`(transcriptModified[sessionID] ?? .distantPast) <= time + 2 s`; the transcript growing means the user answered, even if no closing event arrived). `transcriptModified` is built from the session snapshots, session id = the transcript file name without `.jsonl`.
- `AgentKind.hookEventsDirectory: URL?` (`nil` for omp).
- `ClaudeHookScript`: `static let marker = "FokusKerja/claude-hook.sh"`, `static let contents`, `static func install(into supportDirectory: URL) throws` (atomic write, `0755`, no write when identical).
- `AgentObserver`: new init parameter `hooks: HookEventSource` (the app passes the real one; tests pass a stub). `scan` computes `needsYouSessions` for `.claudeCode` and passes it to the reducer. When `.claudeCode` is enabled, `restartMonitoring` also watches `hookEventsDirectory` (create it first if missing; it is the app's own folder). Event files are pruned once per launch when Claude Code is enabled.

### Steps

1. `AgentHookEvent` + parser + tests (every strict-rejection case).
2. `NeedsYouEvaluator` + tests (exactly at 600 s is expired; transcript written 1 s after the event does not clear, 3 s after does; an event for a session with no snapshot still counts; a closing event, being the latest file content, never counts).
3. `HookEventSource` + `FileSystemHookEventSource` over a temp directory + tests (hidden/odd files ignored, prune deletes only old files).
4. `ClaudeHookScript` + **script tests** that run `/bin/sh` through `Process` with `HOME` set to a temp directory and the payload on stdin: the documented `PermissionRequest` example produces the exact one-line file; each of the 7 events is accepted and any other event name writes nothing; a missing `session_id` writes nothing; a session id like `../../x` or with spaces is rejected (nothing outside the events directory is ever created); a hostile payload whose `tool_input` contains the text `\"session_id\":\"evil\"` still records the real session; a payload of several hundred KB finishes in under 500 ms; the exit status is 0 in every case including when the directory is unwritable; a second event for the same session replaces the file (last wins); `sh -n` on the script passes; the script text contains the version line.
5. Observer wiring and tests with a stub `HookEventSource`: needsYou outranks working; a closing event (stub now returns a `postToolUse`) returns to the passive state; the transition to `.needsYou` calls `onTransition` once (and the first observation after enabling is still a silent baseline); omp is never asked for hook events; expiry after 10 minutes.
6. End-to-end test: real `FileSystemSessionSource` and `FileSystemHookEventSource` on temp directories, `AgentNudger`, an engine in Scrolling, `RecordingFeedback`: write a working transcript line, enable, refresh (baseline), run the real script with `HOME` pointing at the temp root and a `PermissionRequest` payload, refresh, and expect exactly one `.agentNeedsYou(.claudeCode)` and `pulse` incremented once; then a `PostToolUse` payload and expect the state back to working with no extra nudge.

### Verification

- `swift build` zero warnings; `swift test` green (run the script tests several times; they must not be flaky).
- Manual: `printf` the documented example JSON into `HOME=/tmp/fk-home sh <script>` and read the file. Confirm nothing was created under the real home.
- **Done when**: the real `~/Library/Application Support/FokusKerja/` and `~/.claude/` were never touched, and `git diff --stat` shows only `Core/Agents/**`, `AgentKind`, `AgentObserver`, `AppDelegate` (passing the real source) and tests.

## Slice 006c: `ClaudeSettingsEditor`, pure edits of the text of `settings.json`

No file I/O at all: it takes a `String` and returns a `String`. This is the risky part, so it is isolated and tested hardest.

### Why text surgery and not re-serialising

`JSONSerialization` would rewrite the user's 58 KB file: key order, indentation and line endings all change, and any other tool that diffs or owns that file would see churn. The editor therefore finds exact byte ranges with a small JSON scanner and inserts or removes only our text. Everything outside our inserted spans is byte-identical to the input.

### Target API (`Core/Agents/Hooks/`)

```swift
enum ClaudeSettingsEditor {
    struct Installation: Equatable { let text: String; let additions: [String] }   // additions = the inserted blocks, for the preview
    enum EditError: Error, Equatable { case notValidJSON, unexpectedShape(String), validationFailed(String) }

    static func isInstalled(in text: String) -> Bool                      // our marker appears in a hook command
    static func installing(into text: String, command: String, events: [ClaudeHookEvent]) throws -> Installation
    static func removing(from text: String) throws -> String
}
```

`command` is exactly `"$HOME/Library/Application Support/FokusKerja/claude-hook.sh" 2>/dev/null || true` (stored JSON-escaped). The group added to each event is `{"hooks":[{"type":"command","command":<command>,"async":true}]}` (no `matcher`, so it applies to every tool). `ClaudeHookEvent` is the 7-event list from 006b.

### Rules (implement exactly)

1. **Scanner**: a character-level scanner (strings with `\` escapes, nesting depth, whitespace) that returns the root object's members as key → value range, and for `hooks` each event key → array range plus each array element's range. It must not be fooled by `{ } [ ] ,` or `\"` inside strings, or by non-ASCII text.
2. **Validity**: if the input does not parse as JSON (`JSONSerialization`), is not an object at the root, has a UTF-8 BOM, or has duplicate `hooks` keys → throw. Nothing is ever "repaired".
3. **Shape**: `hooks` present but not an object, or an event present but not an array → throw `unexpectedShape` (never overwrite what we do not understand).
4. **Install**:
   - Indentation unit: taken from the first indented line of the root object (spaces count or tab); `"  "` if the file is a single line; minified files get compact insertions on the same line.
   - Event array exists: insert `, <group>` after its last element (or just `<group>` when the array is empty), on its own line at the array's element indent.
   - Event key missing: insert `"<Event>": [ <group> ]` before the closing `}` of `hooks`, with a leading comma unless `hooks` is empty.
   - `hooks` missing: insert `"hooks": { ... }` before the closing `}` of the root, with a leading comma unless the root is empty.
   - Line endings: if the text uses `\r\n`, insertions use `\r\n`.
   - An event that already carries a group with our marker is skipped (idempotent). If all seven are present, `additions` is empty and `text` equals the input.
5. **Remove**: delete exactly the array elements whose `command` contains the marker, including their separating comma and whitespace. If an event array becomes empty, delete the key as well; if `hooks` becomes empty because of that, delete `hooks`. (Known, accepted edge: a file that originally had an empty event array loses it on remove.)
6. **Self-check before returning** (both directions): the result must parse; with our entries stripped from it, `NSDictionary.isEqual` must hold against the original parsed input (install) or against the input with our entries stripped (remove); and removing from an installed text must reproduce the pre-install text byte for byte for every fixture below. Any failure throws `validationFailed` and the caller must treat the file as untouchable.

### Tests (Swift Testing, fixtures as string literals; generate the large one programmatically)

- Install then remove returns the original **byte for byte** for: a typical 2-space file with some existing events and the same events Orca-style (several groups, `matcher` strings, long `command` strings with quotes, `$`, backslashes); a file with no `hooks`; `{}`; `hooks: {}`; an event present but with an empty array; 4-space; tab-indented; minified; CRLF.
- Bytes outside the inserted spans are unchanged (compare with the insertions deleted).
- Existing groups for the same event are kept, in order, and ours is added last.
- Already installed: `installing` returns the same text and no additions. Partially installed: only the missing events are added.
- The scanner survives strings containing braces, brackets, commas, escaped quotes, backslashes, and unicode (including emoji).
- Rejections: invalid JSON, a root array, BOM, `hooks` as an array or string, an event as an object.
- `isInstalled`: true only when the marker is inside a hook `command`; false when the marker text appears elsewhere (for example in a `permissions` entry or a comment-like string).
- A generated 60 KB fixture with 17 commands across 8 events installs and removes in well under 100 ms.
- **User-run real-shape check** (skipped unless set): a test `RealSettingsCopyRoundTrip` that, when the environment variable `FOKUSKERJA_SETTINGS_COPY` points at a file, loads it, installs, validates, removes, and asserts byte equality with the original, and prints only counts. The user runs it on a copy they make themselves (`cp ~/.claude/settings.json /tmp/settings-copy.json`); an agent must never read the real file.

### Verification

- `swift build` zero warnings; `swift test` green.
- **Done when**: the type has no `FileManager`, `URL`, `Process` or `UserDefaults` in it, no new dependency, and `git diff --stat` shows only the editor, the scanner and tests.

## Slice 006d: installer, status, the inline consent card, docs

### Target

**`ClaudeHookInstaller`** (`Core/Agents/Hooks/`; every path and the clock injectable so tests use temp directories):

- `settingsURL` (default `~/.claude/settings.json`), `supportDirectory` (default `~/Library/Application Support/FokusKerja/`).
- `preview() throws -> Preview` (`additions`, `settingsPath`, `backupName`): reads the file once and runs the editor; writes nothing.
- `install() throws -> Receipt`: (1) read the file and record its modification date and size; (2) `ClaudeSettingsEditor.installing`; (3) create the backup `settings.json.fokuskerja-backup-YYYYMMDD-HHMMSS` in the same folder, copying permissions, and delete all but the 3 newest of our backups; (4) write the edited text to a temp file in the same folder, copy the original POSIX permissions onto it (the real file is `0600`), re-check that the modification date and size still match step 1 and abort with `changedWhileEditing` if they do not (Orca or Claude Code may be writing it), then replace the file atomically; (5) install `claude-hook.sh` (006b); (6) re-read and confirm `isInstalled`. Any thrown error leaves the original file as it was.
- `remove() throws`: the same sequence with `removing` and a backup; it does not delete the script.
- If `~/.claude` does not exist the installer reports `.unavailable` and nothing is offered.
- No code path may write into `~/.claude` other than through `install()` / `remove()`, and neither may run until the user presses a button.

**`ClaudeHookStatus`** (`@Observable @MainActor`): `phase` is one of `unavailable`, `notInstalled`, `offered`, `installed(backupName:)`, `declined`, `failed(message:snippet:)`. It reads `settings.json` only when Claude Code is enabled AND the drawer is open (never at launch, never for omp). `offered` is entered when the user turns Claude Code on and the hook is not installed and not declined. "Not now" stores `com.fokuskerja.macos.agents.claudeHook.declined.v1 = true`; nothing is ever written to Claude Code's files without a fresh button press. At launch, if the hook is installed and `claude-hook.sh` is older than the app's `version` line, the script (only) is rewritten.

**UI** (inline in the drawer under the Agent Bots switches, scrolls with the drawer; reuse `Graphite` tokens, concentric radii, `labelMD`/`statusMicro`; fixed-height slots where possible):

- *Offer card* (`ClaudeHookOfferCard`, `Graphite.card` fill, 8 pt radius, 12 pt padding): title `Let Claude Code tell FokusKerja when it needs you?`; body `Adds 7 small hooks to ~/.claude/settings.json so the bot can show "Needs you" the moment Claude asks for permission. A backup is made first, nothing else in the file changes, and you can remove it any time.`; buttons `Show changes`, `Add hook` (primary, blue), `Not now`.
- *Preview* (expands inside the card): the inserted text, `statusMicro`-sized monospaced, max height 120 pt, scrollable, plus `Backup: settings.json.fokuskerja-backup-<timestamp>`.
- *Installed row* (`ClaudeHookInstalledRow`): `Needs-you hook active` with `Remove hook`.
- *Declined*: a plain text button `Add the needs-you hook…` that re-opens the card.
- *Failure row*: the message in plain words (`settings.json changed while editing. Nothing was changed. Try again.` / `settings.json is not valid JSON, so FokusKerja left it alone.`) and a `Copy snippet` button that puts the exact groups on the clipboard for a manual paste.
- Only for Claude Code. omp shows nothing and the caption says: `"Needs you" is available for Claude Code only.`
- Reduce Motion: the card appears with the drawer's existing reveal; no extra motion.

**Docs (in this slice):** `README.md` (the "Agent Bots" bullet: what the hook is, that it is optional and asked for, what is written, how to remove it, that it is Claude Code only; "no network access" stays true); `DESIGN.md` (card dimensions, the five installer messages); `AGENTS.md` (rules: the app writes to another tool's config only through `ClaudeHookInstaller` after a button press; never read `~/.claude/settings.json` unless Claude Code is enabled and the drawer is open; never store hook payload text); mark ADR 0002 `accepted`.

### Steps

1. `ClaudeHookInstaller` + tests on temp directories: install creates the backup with the exact name pattern and copies the file mode (`0600`); the 4th backup deletes the oldest; invalid JSON throws and the file is untouched, and no backup is left behind; a change between read and write (inject a closure that touches the file) throws `changedWhileEditing` and leaves it untouched; install twice writes and backs up once; remove then returns the original bytes; the script is installed `0755`; `.unavailable` when the Claude folder is missing; no network or `Process` use.
2. `ClaudeHookStatus` + tests (phases, offer only when Claude is enabled, `declined` persists, no file read while Claude Code is off or the drawer is closed, failure carries a snippet).
3. Views and their integration in `AgentToggleRows`/the drawer; thread `ClaudeHookStatus` through the environment (same route as `AgentSettings`).
4. Docs as above.

### Verification

- `swift build` zero warnings; `swift test` green.
- **Manual QA, done by the user on their real machine** (the agent does not do this): turn on Claude Code in the drawer; the card appears with the exact wording; `Show changes` lists the blocks; `Add hook`; then `diff ~/.claude/settings.json ~/.claude/settings.json.fokuskerja-backup-*` shows additions only; Claude Code's `/hooks` lists them; start a Claude Code session that needs a permission and confirm the bot shows `Needs you` within about a second and clears after answering, with no sign of delay in Claude Code; `Remove hook` and confirm the file is byte-identical to the backup; `Not now` leaves the file untouched.
- **Done when**: the user's QA above passes, and the real `~/.claude/settings.json` was never touched during development.

## Boundaries (whole plan)

- Do NOT add a socket, a port, an `http` hook, a network call, or a dependency.
- Do NOT modify any file outside the app's own folder except through `ClaudeHookInstaller` after an explicit button press.
- Do NOT read, store, log or show any hook payload field other than the event name, the session id and the time.
- Do NOT change `TimerEngine`, `GamificationEngine`, `DailyStore`, XP rules or the Scrolling Pool.
- Do NOT add `needsYou` support for omp, or any promise of it.
- Do NOT use `NSAlert` or any modal for the consent.
- If a real Claude Code payload differs from the documented one (field names, event names, `session_id` no longer equal to the transcript file name), STOP and report the shape, not the content.
- If a slice does not match the code you find (drift since the commit stamp), STOP and report instead of improvising.
