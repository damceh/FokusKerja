<div align="center">
  <img src="docs/images/icon.png" alt="FokusKerja app icon" width="112" height="112">

  <h1>FokusKerja</h1>

  <p><strong>A menu-bar focus timer that nudges you off the feed while your coding agent works.</strong></p>

  <p>
    <img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-lightgrey?logo=apple&logoColor=white">
    <img alt="Swift 6.2+" src="https://img.shields.io/badge/Swift-6.2%2B-F05138?logo=swift&logoColor=white">
    <img alt="No dependencies" src="https://img.shields.io/badge/dependencies-none-brightgreen">
    <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-blue"></a>
  </p>
</div>

<p align="center">
  <img src="docs/images/mode-focus.png" alt="The FokusKerja popover: a 25-minute Focus timer, the daily goal bar, the four modes and the Quotas and Durations drawer" width="320">
</p>

<p align="center">
  <img src="docs/images/pill-focus.png" alt="The floating pill showing 25:00, Focus, 1.0x" width="224">
</p>

## Why I built this

Most of my day is spent next to a coding agent. I give it a task, and while it works I open Reels,
TikTok or YouTube Shorts "for a minute". Ten minutes later the agent is done, I'm not, and the day
has a hole in it.

I didn't want a blocker. Blockers get disabled. I wanted something that makes the habit **visible
and slightly expensive** while still leaving the choice to me. FokusKerja ("focus work" in
Indonesian) is that: a small timer in the menu bar that rewards focus and keeps an honest count of
how much time goes to scrolling.

## Features

- **Four modes**: Focus, Short Break, Coffee Time and Scrolling, each with its own duration.
- **Daily goal** (4 hours by default) with a progress bar, plus XP, levels and streaks.
- **A daily Scrolling allowance** (25 minutes by default) that is shared across the day, so every
  minute of scrolling is taken from the same pool.
- **Soft friction, not a lock.** Run past a Coffee or Scrolling timer and it counts up into
  *overtime*: you get one sound and one notification, the day stops being "clean", and XP drains.
  Your screen stays yours.
- **Two ways to see it.** A menu-bar popover for control, and a small floating pill that stays on
  top while you work.
- **English and Indonesian.** FokusKerja follows the system language and falls back to English.
- **Keyboard.** **⌃⌥F** opens or closes the popover from any app. It needs no extra permission, but
  macOS does not stop two apps from claiming the same combination, so if another app also uses
  ⌃⌥F, both will react. In the popover: **Space** starts, pauses or resumes (not while you are
  typing in the task field, and not in overtime), **⌘↩** is Back to Focus (overtime only), **⌘P**
  shows or hides the floating pill. Holding a key does not repeat the action.
- **Notifications when they matter.** FokusKerja asks for permission the first time you start a
  session, not when it launches. If notifications are off (refused, or allowed with alerts turned
  off), the popover says that overtime only plays a sound and offers **Open Settings**. The row
  stays until you dismiss it with ✕ or turn notifications back on; a dismissal is remembered.
- **Agent Bots (optional).** Turn on omp or Claude Code in **Quotas & Durations** to see when
  it's working or waiting for you. FokusKerja checks the last entry type in session files and
  never stores or shows conversation text. A finished turn during Scrolling or Coffee gets a
  hop, a sound and a notification, without changing your timer or XP.
  - **Needs you** is available for Claude Code only. When you enable Claude Code, choose
    **Not now** to keep passive status, or **Show changes** to review seven asynchronous hooks.
    Only **Add hook** and **Remove hook** back up and edit `~/.claude/settings.json`, and **Add hook**
    installs `claude-hook.sh` in `~/Library/Application Support/FokusKerja/`. The script records just the last event name,
    session ID and time per session in `agent-events/claude/` there.
  - A permission request or form changes the bot's pose and gets its own nudge during Scrolling
    or Coffee. It clears when Claude resumes or after ten minutes. To disconnect, open the drawer
    with Claude Code enabled, choose **Remove hook** and confirm. This backs up the file again
    and removes only FokusKerja's entries. The three newest backups stay next to `settings.json`;
    the script stays in the app's folder, so remove the hook before deleting the app. Turning off
    the bot alone doesn't remove the hook.
