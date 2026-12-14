# 004 — Show up to two Agent Bots in the Pill without moving anything

- **Status**: DONE
- **Commit**: 3411a5f
- **Severity**: MEDIUM
- **Category**: Missed opportunities (new feature, UI; static poses only, no loops)
- **Estimated scope**: 2 new files, edits to `PillTrailingSlot.swift`, `FloatingPillView.swift`, `PillPresentation`-adjacent tests, `FloatingPillTests.swift`

Depends on: **001**, **002**, **003** (opt-in + `AgentSettings` + `AgentPresentation`).

## Problem

The Pill is visible the whole time a session runs, i.e. exactly when the user should be focusing. It is the highest-frequency surface in the app, so Bots here must be glanceable and silent: **static poses that change only when the Agent State changes, never a loop** (decided; see `plans/motion-gate-report.md`).

The Pill is a fixed 224×48 pt capsule with no free space except inside the 80×24 pt trailing slot, which is mostly empty in the idle state because the progress ring is 16 pt (plus 4 pt padding). Current slot (`Sources/FokusKerja/UI/FloatingPill/PillTrailingSlot.swift:23-41`):

```swift
ZStack(alignment: .trailing) {
    if isOvertime {
        PillOvertimeFocusButton()
            .transition(recoveryTransition)
    } else {
        ZStack(alignment: .trailing) {
            PillProgressRing(progress: progress, tint: tint, isSessionActive: isSessionActive)
                .padding(.trailing, 4)
                .opacity(isHovering ? 0 : 1)
            PillHoverControls(onExpand: onExpand)
                .opacity(isHovering ? 1 : 0)
                .allowsHitTesting(isHovering)
        }
        .transition(.opacity)
    }
}
.frame(width: Self.width, height: 24, alignment: .trailing)
.adaptiveAnimation(SpringCurves.hoverCrossfade, value: isHovering)
.adaptiveAnimation(SpringCurves.stateChange, value: isOvertime)
```

Measured room: normal state leaves 80 − 20 = **60 pt** left of the ring (two 24 pt Bots + 4 pt gap = 52 pt fit). In overtime the `Focus` button is about 56 pt wide (`PillOvertimeFocusButton`: 12 pt horizontal padding, 12 pt semibold text), leaving **24 pt** (one Bot, exactly). On hover the three 24 pt controls fill the whole slot.

## Target

`PillAgentBots` (new view) renders at the **leading** side of the trailing slot, never changing the slot's size:

- Which Bots: every enabled Agent whose state is **not `.asleep`**, in `AgentKind.allCases` order. None → nothing is drawn and no space is reserved by the view (the slot is fixed anyway).
- Size: `AgentBotView(cell: 2)` = **24×24 pt**, 4 pt gap.
- Overtime: at most **one** Bot, the Agent most relevant to the user: `.waiting` first, then `.working`, then `.stopped`; ties by `AgentKind.allCases` order. (The nudge in plan 005 uses this slot.)
- Pose: `.working → workA` always (static; **never alternate**), `.waiting → done`, `.stopped → stopped`.
- Hover: the Bots fade out with the same opacity binding the ring uses (`isHovering ? 0 : 1`) while the controls fade in; `allowsHitTesting(false)` always.
- Accessibility: one `accessibilityElement(children: .ignore)` per Bot with label `"omp is working"`, `"Claude Code is waiting for you"` etc.; the text comes from `AgentPresentation` (plan 003).

**Motion (all from `SpringCurves`):**

| What | Motion | Why |
| --- | --- | --- |
| Bot pose changes | opacity crossfade, `SpringCurves.hoverCrossfade` (`easeInOut 0.15 s`) | State indication, tens of times a day at most, so near-imperceptible |
| Bot appears/disappears (agent goes live / asleep) | `.opacity.combined(with: .scale(scale: 0.9, anchor: .trailing))` via `.adaptiveAnimation(SpringCurves.stateChange, value: <set of visible kinds>)`; plain fade under Reduce Motion (same pattern as `recoveryTransition`, `PillTrailingSlot.swift:18-20`) | Preventing a jarring change |
| Hover | the existing `SpringCurves.hoverCrossfade` | Existing behavior |

No loop, no bounce, no per-turn celebration in the Pill. The only extra Pill motion is plan 005's single hop, and only when its condition holds.

## Repo conventions to follow

- Zero layout shift: the slot is `.frame(width: 80, height: 24, alignment: .trailing)`; add the Bots inside the existing `ZStack` so nothing resizes. See `PillTrailingSlot.swift:40`.
- `PillPresentation` stays the testable model of what the Pill shows (`Sources/FokusKerja/UI/FloatingPill/PillPresentation.swift`); put the Bot selection logic in a pure function next to it (`PillAgentBots.visibleBots(states:, isOvertime:)`) and test it like `Tests/FokusKerjaTests/PillPresentationTests.swift`.
- Read engines/settings via `@Environment`; the Pill is hosted separately from the popover, so `FloatingPanelController.makePanelIfNeeded` (`Windowing/FloatingPanelController.swift:118`) must pass the same `AgentObserver`/`AgentSettings` into its `FloatingPillView` `.environment(...)`.

## Steps

1. Pure selection function + `PillAgentBots` view per Target (one primary type per file).
2. Edit `PillTrailingSlot`: add the Bots in both branches (normal: left of the ring; overtime: left of the `Focus` button, at most one), with the hover opacity and transitions above. Do not change `Self.width` or heights.
3. Thread `AgentObserver` and `AgentSettings` into the Pill's environment in `FloatingPanelController` / `AppDelegate`.
4. Tests: `visibleBots` → none when nothing enabled or all asleep; two when both live; exactly one in overtime with the priority order above; `.working` always maps to the static `workA`; extend `FloatingPillTests` only if it enumerates the slot's children.
5. Update `DESIGN.md` §2 "Compact Floating Pill": add the Bot zone (`60 pt` normal / `24 pt` overtime, `24 × 24 pt` Bots).

## Boundaries

- Do NOT add any repeating animation, timer or `TimelineView` to the Pill.
- Do NOT change the Pill's size, text stack, dot, or hover controls.
- Do NOT draw Bots for Agents the user has not enabled, or for `.asleep` Agents.
- If a Bot would overlap the `Focus` button in overtime (measure on screen), STOP and report; do not shrink below `cell = 2`.

## Verification

- **Mechanical**: `swift build` clean; `swift test --filter Pill` and full `swift test` green.
- **Feel check**:
  - Idle with no Agents enabled: Pill identical to `docs/images/pill-focus.png`.
  - Enable omp while it works: a 24 pt Bot fades/scales in from the trailing side in ≈250 ms, the timer digits never move (record the screen and flip frames to confirm).
  - Hover the Pill: Bots fade while the three controls fade in over 150 ms; move away and it reverses; no jitter if you flick in and out quickly (interruptible).
  - Force overtime (Scrolling 0m left → Start): exactly one Bot beside the `Focus` button, not touching its edge.
  - Reduce Motion: Bots appear with a fade only.
  - Activity Monitor: no extra wakeups from the Pill while idle.
- **Done when**: Bots show and hide correctly for every state combination in the tests, layout never shifts, and `DESIGN.md` documents the zone.
