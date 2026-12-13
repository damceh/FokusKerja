# Motion gate report: Agent Bots

Method: `find-animation-opportunities`. Every candidate motion for the Agent Bots feature was run through the four-question gate (frequency, purpose, speed, function). Values come from the existing `SpringCurves` tokens in `Sources/FokusKerja/DesignSystem/SpringCurves.swift`; nothing new is invented except the two nudge constants. Commit stamp: `3411a5f`.

Frequency evidence from this machine: one omp session today contains 24 finished turns (`stopReason: "stop"`) and 142 tool-use turns; a heavy day is tens of finished turns per agent, so "agent finished" is a **tens-per-day** event, not a rare one. That single fact drives most of the rejections below.

## Part 1: Opportunities that survive

| # | Location | Today | Purpose | Frequency | Suggested motion |
| --- | --- | --- | --- | --- | --- |
| 1 | Pill and Popover Bot pose (`AgentBotCell`, `PillAgentBots`) | No Bots | State indication | Tens/day (state changes) | Opacity crossfade only, `SpringCurves.hoverCrossfade` = `easeInOut 0.15 s`; `.adaptiveAnimation` so Reduce Motion keeps the same short ease |
| 2 | Pill Bot appears/disappears (agent goes live or asleep) | No Bots | Preventing a jarring change | Tens/day | `.opacity.combined(with: .scale(scale: 0.9, anchor: .trailing))` with `SpringCurves.stateChange` (`spring 0.25 / 0.85`); plain fade under Reduce Motion (pattern at `PillTrailingSlot.swift:18-20`) |
| 3 | Popover Bot working loop | No Bots | State indication | Occasional (popover is opened, not watched) | Two frames (`workA`/`workB`) swapped every **0.25 s**, no easing (pixel art), instantiated only while the popover is visible AND the state is working AND Reduce Motion is off; static `workA` otherwise |
| 4 | Agents strip appears/disappears in the popover | No strip | Preventing a jarring change | Rare (only when the user opts an Agent in/out) | `SpringCurves.drawerReveal` (`spring 0.3 / damping 1.0`), same mechanism as the quotas drawer so the window height follows |
| 5 | Nudge hop on the Pill Bot (and the popover Bot if open) | No signal | Feedback + delight | Rare (only when an agent finishes while Scrolling/Coffee runs, 60 s cooldown per Agent) | Two hops of 4 pt: up `0.12 s easeOut`, down `0.12 s easeIn`, via `keyframeAnimator` triggered once per Nudge; none under Reduce Motion (sound and notification remain) |

## Part 2: Rejected candidates

- **Pill: working loop or idle "breathing".** Rejected on *function* and *frequency*: the Pill is visible all session, exactly when the user should be focusing, so a loop is a permanent distraction in the corner of the eye and burns wakeups. It contradicts the app's purpose and the rule the user chose (strict). The Pill stays static.
- **Celebration on every finished turn.** Rejected on *frequency*: finished turns are tens per day, which puts it in the "near-imperceptible only" tier. This narrows the earlier decision "one celebration when an agent finishes": the full hop is kept **only** when it carries information (finished while the user is scrolling or on coffee, item 5). A routine finish is a silent pose change (item 1).
- **Menu bar glyph reacting to Agent State.** Rejected on *frequency* and *function*: it is the most-glanced surface in macOS, 100+ looks a day, and it already carries the ring and the countdown. The menu bar is left unchanged.
- **Hover wiggle or react-on-click on Bots.** Rejected on *purpose*: decoration with no feedback, state, or spatial meaning, and the Bots are not controls.
- **Animating the `×N` session count or the state text.** Rejected on *function*: it is a readout the user glances at; digits stay `.monospacedDigit()` and change instantly.
- **Bots walking or roaming around the popover.** Rejected on *function*: ambient motion in a utility whose job is to reduce distraction.

## Part 3: Verdict

The interface needs very little motion for this feature: five motions, four of them under 250 ms and one a two-frame loop confined to an occasionally-opened window. The highest-leverage item is **#5, the nudge hop**, because it is the only motion that carries new information and it fires at exactly the moment the product exists for. One tension was resolved on the user's behalf and should be confirmed: `DESIGN.md` currently says "zero idle loops"; item 3 deliberately relaxes that to "no loops while you are meant to be focusing" (plan 003 edits the doc). How any of this *feels* (the hop's snap, whether 4 fps reads as thinking or as flicker, whether 4 pt is too small at Retina scale) cannot be judged from code; each plan has a feel-check step with frame-by-frame recording for that reason. Hand-off: `improve-animations plan <item>` or run the plans in order.