- **Native and quiet.** Menu-bar icon with a live countdown and Reduce Motion support. Everything is
  stored locally, and there is no telemetry. The only network request is **Check for Updates…**, and
  only when you choose it from the right-click menu (see [ADR 0003](docs/adr/0003-opt-in-update-check.md)).
- **The right-click menu.** About, Check for Updates…, Launch at Login (off until you turn it on),
  Remove All Data & Hook…, and Quit.

## A quick tour

Each mode has its own accent color, so you can tell at a glance what you're in. Above is Focus; the
other three are below. Durations and the daily allowance are adjustable from the **Quotas &
Durations** drawer at the bottom of the popover.

<table>
  <tr>
    <td align="center"><img src="docs/images/mode-short-break.png" alt="Short Break mode selected" width="240"><br><sub><b>Short Break</b></sub></td>
    <td align="center"><img src="docs/images/mode-coffee.png" alt="Coffee Time mode selected" width="240"><br><sub><b>Coffee Time</b></sub></td>
    <td align="center"><img src="docs/images/mode-scrolling.png" alt="Scrolling mode selected, with 25 minutes left today" width="240"><br><sub><b>Scrolling</b></sub></td>
  </tr>
</table>

The floating pill keeps the timer, the mode and your current multiplier on screen without taking
focus from whatever you're typing in.

<table>
  <tr>
    <td align="center"><img src="docs/images/pill-focus.png" alt="Pill in Focus mode" width="190"></td>
    <td align="center"><img src="docs/images/pill-short-break.png" alt="Pill in Short Break mode" width="190"></td>
    <td align="center"><img src="docs/images/pill-coffee.png" alt="Pill in Coffee Time mode" width="190"></td>
    <td align="center"><img src="docs/images/pill-scrolling.png" alt="Pill in Scrolling mode" width="190"></td>
  </tr>
</table>

## Download

