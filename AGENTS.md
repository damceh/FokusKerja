# Repository Guidelines

## Project Overview
FokusKerja: native macOS 14+ menu-bar focus timer. SwiftUI + AppKit, SwiftPM only (no `.xcodeproj`), zero third-party dependencies. Hybrid UI: menu-bar popover (`380×500 pt`) + non-activating floating pill (`224×48 pt`). Core loop: focus sessions → daily goal (default 4h) → XP/levels/streaks; Coffee and Scrolling use **soft friction** (overtime count-up + XP drain, never a screen lock); Short Break simply ends.

> **Status:** Stages 1–4 done (design system, models/engines/persistence, popover UI, floating pill + `AppDelegate`), plus motion polish, Hero Focus Ring menu bar glyph and the app-owned status item/popover panel.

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
- `Sources/FokusKerja/App/` — `@main` entry (`FokusKerjaMain`, plain `NSApplication`, no SwiftUI scene), `AppDelegate` (owns `TimerEngine`, `FeedbackService`, `FloatingPanelController`, `StatusItemController`, `PopoverPanelController`; does not ask for notification permission at launch, `TimerEngine.start()` does on the first session).
- `Core/App/` — `AppVersion`, `UpdateChecker` (the only network request), `LaunchAtLogin` over `LoginItemService` (`SMAppService.mainApp`), `AppDataEraser`. `App/` also holds `RemoveAllDataFlow`, `AppDialogs` (the `NSAlert`s) and `UpdateAlertContent`.
- `Core/Models|Engine|Persistence/` — `TimerMode`, `SessionState`, `GamificationState`; `TimerEngine`, `GamificationEngine`, `FeedbackService`; `DailyStore`.
- `Windowing/` — `GlobalHotKey` (Carbon, behind `HotKeyBackend`), `PopoverShortcut`, `FloatingPillPanel`, `FloatingPanelController` (visibility, drag, saved origin, entrance), `StatusItemController` (`NSStatusItem`: glyph + countdown, click toggles, right-click opens the menu built by `StatusItemMenuController`), `PopoverPanel`/`PopoverPanelController` (popover window: placement under the item, fades, top-edge resize, dismissal), `PopoverPlacement`, `PopoverDismissal`, `WindowFade`. `UI/MenuBar/` holds the glyph (`FocusRingGlyph`, `MenuBarGlyphState`, `MenuBarPresentation`).
- `Core/Agents/` — `AgentObserver` (watches omp and Claude Code session files, off until enabled), `AgentSettings` (opt-in per Agent). `UI/Agents/` — Agent Bot views and pixel art; `DesignSystem/Pixel/` — sprite renderer. See `CONTEXT.md` (Agents) and `docs/adr/0001`.
- `Core/Agents/Hooks/` — optional Claude Code permission events, settings editor, installer and consent state. See `docs/adr/0002-optional-claude-code-hook.md` and `docs/agent-bots.md`.
- `Resources/` — `AppIcon.icns` and `Localizable.xcstrings` (English + Indonesian).
- `docs/` — ADRs and technical references. User-visible changes go in `CHANGELOG.md` under `[Unreleased]`. `plans/` is a local, git-ignored working folder: once a plan ships, record the decision in an ADR and the behavior in `docs/` and the changelog.
- `DesignSystem/` — `GraphiteTokens`, `GraphiteGlassModifier`, `GraphiteProgressBar`, `SpringCurves`.
- `UI/Popover/` (+ `UI/Shared/TimeFormatting`) — popover views. `UI/FloatingPill/` — pill views; `PillPresentation` is the testable model of what the pill shows.
- `scripts/run.sh` — build + bundle + launch. `scripts/make-release.sh` — universal release build, ad-hoc sign, pack `dist/FokusKerja-<version>.dmg` (version from `Info.plist`). `scripts/release-notes.sh <version>` prints that version's `CHANGELOG.md` section. Pushing a `v*` tag runs `.github/workflows/release.yml` (tests, build, draft GitHub release); `RELEASE_TAG` makes `make-release.sh` fail when the tag and `Info.plist` version differ. `dist/`, `.build/` are git-ignored outputs.

## Development Commands
```bash
swift build          # type-check/compile (debug → .build/debug/FokusKerja)
./scripts/run.sh     # swift build, assemble dist/FokusKerja.app, copy Info.plist,
                     # ad-hoc codesign, pkill old instance, open app
swift test           # XCTest (engine edge cases) + Swift Testing (pill, controller)
```
No linter/formatter configured. After any code change you MUST run `swift build` and fix all warnings/errors.

