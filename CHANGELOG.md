# Changelog

All notable changes to FokusKerja are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/). The version number is the one in
`Info.plist`.

## [Unreleased]

### Added

- **Agent Bots, opt in per agent.** Small pixel characters show what omp (Orbit) and Claude Code
  (Ember) are doing: working, waiting for you, stopped or asleep. Nothing is read until an agent is
  switched on in the Quotas & Durations drawer. State comes from the kind of the last entry in each
  session file (`~/.omp/agent/sessions`, `~/.claude/projects`); message text is never kept. See
  [ADR 0001](docs/adr/0001-observe-agent-sessions-passively.md).
- **Pixel sprite renderer.** 12×12 grids defined in code and drawn with `Canvas`, two original
  species, no image assets.
- **Bots in the popover and the pill.** The drawer lists both agents with a switch each; the pill
  shows up to two bots (one while in overtime). A working bot loops two frames only while the
  popover is visible, or while the pill is on screen and its agent is working. Reduce Motion turns
  the loop and the hops off.
- **Nudge.** When an agent finishes a turn during Scrolling or Coffee, its bot hops twice, `Tink`
  plays and one notification is posted, at most once a minute per agent and reason. A nudge never
  changes the timer, XP or the Scrolling Pool.
- **"Needs you" for Claude Code.** An optional hook reports permission requests and elicitations
  as they happen. The bot gets its own pose (wide eyes and a yellow `!`) and the same nudge rules.
  The app adds the hook only after an in-app card that shows the exact edits and the backup name.
  See [ADR 0002](docs/adr/0002-optional-claude-code-hook.md).
- **Safe settings editing.** The installer backs up `~/.claude/settings.json` as
  `settings.json.fokuskerja-backup-<UTC timestamp>` (the three newest are kept), edits the file as
  text so unrelated bytes stay untouched, refuses to write if the file changed after the preview,
  and rolls back only its own write. Removal restores the original bytes and previews its edits too.
- [`docs/agent-bots.md`](docs/agent-bots.md), a technical reference for the observer, the hook
  channel and the installer, plus the Agents glossary in [`CONTEXT.md`](CONTEXT.md).

### Changed

- The pill bot's frame swap runs in Core Animation instead of `TimelineView`, saving about 4.6
  CPU points while it animates.
- `DESIGN.md`: "zero idle loops" now reads "no loops while you are meant to be focusing".

### Fixed

- Agent state changes no longer arrive up to a second late. File events use `NoDefer` with a 0.1 s
  latency, so the first change after a quiet spell shows in about 12 ms (it took 0.01 to 1.0 s).
- `README.md` and `AGENTS.md` said the package builds with Swift 5.9+. It has needed Swift 6.2 or
  later (Xcode 26 or later) since 0.1.0, because the engine and window controllers use
  `isolated deinit`. Running the app still needs only macOS 14.
- A session that has not started a turn no longer shows Working for ten minutes. A Claude Code
  session holding only `/clear`, and an omp session opened without a prompt, were both counted as
  working. Built-in slash commands (`/clear`, `/model`, `/plugin`) are now ignored as turns, while
  skills and `/init` still start one.
- Switching one agent off during a scan no longer leaves the other agent's state out of date for up
  to 30 seconds.
- Claude Code hooks that finish out of order can no longer replace a newer event with an older one
  (hook script v2; an installed script is upgraded automatically).
- The hook script is restored when it is missing or not executable, at launch and when the drawer
  finds the hook installed, so the drawer no longer says "Needs-you hook active" while nothing runs.

## [0.1.0] - 2026-12-13

Initial release: a menu-bar focus timer with a floating pill, a daily goal, XP, levels and
streaks. Coffee and Scrolling sessions use soft friction (overtime count-up and XP drain) and never
lock the screen.

[Unreleased]: https://github.com/damceh/FokusKerja/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/damceh/FokusKerja/releases/tag/v0.1.0
