# 003 — Opt-in per Agent, plus an "Agents" strip with animated Bots in the popover

- **Status**: DONE
- **Commit**: 3411a5f
- **Severity**: MEDIUM
- **Category**: Missed opportunities (new feature, UI + settings + the one allowed loop)
- **Estimated scope**: ~7 new files, edits to `PopoverRootView.swift`, `QuotaRows.swift`/`QuotasDrawerView.swift`, `PopoverPanelController.swift`, `AppDelegate.swift`, `PopoverHostView.swift`, `DESIGN.md`, `AGENTS.md`, `README.md`

Depends on: **001** (observer), **002** (bots). Read `CONTEXT.md` "Agents" and ADR 0001 first.

## Problem

Nothing lets the user turn agent observation on, and nothing shows an Agent State. Two product decisions fix the shape:

1. **Opt-in per Agent**, off by default. The feature reads files owned by other tools, so the user must switch it on knowingly, with one sentence saying exactly what is read.
2. **Where it shows in the popover.** The popover is opened occasionally, so it is the one place a looping animation is cheap. A fixed-height strip sits between the mode grid and the drawer, and only exists when at least one Agent is enabled (so users who never opt in see no change at all).

Current popover composition (`Sources/FokusKerja/UI/Popover/PopoverRootView.swift:25-41`):

```swift
VStack(spacing: 0) {
    VStack(spacing: Graphite.gapMD) {
        HeaderTelemetryView(isPillVisible: isPillVisible, onTogglePill: onTogglePill, onOpenSettings: toggleDrawer)
        HeroRingView()
        TaskSlotView()
        ModeGridView()
    }
    .padding([.top, .horizontal], Graphite.popoverPadding)

    Spacer(minLength: 0)

    QuotasDrawerView(isExpanded: isDrawerExpanded, onToggle: toggleDrawer)
}
```

The drawer already reveals `QuotaRows()` (five stepper rows) by animating a measured height (`Sources/FokusKerja/UI/Popover/QuotasDrawerView.swift:39-52`); the opt-in toggles live inside it, below the steppers, because settings are a rare interaction.

## Target

**Settings.** `AgentSettings` (`@Observable @MainActor`), persisted as a `[String]` of `AgentKind.rawValue` under `UserDefaults` key `com.fokuskerja.macos.agents.enabled.v1` (same style as `DailyStore.defaultKey`). Default empty. Changing it calls `agentObserver.setEnabled(_:_:)` (plan 001).

**Drawer rows.** A group below `QuotaRows` inside the same revealed region:

- caption (`Graphite.Typography.statusMicro`, `Graphite.textMuted`): `Agent Bots (optional)`
- one `Toggle` row per `AgentKind` (`title`, system switch style, tint = that species' body color)
- one caption line under the rows: `Reads only whether an agent is working or has finished. Conversation text is never stored or shown.` (must stay true; see ADR 0001)

The drawer's title stays `Quotas & Durations` for now (README screenshots show it); renaming is out of scope.

**Strip.** `AgentsStrip`, shown only when `agentSettings.enabled` is non-empty; fixed height **52 pt** (36 pt bot + 8 pt padding on each side), card background `Graphite.card`, radius `Graphite.innerRadius` (8), horizontal padding 8, two equal columns when two Agents are enabled, one column otherwise. Each column is an `AgentBotCell`: `AgentBotView(kind:, pose:, cell: 3)` (36×36 pt, integer cell) on the left, then two lines of text with fixed line heights so nothing shifts: name (`labelMD`, `textPrimary`) and state text (`statusMicro`, `textTertiary`): `Asleep`, `Working` (append ` ×2` for `.working(sessions: 2)`, `.monospacedDigit()`), `Waiting for you`, `Stopped`.

State → pose: `.asleep → sleep`, `.working → workA/workB`, `.waiting → done`, `.stopped → stopped`.

**Motion (every value from `SpringCurves`; nothing invented):**

| What | Motion | Why |
| --- | --- | --- |
| Pose change (state changed) | opacity crossfade between the old and new bot, `SpringCurves.hoverCrossfade` (`easeInOut 0.15 s`) | State indication |
| Working loop | alternate `workA`/`workB` every **0.25 s** with **no easing** (hard frame swap: pixel art), only while the popover is on screen **and** the state is `.working` **and** Reduce Motion is off | State indication; the popover is occasional-frequency |
| Strip appears/disappears when the user toggles the first/last Agent | the drawer's existing mechanism: wrap the toggle in `withAnimation(SpringCurves.drawerReveal)` (`spring 0.3 / damping 1.0`) so the strip's height and the window height follow `PopoverRootView.toggleDrawer`'s pattern | Preventing a jarring change; rare |
| Reduce Motion | no loop (static `workA`), crossfade becomes `SpringCurves.reducedMotion` automatically through `.adaptiveAnimation` | Accessibility |

No other motion: no hover wiggle, no idle breathing, no entrance bounce on bots.

**Loop only while visible.** Add `PopoverVisibility` (`@Observable @MainActor`, `var isVisible = false`). `PopoverPanelController.show()` sets it true and `hide()` sets it false (the controller already has the two entry points: `PopoverPanelController.swift:79`, `:100`). Inject it via the environment through `PopoverHostView`. The loop uses `TimelineView(.periodic(from: .now, by: 0.25))` and is only instantiated when `visibility.isVisible && state is working && !reduceMotion`; otherwise the bot is a plain static view (no timeline exists, so no wakeups).

**Docs that must change in this plan** (the rule "zero idle loops" is deliberately relaxed):

- `DESIGN.md:158`: replace `and **zero idle loops**.` with `and **no loops while you are meant to be focusing**. The only repeating motion is the Agent Bot's two-frame working loop, and only while the popover is open.` Add the new tokens/rules to the `motion:` block (`agent-bot-loop: 0.25s step, popover-visible only`) and a short "Agent Bots" section (species, 12×12 grid, integer cell sizes 2 pt Pill / 3 pt Popover, colors from plan 002).
- `AGENTS.md`: under "Motion & structure" add: `Agent Bots: the working loop runs only while the popover is visible and Reduce Motion is off; never add a loop to the Pill.`
- `README.md`: add to Features: `**Agent Bots (optional).** Small pixel characters show whether omp or Claude Code is working or waiting for you. It is off until you turn it on, reads only the kind of the last entry in the agent's own session file, and never stores or shows conversation text.` Keep the existing "no network access, no telemetry" line (still true: nothing here opens a socket).

## Repo conventions to follow

- Views read engines with `@Environment(Type.self)`; bind with `@Bindable` (`HeroRingView`, `QuotaRows`).
- Animate with `.adaptiveAnimation(SpringCurves.x, value:)`, never a raw `.animation(SpringCurves…)`; `withAnimation` sites use `SpringCurves.resolved(_, reduceMotion:)` (`PopoverRootView.swift:59`).
- Fixed-height slots so state changes never shift layout (`HeroRingView` controls = 46 pt, XP delta = 18 pt).
- Extract every `some View` member into its own `View` struct, one primary type per file.
- Colors only from `Graphite` tokens; radii: 20 outer / 12 padding / 8 inner.

## Steps

1. `Core/Agents/AgentSettings.swift` + persistence + wiring to `AgentObserver.setEnabled` (load at launch; apply immediately on change). Put the instance in `AppDelegate` next to `agentObserver`.
2. `UI/Popover/PopoverVisibility.swift`; set it from `PopoverPanelController`; inject through `AppDelegate.makePopoverContent` → `PopoverHostView` → `.environment(...)`.
3. `UI/Agents/AgentPresentation.swift`: pure mapping `AgentState → (pose(frame:), title)` with the state text above (testable without views).
4. `UI/Agents/AgentBotCell.swift` and `UI/Agents/AgentsStrip.swift` per Target (crossfade via `.id(pose)` + `.transition(.opacity)` inside an `.adaptiveAnimation(SpringCurves.hoverCrossfade, value: pose)` container; the loop via the conditional `TimelineView`).
5. `UI/Popover/AgentToggleRows.swift` and add it below `QuotaRows()` inside the drawer's revealed region (`QuotasDrawerView.swift`, inside the measured block so `rowsHeight` includes it).
6. In `PopoverRootView`, insert `if !agentSettings.enabled.isEmpty { AgentsStrip() }` after `ModeGridView()`; wrap the toggle mutation in `withAnimation(SpringCurves.resolved(SpringCurves.drawerReveal, reduceMotion: reduceMotion))`. The strip adds 52 + 12 pt; the existing `onChange(of: contentHeight)` grows the window immediately and the next `toggleDrawer` completion shrinks it; confirm removing the last Agent does not leave a visible gap (the extra window height is transparent).
7. Update `DESIGN.md`, `AGENTS.md`, `README.md` as listed.
8. Tests (Swift Testing): `AgentPresentationTests` (every state → pose/title, `×2` suffix, Reduce-Motion frame is always `workA`); `AgentSettingsTests` (default empty, persists, toggling calls the observer); extend `ReduceMotionTests` only if it asserts motion tokens.

## Boundaries

- Do NOT touch the Pill (plan 004), `TimerEngine`, `GamificationEngine`, `FeedbackService`.
- Do NOT add a loop anywhere except the popover Bot, and never one that runs while the popover is hidden.
- Do NOT show session names, paths, prompts or any text read from a session file.
- Do NOT enable any Agent by default and do NOT migrate existing users into it.
- If the strip pushes the popover past the screen's visible height on small displays, STOP and report with the numbers rather than shrinking sprites.

## Verification

- **Mechanical**: `swift build` clean; `swift test` fully green.
- **Feel check** (run `./scripts/run.sh`):
  - With both Agents off the popover is pixel-identical to today (compare with `docs/images/mode-focus.png`).
  - Turn on omp in the drawer while an omp session is working: the strip grows in with the drawer spring, no overshoot, the glass edge never flickers; the Bot loops at a calm four frames per second.
  - Close and reopen the popover: the loop restarts only while it is open (check Activity Monitor: FokusKerja at ~0 % CPU with the popover closed).
  - Flip a state (end the omp turn): the Bot crossfades in 150 ms; spamming toggles never restarts an animation from zero.
  - System Settings → Accessibility → Display → Reduce Motion on: Bots are static `workA`, state changes are a short fade.
  - Slow-motion the capture (QuickTime screen recording, step frame by frame) and confirm no frame shows a half-drawn or blurry pixel.
- **Done when**: opt-in works and persists across relaunch, the strip is hidden for opted-out users, CPU is idle with the popover closed, docs updated, tests pass.
