# Changelog

All notable changes to FokusKerja are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/). The version number is the one in
`Info.plist`.

## [Unreleased]

## [0.3.0] - 2026-12-16

A release about the parts around the timer: a fuller menu-bar menu, keyboard shortcuts, English and
Indonesian, a designed installer, and safer handling of your saved progress.

### Added

- **A designed installer window.** Opening the DMG now shows a Graphite window with the logo's
  ring, a drag path from the app to Applications, and the first-launch steps for the unnotarized
  app (System Settings › Privacy & Security › Open Anyway, or right-click › Open on macOS 14), each
  in English with an Indonesian line. The mounted volume wears the app icon. See
  [ADR 0006](docs/adr/0006-committed-dmg-layout.md).
- **Indonesian.** FokusKerja now speaks Bahasa Indonesia as well as English, following the system
  language (English for any other language). Menus, the popover, the pill, alerts and notifications
  are all translated. The strings live in `Resources/Localizable.xcstrings`, and tests fail when
  one is missing or out of date ([ADR 0005](docs/adr/0005-hand-kept-string-catalog.md)).
- **Keyboard shortcuts.** **⌃⌥F** opens or closes the popover from any app. It needs no extra
  permission; macOS does not stop another app from claiming the same combination, in which case
  both react ([ADR 0004](docs/adr/0004-carbon-global-shortcut.md)). In the popover, **Space** starts,
  pauses or resumes (never while you type in the task field, and it does nothing in overtime),
  **⌘↩** is Back to Focus (overtime only) and **⌘P** shows or hides the pill. Holding a key does
  not repeat the action. Tooltips show the shortcuts.
- **A hint when notifications are off.** If notifications are denied, or allowed without alerts,
  the popover says that overtime only plays a sound, with a button that opens System Settings. It
  stays until you dismiss it or turn notifications back on.
- **A fuller right-click menu** on the menu-bar item: About FokusKerja, Check for Updates…, Launch
  at Login, Remove All Data & Hook…, and Quit (⌘Q).
  - **Check for Updates…** makes one request to GitHub, only when you choose it, and offers the
    release page when a newer version exists. It never downloads or installs anything. This is the
    app's only network request ([ADR 0003](docs/adr/0003-opt-in-update-check.md)).
  - **Launch at Login** uses the system login item (off until you turn it on). The checkmark
    always follows System Settings > General > Login Items.
  - **Remove All Data & Hook…** offers to remove the Claude Code hook first if FokusKerja added
    one (you review the change in the drawer, as before), then asks once more, deletes your XP,
    streaks, settings and the hook script, and quits. If you choose Continue Without Removing,
    the hook entry, if it is still there, stays in `~/.claude/settings.json`.
- A **Release** workflow: pushing a `v*` tag tests the code, builds the universal DMG and opens a
  draft GitHub release with the DMG, its SHA-256 and the notes from this file. It refuses a tag
  that does not match the version in `Info.plist`.
- An **Uninstall** section in the README (including removing the Claude Code hook first), and a
  Terminal alternative for opening the unnotarized app.

### Changed

- FokusKerja no longer asks for notification permission the moment it launches. It asks the first
  time you start a session, when it is clear what the notification is for.
- Saved progress (XP, level, streak, today's focus time and your settings) now loads even when a
  future version adds new fields to it. Before, a single added field would have reset everything
  to zero without a word.
- If saved data ever cannot be read, FokusKerja keeps a copy of it before starting fresh, and logs
  the reason, instead of silently overwriting it. The first copy is
  `com.fokuskerja.macos.state.v1.unreadable` in its preferences and is never overwritten. A
  later, different failure goes to `com.fokuskerja.macos.state.v1.unreadable.latest`, which keeps
  only the newest such copy.
- The app bundle now declares its category (Productivity) and a copyright line. The copyright
  line is what Finder's Get Info and the standard About panel display.
- The package builds in the Swift 6 language mode.
- The release script checks that the DMG holds both Apple Silicon and Intel code, verifies the
  DMG, and no longer uses the deprecated `codesign --deep`.

### Fixed

- Running the tests on a Mac set to a region with a decimal comma (such as Indonesia) no longer
  fails: six tests assumed a decimal point (`1.0×`). Developer machines only; the app itself
  already showed `1,3×` there and was never affected.
- Running the test suite no longer leaves an empty `fokuskerja.tests.<UUID>.plist` file in
  `~/Library/Preferences` for every test (about 35 per run). Developer machines only; the shipped app was
  never affected. If you ran the tests before, delete the leftovers with
  `rm ~/Library/Preferences/fokuskerja.tests.*.plist`.

## [0.2.0] - 2026-12-15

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
- Continuous integration that builds and tests every pull request on `macos-26`, and a pull
  request template.

### Fixed

- `README.md` and `AGENTS.md` said the package builds with Swift 5.9+. It has needed Swift 6.2 or
  later (Xcode 26 or later) since 0.1.0, because the engine and window controllers use
  `isolated deinit`. Running the app still needs only macOS 14.

## [0.1.0] - 2026-12-13

Initial release: a menu-bar focus timer with a floating pill, a daily goal, XP, levels and
streaks. Coffee and Scrolling sessions use soft friction (overtime count-up and XP drain) and never
lock the screen.

[Unreleased]: https://github.com/damceh/FokusKerja/compare/v0.3.0...HEAD
[0.3.0]: https://github.com/damceh/FokusKerja/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/damceh/FokusKerja/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/damceh/FokusKerja/releases/tag/v0.1.0