1. Download `FokusKerja-<version>.dmg` from the
   [latest release](https://github.com/damceh/FokusKerja/releases/latest).
2. Check it: the release notes list the DMG's SHA-256, and `shasum -a 256 FokusKerja-<version>.dmg`
   must print the same value. Do this before you get past the warning below.
3. Open the DMG and drag **FokusKerja** into **Applications**.
4. Open the app. It lives in the menu bar and has no Dock icon.

To update later, right-click the menu-bar item and choose **Check for Updates…**, then repeat these steps.

> [!IMPORTANT]
> FokusKerja is not notarized by Apple, so macOS blocks it the first time. This is expected for an
> independent app.
>
> - **macOS 15 and later:** open the app once, dismiss the warning, then go to
>   **System Settings > Privacy & Security**, scroll to the message about FokusKerja and click
>   **Open Anyway**.
> - **macOS 14:** right-click the app and choose **Open**, then **Open** again.
> - **Any version, from Terminal:** after checking the DMG (step 2),
>   `xattr -dr com.apple.quarantine /Applications/FokusKerja.app` removes the quarantine flag, and
>   you can open the app normally.
>
> If you'd rather not, [build it from source](#build-from-source). It takes a minute.

Requires macOS 14 Sonoma or later. Tested on macOS 27 (Apple Silicon, M2).

## Uninstall

The quickest way: right-click the menu-bar item and choose **Remove All Data & Hook…**. If you added
the Claude Code hook, it offers to take it out first (you see what changes before it is edited),
then, after one more confirmation, deletes FokusKerja's data and quits. Then move `FokusKerja.app`
to the Trash.

If you choose **Continue Without Removing**, FokusKerja's data and the hook script are deleted but
the hook entry, if it is still there, stays in `~/.claude/settings.json`. Claude Code keeps calling the missing script,
which does nothing harmful, but the entry stays until you remove it yourself. It is better to take
the hook out first.

By hand:

1. **Remove the Claude Code hook first, if you added one.** Open the popover, open **Quotas &
   Durations** with Claude Code switched on, choose **Remove hook** and confirm. The hook entries
   live in `~/.claude/settings.json`, outside the app, so deleting the app does not remove them.
2. Quit FokusKerja (right-click the menu-bar item, then **Quit FokusKerja**) and move
   `FokusKerja.app` to the Trash.
3. Optional, to delete your XP, streaks, settings and the hook script:

   ```bash
   defaults delete com.fokuskerja.macos
   rm -rf ~/Library/Application\ Support/FokusKerja
   ```

macOS may keep a notification permission entry for FokusKerja in **System Settings >
Notifications** after the app is gone. It is harmless, and macOS removes it at its own pace.

## How it works

You pick a mode, set a task title if you like, and start the timer. Focus sessions add to your
daily goal and earn XP. Breaks are there to be used, within limits.

| Mode | At 00:00 | Counts toward |
|---|---|---|
| Focus | Session completes, XP is awarded | Daily goal |
| Short Break | Simply ends | Nothing |
| Coffee Time | Enters overtime | Nothing |
| Scrolling | Enters overtime | Today's Scrolling allowance |

**The rules, in short**

- **XP:** 10 per focus minute, multiplied by a *clean day* bonus of `1 + min(0.1 × streak days, 0.5)`.
  Stopping before 80% of the planned time earns nothing.
- **Overtime:** drains 15 XP per minute until you go back to Focus or snooze for 5 minutes. XP never
  drops below the start of your current level, and overtime never resets your streak.
- **Levels:** level *n* costs `500 × n` XP.
- **Streak:** +1 on each day you reach the daily goal. It resets only after more than one full
  calendar day without reaching it.

The full vocabulary is in [`CONTEXT.md`](CONTEXT.md).

## Built with

Swift 6.2 or later, SwiftUI and AppKit, built with Swift Package Manager. There are **no third-party
dependencies** and no Xcode project.

```mermaid
flowchart TB
    Timer["TimerEngine<br/>wall-clock"] --> State["SessionState"]
    Timer --> Feedback["FeedbackService<br/>sound + notification"]
    State --> Gamification["GamificationEngine<br/>XP, level, streak"]
    State --> Views["Popover and Pill views"]
    State <--> Store[("DailyStore<br/>UserDefaults JSON")]
```

A few decisions worth explaining:

- **The timer reads the clock, it doesn't count ticks.** Each session stores its start and target
  end dates, and the remaining time is derived from `Date.now`. A throttled timer or a sleeping
  laptop can't make it drift.
- **The menu-bar item is built by hand.** SwiftUI's `MenuBarExtra` can't be opened
  programmatically and gives little control over placement, fades and dismissal. FokusKerja owns an
  `NSStatusItem` and a non-activating `NSPanel` instead, so the popover opens under the item,
  fades in and out, grows downward only, and closes on Esc or an outside click without ever
  stealing focus from your editor.
- **The pill never takes focus.** It is a non-activating floating panel that joins every Space, so
  clicking it doesn't pull you out of what you were typing.
- **No SwiftUI scene at all.** The app starts from a plain `NSApplication`. Even an empty
  `Settings` scene opens a window at launch, which a menu-bar utility shouldn't have.
- **Time is injectable.** Engines take a clock, so tests move time forward and call `tick()`
  instead of sleeping.

### Design

The look is a restrained dark "graphite" glass, closer to Control Center than to a dashboard.

| | |
|---|---|
| **Surface** | `#1E1E20` at 78% over `.ultraThinMaterial`, a 1 pt top highlight, 0.5 pt hairline border, no inner shadows |
| **Geometry** | Concentric radii: 20 pt outer, 12 pt padding, 8 pt inner |
| **Type** | SF Pro, with `.monospacedDigit()` on every number so nothing jitters |
| **Motion** | Interruptible springs (response 0.25, damping 0.85), 0.97 press scale, no idle animation |
| **Accessibility** | Reduce Motion swaps springs for a short ease and press scaling for a dim |

Every token and edge case (long overtime, 80-character task titles, bright wallpapers) is written
down in [`DESIGN.md`](DESIGN.md).

## Build from source

Running the app needs macOS 14+. Building it needs the Swift 6.2+ toolchain, which means Xcode 26
or later (or the matching Command Line Tools).

```bash
git clone https://github.com/damceh/FokusKerja.git
cd FokusKerja
./scripts/run.sh
```

`run.sh` builds the package, assembles `dist/FokusKerja.app`, ad-hoc signs it and launches it. The
app has to run as a bundle, not a bare binary, for notifications and the menu-bar-only behavior to
work.

## Development

```bash
swift build     # compile
swift test      # unit tests (XCTest + Swift Testing)
./scripts/run.sh            # build, bundle and launch a debug app
./scripts/make-release.sh   # universal release build packed into dist/FokusKerja-<version>.dmg
```

The window you see when you open the DMG (background, icon positions, the first-launch steps) lives
in `scripts/dmg/`. After changing it, run `./scripts/dmg/regenerate-layout.sh` and commit
`background.tiff` and `DS_Store.template`; `make-release.sh` only copies them, so a release needs
no extra tool ([ADR 0006](docs/adr/0006-committed-dmg-layout.md)). The **Package** workflow builds the
DMG for pull requests that touch these files and attaches it to the run, so you can try it.

To publish a release: raise `CFBundleShortVersionString` in `Info.plist`, move the `[Unreleased]`
notes in `CHANGELOG.md` under the new version, merge to `main`, then push a tag that matches it:

```bash
git tag v0.3.0 && git push origin v0.3.0
```

The **Release** workflow tests the code, builds the DMG with the same script, and opens a **draft**
GitHub release with the DMG, its SHA-256 and the CHANGELOG notes. It fails if the tag and
`Info.plist` disagree. Review the draft and publish it.

```text
Sources/FokusKerja/
├── App/          entry point and AppDelegate
├── Core/         models, TimerEngine, GamificationEngine, DailyStore
├── DesignSystem/ tokens, glass, springs, Reduce Motion helpers
├── UI/           Popover, FloatingPill and menu bar views
└── Windowing/    status item, popover panel, floating pill panel
Tests/FokusKerjaTests/
```

Engine tests drive an injected clock; UI is checked by running the app against `DESIGN.md`.

Strings are in `Resources/Localizable.xcstrings` (English source, Indonesian translation). A new
user-facing string needs an entry there with its Indonesian text, or `swift test` fails; see
[ADR 0005](docs/adr/0005-hand-kept-string-catalog.md).

How Agent Bots and the Claude Code hook work is in [`docs/agent-bots.md`](docs/agent-bots.md),
decisions are in [`docs/adr/`](docs/adr/), and release history is in [`CHANGELOG.md`](CHANGELOG.md).
Contributor and agent conventions live in [`AGENTS.md`](AGENTS.md), and the vendored agent skills
under `.agents/` are credited in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

## Status and known limitations

Version `0.3.0`. It's a personal project built around my own workflow, so it may have rough edges on
other setups. Not yet verified:

- Multiple displays and the popover over full-screen Spaces
- Running with Reduce Motion turned on
- How the Indonesian text fits in the popover and the pill at every state (the layouts scale long labels down, but I have not looked at each one)
- macOS versions other than the one above (the installer window has only been seen on one macOS version and only in light mode; dark mode and macOS 14 and 15 have not been checked)
- Intel Macs: the DMG is universal, but it has only been run on Apple Silicon
- Launch at Login for the ad-hoc signed app installed from the DMG

Issues and notes are welcome.