## Code Conventions & Common Patterns
- **State:** `@Observable` (Observation framework), not `ObservableObject`/`@Published`. Inject with `@Environment`.
- **Timer accuracy (MUST):** store `sessionStartDate`/`targetEndDate`; derive remaining seconds from `Date.now`. Never rely on decrementing an `Int` tick (sleep/throttle drift).
- **Overtime:** only `Coffee` and `Scrolling` (`TimerMode.entersOvertime`) enter `.overtime` at `00:00`: sound + notification once, count up (`+00:01`), `isCleanDay = false`, drain 15 XP/min, until `Back to Focus` / `Snooze 5m`. `Short Break` just stops at `00:00` with completion feedback (no overtime, no drain).
- **Gamification invariants:** 10 XP/focus-min × `cleanMultiplier = 1 + min(0.1·streakDays, 0.5)` (1.0 once overtime today); stop before 80% of planned → 0 XP; level cost `500·level`; XP drain floors at current level start (never de-level); overtime never resets streak; streak +1 once/day on reaching goal; streak resets to 0 when more than one calendar day passes since the goal was last reached (`DailyStore.applyingDailyReset`).
- **Views:** read `TimerEngine` via `@Environment(TimerEngine.self)`; bind with `@Bindable`. Fixed-height slots inside the hero ring (46pt controls, 18pt XP delta) so state changes never shift layout.
- **Floating pill:** `NSPanel` subclass, `styleMask [.borderless, .nonactivatingPanel, .fullSizeContentView]`, `level .floating`, `becomesKeyOnlyIfNeeded = true`, `hidesOnDeactivate = false`, `collectionBehavior [.canJoinAllSpaces, .fullScreenAuxiliary]`, clear/non-opaque. Buttons must never steal focus. `NSHostingView` does not start background window drags, so the pill moves itself via a SwiftUI `DragGesture` (`FloatingPanelController.continueDrag`).
- **Menu bar & popover:** no `MenuBarExtra`; the app owns an `NSStatusItem` (`StatusItemController`) showing the Hero Focus Ring as a monochrome template glyph (overtime = closed ring, never color) next to a live `.monospacedDigit()` countdown. Its action fires on mouse-up and toggles `PopoverPanelController`, which hosts `PopoverHostView` in a `PopoverPanel` (`.borderless, .nonactivatingPanel`, `level .popUpMenu`, can become key, no shadow, dark appearance). Esc, a click outside and losing key close it; a press on the status item that closed it must not reopen it (`PopoverDismissal.isSameClick`). The panel grows downward only (`PopoverPlacement.resized`) in step with the quotas drawer. Pill ↔ popover: entering the pill closes the popover, `Expand` reopens it. `LSUIElement = true` in `Info.plist`.
- **Event monitors (MUST):** never read `NSEvent.keyCode`/`characters` on a non-key event inside a monitor. It raises, and AppKit silently drops the event (this once killed every click inside the popover).
- **Notifications:** permission is requested by `FeedbackService.prepare()`, which `TimerEngine.start()` calls, never at launch. `NotificationPermission` (re-read when the popover opens and when the app becomes active) drives the `NotificationHintRow`; a denial, or alerts switched off, shows it. Dismissal is stored and cleared once notifications work again.
- **Keyboard (`docs/adr/0004`):** the global ⌃⌥F is `GlobalHotKey` over Carbon `RegisterEventHotKey` (no Accessibility permission; a taken combination is logged, not fatal). Popover shortcuts are `PopoverShortcut`, handled by the popover's existing local key monitor only for key events in the popover's own window; Space is ignored while a text view is first responder, and does nothing in overtime (`PopoverShortcut.perform` consumes it); ⌘↩ only acts in overtime. Auto-repeat key-downs of a shortcut are consumed without acting (`PopoverShortcut.handle`). On Latin layouts ⌘P follows the typed letter, not the key position; layouts without Latin letters deliberately fall back to the key position. Do not use `.keyboardShortcut` for Space: a modifier-less key equivalent steals typing from text fields.
- **Localization (`docs/adr/0005`):** every user-facing string has an entry with an Indonesian translation in `Resources/Localizable.xcstrings`, and `LocalizationCatalogTests` fails if one is missing, stale or has different placeholders. A literal given straight to SwiftUI (`Text`, `Button`, `Label`, `.help`, `.accessibilityLabel`) localizes by itself. Anything else needs `String(localized:)`: a `String` parameter, a ternary, a model property, and all AppKit text (alerts, menu items, notifications). Interpolations become `%@` / `%lld` in the key (pass `AppVersion` as `.description`). The scripts compile the catalog into the `.app` (`xcstringstool compile`); never use SwiftPM `resources:` for it, since `Bundle.module` is not inside the `.app` and breaks `codesign`. Tests run with English because `Bundle.main` is not the app.
- **Network (MUST):** the only request is `UpdateChecker`, started by the user from the menu (`docs/adr/0003`). Add no other without a new ADR and a README change.
- **Status item menu:** About, Check for Updates…, Launch at Login (state always re-read from `SMAppService`, never stored; `.mixed` while approval is pending), Remove All Data & Hook…, Quit. "Remove All Data & Hook…" runs `RemoveAllDataFlow`: if the app's own receipt (`ClaudeHookStatus.hasInstallReceipt`, a record of an earlier install, not proof the hook is still there) says it added the hook, the user is offered removal in the drawer first (or can choose Continue Without Removing, which erases the app's data, including the hook script, but leaves the entry in `~/.claude/settings.json`; the command ends in `|| true`, so a missing script is harmless); then one confirmation, `AppDataEraser` (support folder, preferences, login item only), and `exit(0)` so nothing writes the state back. Only `ClaudeHookInstaller.remove` (the drawer's review branch, after its preview and button press) may edit `~/.claude/settings.json`; `AppDataEraser` touches only FokusKerja's own files.
- **Claude Code hook (MUST):** read `~/.claude/settings.json` only while Claude Code is enabled and the drawer is open in the visible popover (or while the user has requested removal from the menu, `ClaudeHookStatus.isRemovalRequested`). Only `ClaudeHookInstaller.install` / `remove` may edit another tool's config, after a preview and an explicit button press. Never store, log or display hook payload text: only the event name, session ID and timestamp may survive. omp stays passive. Development and tests use injected temporary paths and a temporary `HOME`, never real Claude settings or app support files.
- **UI (read `DESIGN.md` before any view):** concentric radii (20pt outer, 12pt padding, 8pt inner); `.monospacedDigit()` on every numeric readout; SF Pro via `Font.system`; no `GroupBox`/raw `Form`, no Material colors, no inner drop shadows; interruptible springs (`response 0.25, damping 0.85`), press scale 0.97; zero layout shift (fixed-height slots, `lineLimit(1)` + `minimumScaleFactor(0.75)` on long timers); force `.preferredColorScheme(.dark)` on glass.
- **Motion & structure:** animate with `.adaptiveAnimation(SpringCurves.x, value:)` and `.pressFeedback(isPressed:)`, never a raw `.animation(SpringCurves…)`, so Reduce Motion swaps springs for a short ease and press scaling for a dim (`withAnimation` sites resolve through `SpringCurves.resolved`). One primary type per file; extract `some View` members into `View` structs. Timer/format strings go through `TimeFormat` (`Duration`/`FormatStyle`, no `String(format:)`). The popover never grows past `PopoverLayout.maximumHeight` (720 pt); the quotas drawer's rows scroll beyond that. Agent Bots: the working loop runs only while the popover is visible (`PopoverVisibility`) and Reduce Motion is off; the Pill's bot loops only while its Agent is working and the pill is on screen (`PillEntranceModel.isPresented`), and no other pill element may loop; never read or keep transcript text (the classifier returns an enum).

## Important Files
- `Package.swift` — `swift-tools-version` 6.2 (Swift 6 language mode, strict concurrency; the compiler must be 6.2+), `.macOS(.v14)`, single `executableTarget` `FokusKerja` at `Sources/FokusKerja`.
- `Info.plist` — bundle id `com.fokuskerja.macos`, `LSUIElement`, min OS 14.0; copied into the bundle by `run.sh`.
- `DESIGN.md` — authoritative color/typography/spacing/motion tokens and break-UI edge cases.
- `Sources/FokusKerja/App/FokusKerjaMain.swift` — entry point. No SwiftUI `App`/scene: even an empty `Settings` scene opens a 900×450 window at launch.

## Runtime/Tooling Preferences
- Swift 6.2+ toolchain (Xcode 26+; `isolated deinit` needs it), SwiftPM only; macOS 14+ APIs (Observation, `NSStatusItem`). No Xcode project, no external packages, no web fonts.
- Bundle/sign via `scripts/run.sh` (ad-hoc `codesign --sign -`); the app must run as a bundle, not bare binary, for notifications/`LSUIElement`.

## Testing & QA
- Tests live in `Tests/FokusKerjaTests`. Existing XCTest files stay; new tests use Swift Testing (`@Test`, `#expect`). Engines take an injectable clock (`() -> Date`) and tests call `engine.tick()` after advancing it instead of sleeping; `FeedbackService` is subclassable so tests record events (`TestSupport.swift`). Run `swift test` after engine changes; UI is verified by launching `./scripts/run.sh`.
- UI verification: launch via `./scripts/run.sh` and check the menu-bar popover and pill visually against `DESIGN.md`.
- Window tests that fade the popover pass `dismissesOnResignKey: false`: a CI runner deactivates the app right after `show()`, so the "close on losing key" rule would otherwise close the popover mid-test. That rule has its own test, which posts `didResignKeyNotification`.
- Tests that need `UserDefaults` use `ScratchDefaults` and call `cleanUp()`. It stores the suite as a plist in the temporary directory on purpose: a named suite leaves an empty `fokuskerja.tests.<UUID>.plist` in `~/Library/Preferences` per test, and deleting it afterwards races with cfprefsd.
- Persisted models (`SessionState`, `GamificationState`) decode leniently via `decode(_:default:)`: give every new field a default so old saved data keeps loading. `DailyStore` copies undecodable data to `<key>.unreadable` before starting fresh. `DailyStorePersistenceTests` holds a frozen v0.2.0 JSON fixture; never regenerate it.
