# Agent Bots: technical reference

How FokusKerja knows what omp and Claude Code are doing, and how the optional Claude Code hook adds
"Needs you". Decisions and the options rejected live in
[ADR 0001](adr/0001-observe-agent-sessions-passively.md) and
[ADR 0002](adr/0002-optional-claude-code-hook.md), vocabulary in [`CONTEXT.md`](../CONTEXT.md), and
visuals and motion in [`DESIGN.md`](../DESIGN.md). This page covers how it works.

## Data flow

```mermaid
flowchart LR
    T["Transcript files<br/>omp, Claude Code"] --> O[AgentObserver]
    H["Hook event files<br/>Claude Code only"] --> O
    O --> R[AgentStateReducer]
    R --> S["AgentState per agent"]
    S --> U["Popover and pill bots"]
    S --> N[AgentNudger]
    N --> F["Tink, notification, bot hop"]
```

Code lives in `Sources/FokusKerja/Core/Agents/` (observer, reducer, classifier, nudge) and
`Core/Agents/Hooks/` (hook channel, editor, installer, consent state). Views are in `UI/Agents/`,
`UI/Popover/` and `UI/FloatingPill/`.

## Passive observation

Nothing is read until an agent is switched on. Each agent writes one JSONL file per session, one
folder level below its root.

| Agent | Root | Last message decides |
|---|---|---|
| omp | `~/.omp/agent/sessions` | `assistant` with `stopReason` `stop` is finished; `error` or `aborted` is stopped; any other assistant, `user` and `toolResult` are working |
| Claude Code | `~/.claude/projects` | `assistant` with `stop_reason` `end_turn` or `stop_sequence` is finished; `max_tokens` or `refusal` is stopped; any other assistant (null while streaming, `tool_use`) and `user` are working |

Rules that are easy to get wrong:

- Only the last classifiable message counts. Entries that are not messages (usage, titles, cost
  state, `last-prompt`) are skipped backwards.
- Claude Code subagent entries (`isSidechain`) are ignored.
- A Claude Code `user` entry whose string content starts with `<command-name>` or
  `<local-command-` is a built-in command (`/clear`, `/model`, `/plugin`) and is not a turn.
  Skills and `/init` are logged as `<command-message>` and do start one.
- The reader takes the last 64 KB, then 256 KB, then 1 MB, drops a first line cut mid-file and a
  half-written last line. A file read whole with no message is **idle** and counts as nothing.
  A tail with no message in 1 MB is **unknown** and counts as working.

`AgentStateReducer` merges sessions modified in the last 600 s (`liveWindow`):

1. any blocked session gives **Needs you**;
2. otherwise any working or unknown session gives **Working** (`×N` for several);
3. otherwise **Stopped** if the newest stopped session is newer than every finished one;
4. otherwise **Waiting for you** if any session finished;
5. otherwise **Asleep**.

`AgentObserver` watches the enabled roots with FSEvents (`NoDefer`, 0.1 s latency) and polls every
30 s so sessions age out. The first scan after enabling an agent is a baseline and fires no
transition. A generation counter discards scans that started under an older set of agents.

## Hook channel (Claude Code only)

The app adds seven `async` command hooks. The script `claude-hook.sh` is installed in
`~/Library/Application Support/FokusKerja/` and always exits 0.

| Event | Effect |
|---|---|
| `PermissionRequest`, `Elicitation` | starts Needs you |
| `PostToolUse`, `PostToolUseFailure`, `Stop`, `UserPromptSubmit`, `SessionEnd` | closing events: overwrite the session's file, so Needs you ends |

The script keeps only the event name, the session id and the Unix time, written atomically to
`agent-events/claude/<session id>.json` as `{"e":"…","s":"…","t":…}`. Anything else in the payload is
never read. The newest event wins because each session has one file. Hooks run async and can finish
out of order, so the script records the time it started and skips the write when the file already
holds a strictly newer event. Events within the same second resolve in completion order.

`FileSystemHookEventSource` accepts only a regular file of at most 1024 bytes whose name is a valid
session id (`[A-Za-z0-9_-]`, 1 to 128 characters) equal to the id inside, parsed strictly (exactly
three fields, no duplicate keys, integer time). It deletes event files older than 24 h on the first
Claude Code scan of each launch.

A session counts as **Needs you** when its latest event starts it, is under 600 s old, and the
transcript has not been written later than the event time plus 2 s. Resuming in the terminal,
a closing event, or ten minutes ends it.

## Editing `settings.json`

`ClaudeSettingsEditor` validates with `JSONSerialization` but splices the original UTF-8 bytes, so
key order, whitespace, numbers and strings outside our entries are never re-encoded.

- Each entry is `{"hooks":[{"type":"command","command":"\"$HOME/Library/Application Support/FokusKerja/claude-hook.sh\" 2>/dev/null || true","async":true}]}`,
  with no matcher. Ownership is decided by `FokusKerja/claude-hook.sh` appearing in a hook command.
