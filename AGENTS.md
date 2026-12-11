# Repository Guidelines

## Project Overview
FokusKerja: native macOS 14+ menu-bar focus timer. SwiftUI + AppKit, SwiftPM only (no `.xcodeproj`), zero third-party dependencies. Hybrid UI: menu-bar popover (`380×500 pt`) + non-activating floating pill (`224×48 pt`). Core loop: focus sessions → daily goal (default 4h) → XP/levels/streaks; non-focus modes (Short Break, Coffee, Scrolling) use **soft friction** (overtime count-up + XP drain, never a screen lock).

> **Status:** scaffold. Only `Sources/FokusKerja/App/FokusKerjaApp.swift` exists (a placeholder `MenuBarExtra`). Everything under "Planned Architecture" is the target layout, not existing code — create files there, don't assume they exist. No tests exist yet.

## Architecture & Data Flow
Planned (one-way data flow, `@Observable` engines injected via `@Environment`):

```
TimerEngine (wall-clock) ──► SessionState ──► GamificationEngine (XP/level/streak)
      │                           │                    │
      └──► FeedbackService        └──► Popover / Pill views (observe)
DailyStore (UserDefaults JSON, midnight reset) ◄── persists engine state
AppDelegate ► FloatingPanelController ► FloatingPillPanel (NSPanel) hosting FloatingPillView
```

## Key Directories
- `Sources/FokusKerja/App/` — `@main` entry, `AppDelegate` (panel lifecycle, notifications). *Exists: entry only.*
- `Core/Models|Engine|Persistence/` — `TimerMode`, `SessionState`, `GamificationState`; `TimerEngine`, `GamificationEngine`, `FeedbackService`; `DailyStore`. *Planned.*
- `Windowing/` — `FloatingPillPanel`, `FloatingPanelController`. *Planned.*
- `DesignSystem/` — `GraphiteTokens`, `GraphiteGlassModifier`, `SpringCurves`. *Planned.*
- `UI/Popover/`, `UI/FloatingPill/` — views per `DESIGN.md` component list. *Planned.*
- `scripts/run.sh` — build + bundle + launch. `dist/`, `.build/` are git-ignored outputs.

## Development Commands
```bash
swift build          # type-check/compile (debug → .build/debug/FokusKerja)
./scripts/run.sh     # swift build, assemble dist/FokusKerja.app, copy Info.plist,
                     # ad-hoc codesign, pkill old instance, open app
swift test           # no test target yet; add Tests/FokusKerjaTests + .testTarget in Package.swift first
```
No linter/formatter configured. After any code change you MUST run `swift build` and fix all warnings/errors.

## Code Conventions & Common Patterns
- **State:** `@Observable` (Observation framework), not `ObservableObject`/`@Published`. Inject with `@Environment`.
- **Timer accuracy (MUST):** store `sessionStartDate`/`targetEndDate`; derive remaining seconds from `Date.now`. Never rely on decrementing an `Int` tick (sleep/throttle drift).
- **Overtime:** at `00:00` of break/allowance → `.overtime`: sound + notification once, count up (`+00:01`), set `hasOvertimeToday = true`, drain 15 XP/min, until `Back to Focus` / `Snooze 5m`.
- **Gamification invariants:** 10 XP/focus-min × `cleanMultiplier = min(1.5, 1 + 0.1·streakDays)` (1.0 once overtime today); stop before 80% of planned → 0 XP; level cost `500·level`; XP drain floors at current level start (never de-level); overtime never resets streak; streak +1 once/day on reaching goal.
- **Floating pill:** `NSPanel` subclass, `styleMask [.borderless, .nonactivatingPanel]`, `level .floating`, `becomesKeyOnlyIfNeeded = true`, `collectionBehavior [.canJoinAllSpaces, .fullScreenAuxiliary]`, clear/non-opaque. Buttons must never steal focus.
- **Menu bar:** `MenuBarExtra` with `.menuBarExtraStyle(.window)`; live `.monospacedDigit()` countdown next to a monochrome template icon. `LSUIElement = true` in `Info.plist`.
- **UI (read `DESIGN.md` before any view):** concentric radii (20pt outer, 12pt padding, 8pt inner); `.monospacedDigit()` on every numeric readout; SF Pro via `Font.system`; no `GroupBox`/raw `Form`, no Material colors, no inner drop shadows; interruptible springs (`response 0.25, damping 0.85`), press scale 0.97; zero layout shift (fixed-height slots, `lineLimit(1)` + `minimumScaleFactor(0.75)` on long timers); force `.preferredColorScheme(.dark)` on glass.

## Important Files
- `Package.swift` — swift-tools 5.9, `.macOS(.v14)`, single `executableTarget` `FokusKerja` at `Sources/FokusKerja`.
- `Info.plist` — bundle id `com.fokuskerja.macos`, `LSUIElement`, min OS 14.0; copied into the bundle by `run.sh`.
- `DESIGN.md` — authoritative color/typography/spacing/motion tokens and break-UI edge cases.
- `Sources/FokusKerja/App/FokusKerjaApp.swift` — current entry point.

## Runtime/Tooling Preferences
- Swift 5.9+ toolchain, SwiftPM only; macOS 14+ APIs (Observation, `MenuBarExtra`). No Xcode project, no external packages, no web fonts.
- Bundle/sign via `scripts/run.sh` (ad-hoc `codesign --sign -`); the app must run as a bundle, not bare binary, for notifications/`LSUIElement`.

## Testing & QA
- No tests or CI yet. Prefer `swift test` with XCTest/Swift Testing once a test target is added; engines (`TimerEngine`, `GamificationEngine`) should take an injectable clock (`() -> Date`) so wall-clock, overtime, 80% threshold, level-floor and streak rules are testable without sleeping.
- UI verification: launch via `./scripts/run.sh` and check the menu-bar popover and pill visually against `DESIGN.md`.