- Installing is idempotent and keeps indentation and line endings. Removing deletes only our
  groups and refuses a group that mixes our command with someone else's.
- Every install is checked by removing the insertions again and comparing bytes with the input.
  An empty container the user already had survives the round trip through whitespace in our block
  (`{"hooks": [`, `[{ "type"`). Another tool that reformats the file erases that marker.
- Input is refused, never repaired: BOM, NUL, trailing commas, duplicate `hooks` or event keys, and
  a non-object `hooks`.

`ClaudeHookInstaller` makes the write transactional:

1. `preview()` records the file's identity and SHA-256; confirming with a stale preview fails.
2. It creates the backup exclusively (`O_EXCL`, mode 0600, then the original permissions) and a
   staged copy, and opens the settings, backup and staged paths with `O_NOFOLLOW_ANY`. The script
   path is checked for symbolic links the same way before it is written, but the write itself uses
   `FileManager`.
3. It swaps the staged file in with `renameatx_np(RENAME_SWAP)`, installs the script, and verifies
   the result.
4. On failure it swaps back only while the file still equals what it wrote, so another tool's
   save is never overwritten. Backups beyond the three newest are discarded after a success.
5. `repairScript()` restores `claude-hook.sh` when it is missing, an older managed version (header
   `v2` is current) or not executable, and leaves a locally edited or newer script alone. It never
   reads Claude's settings and runs at launch for a known installation.

## Consent card

`ClaudeHookStatus` reads `settings.json` only while Claude Code is enabled, the drawer is open and
the popover is visible. Phases: `unavailable`, `notInstalled`, `offered`, `installed`, `declined`,
`failed`. **Add hook** is enabled only after **Show changes**, and removal shows its edits before
**Confirm removal**. "Not now" and "installed" are remembered in `UserDefaults` under
`com.fokuskerja.macos.agents.claudeHook.{declined,installed}.v1`. If `~/.claude/settings.json`
does not exist, nothing is offered and the file is never created. When the drawer finds the hook
already installed, the app also restores its own `claude-hook.sh` if it is missing, so the card
never says "active" while Claude Code runs nothing.

## Nudge

`AgentNudgePolicy` fires while a Scrolling or Coffee session is running, for two reasons:
**finished** (working to waiting) and **needs you** (entering Needs you from any other state). Each
agent and reason has a 60 s cooldown. The result is `Tink`, one notification and a two-hop animation
of 4 pt, none of which touches the timer, XP or the Scrolling Pool. Reduce Motion removes the hop.

## Invariants

- Transcript text is never stored, logged or shown. The classifier returns an enum with no payload,
  and a test feeds it a sentinel string to prove it.
- Hook payload text never survives the script. Only the event name, session id and time do.
- Agent Bots and the hook make no network request and open no socket or listener. (The app's only
  request is the update check the user starts; see [ADR 0003](adr/0003-opt-in-update-check.md).)
- `~/.claude/settings.json` is not read unless Claude Code is enabled and the drawer is open (or the
  user chose **Remove All Data & Hook…**, which opens the drawer on the removal preview), and is
  written only by an explicit button press after a preview.
- Tests and manual QA use injected temporary paths or a temporary `HOME`, never real Claude files.

## Deliberately not built

Candidates rejected on frequency or purpose. Agents finish a turn tens of times a day.

- A menu bar glyph that reacts to state. It is the most-glanced surface and already carries the
  ring and the countdown.
- A celebration on every finished turn. The hop is kept only when it carries information (a
  Nudge). A routine finish is a silent pose change.
- Hover or click reactions on bots. They are not controls.
- Animating the `×N` count or the state text. They are readouts.
- Bots that walk around the popover.
- Pill bots that loop whenever visible. They loop only while their agent works.

## Testing and safe QA

```bash
swift build && swift test
swift test --filter ClaudeHook          # script, installer, consent state
swift test --filter ClaudeSettingsEditor
```

Round-trip a copy of real settings without touching the original (the copy must not be named
`settings.json`):

```bash
cp ~/.claude/settings.json /tmp/settings-copy.json
FOKUSKERJA_SETTINGS_COPY=/tmp/settings-copy.json swift test --filter RealSettingsCopyRoundTrip
```

For a live check, run `./scripts/run.sh`, enable Claude Code, use **Show changes** and **Add hook**,
trigger a permission prompt in `claude --permission-mode default`, then **Remove hook** and
`cmp` the file against a copy taken before.

## Known limits

- Passive observation cannot tell a killed CLI from a long silent turn, so Working can linger up
  to ten minutes. After a finished turn the bot reads Waiting for you until the window passes.
- A format change in an agent's transcript degrades its bot, usually to Asleep. If the last message
  of a live file can no longer be found within 1 MB, the bot reads Working.
- A Claude Code release that renames hook events or payload fields makes the script record
  nothing, and the bot falls back to the passive states.
- **Remove hook** never deletes `claude-hook.sh`. If the app is deleted while the entry is still in
  Claude's settings, Claude Code keeps calling the script, which only writes a few bytes into the
  app's folder. Remove the hook first.
