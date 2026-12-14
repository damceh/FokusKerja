# 005 — Nudge when an Agent finishes while Scrolling or Coffee is running

- **Status**: DONE
- **Commit**: 3411a5f
- **Severity**: MEDIUM
- **Category**: Missed opportunities (the product payoff of the feature; one rare motion)
- **Estimated scope**: 2 new files, edits to `FeedbackEvent.swift`, `FeedbackService.swift`, `AppDelegate.swift`, `PillAgentBots.swift`, `AgentBotCell.swift`, `TestSupport.swift` usage, 1 new test file

Depends on: **001**, **003**, **004**.

## Problem

This is the moment the whole feature exists for: the user started an agent, opened Reels/TikTok/Shorts to wait, and the agent has finished. FokusKerja already knows the user is in a Scrolling or Coffee session (`TimerEngine.activeMode`, `isRunning`/`isOvertime`) and, after plans 001-004, knows the Agent just went from working to waiting. Nothing connects the two.

Decided: a **Nudge** is a single, non-blocking signal. It never changes the timer, XP or the Scrolling Pool, and `TimerEngine`/`GamificationEngine` are not modified. It follows the soft-friction principle (`AGENTS.md`: "never a screen lock").

Current feedback plumbing (`Sources/FokusKerja/Core/Engine/FeedbackEvent.swift`):

```swift
enum FeedbackEvent {
    case focusCompleted(xp: Int)
    case breakCompleted(TimerMode)
    case overtimeStarted(TimerMode)
}
```

and `FeedbackService.send(_:)` (`FeedbackService.swift:26-31`) plays `NSSound` and posts a local notification, with exhaustive `switch`es in `soundName(for:)` and `makeContent(for:)`.

## Target

**When a Nudge fires** (all must hold):

1. `AgentObserver.onTransition(kind, old, new)` reports `old` is `.working` and `new` is `.waiting` (a turn just ended). The first observation after launch or after enabling an Agent is NOT a transition.
2. `engine.hasActiveSession` is true and `engine.activeMode` is `.scrolling` or `.coffee` (including while in overtime; `isOvertime` is part of an active session).
3. The same Agent has not nudged in the last **60 s** (`AgentNudgePolicy.cooldown`), so a burst of quick turns does not spam.

**What it does:**

- `FeedbackEvent.agentFinished(AgentKind)` → `FeedbackService.send`: sound `Tink` (system sound name; quiet, distinct from `Glass`/`Pop`), local notification title `"<kind.title> finished"`, body `"Your agent is waiting. Back to Focus?"`.
- Pill: if visible, the Bot for that Agent plays **one** hop: two hops of 4 pt (2 cells) each. Each hop is up 120 ms `easeOut` then down 120 ms `easeIn`, total 480 ms, using `keyframeAnimator(initialValue: 0, trigger: pulse)` with `LinearKeyframe`s replaced by `CubicKeyframe`s (0 → −4 → 0 → −4 → 0). The Bot is already in the `done` pose (plan 004). The hop only translates Y; no scale, no glow.
- Popover: if open, that Agent's Bot plays the same hop.
- **Reduce Motion**: no hop. The pose crossfade, the sound and the notification remain.
- The hop is driven by `AgentNudgeModel` (`@Observable @MainActor`, `private(set) var pulse: [AgentKind: Int]`); each Nudge increments that kind's counter, and the views pass it as the keyframe `trigger`.

## Repo conventions to follow

- Feedback is routed only through `FeedbackService` and tested with the subclass `RecordingFeedback` (`Tests/FokusKerjaTests/TestSupport.swift`); add the new case to every `switch` over `FeedbackEvent` (compile errors tell you where).
- Engines take an injectable clock; the policy takes `() -> Date` too so tests advance time instead of sleeping (AGENTS.md, "Testing & QA").
- Animate through tokens: add `static let nudgeHopDuration: TimeInterval = 0.12` and `static let nudgeHopHeight: CGFloat = 4` to `SpringCurves.swift` next to `windowFadeInDuration`; the hop must be skipped when `reduceMotion` is true (read `@Environment(\.accessibilityReduceMotion)` in the view).

## Steps

1. `Core/Agents/AgentNudgePolicy.swift`: pure `struct` with `mutating func shouldNudge(kind:, old:, new:, mode:, hasActiveSession:, now:) -> Bool` holding the per-kind last-nudge dates. Unit-testable in isolation.
2. Add `FeedbackEvent.agentFinished(AgentKind)`; extend `FeedbackService.soundName(for:)` (`"Tink"`) and `makeContent(for:)` (strings above).
3. `Core/Agents/AgentNudgeModel.swift` + wiring in `AppDelegate.applicationDidFinishLaunching`: set `agentObserver.onTransition` to consult the policy with `engine`'s state, then call `feedback.send(.agentFinished(kind))` and increment `nudgeModel.pulse[kind]`.
4. Add the hop to `PillAgentBots` and `AgentBotCell` with `keyframeAnimator` per Target; pass the model through the environment, same route as `AgentSettings`.
5. Add the two tokens to `SpringCurves.swift`.
6. Tests `AgentNudgeTests` (Swift Testing, `FakeClock`, `RecordingFeedback`): fires on working→waiting during Scrolling and during Coffee overtime; does not fire during Focus, Short Break, or with no active session; does not fire on first observation; cooldown suppresses a second Nudge within 60 s and allows one after; `RecordingFeedback.events` contains exactly one `.agentFinished(kind)` per Nudge; the timer, XP and Scrolling Pool are unchanged (assert `engine.session` and `engine.gamification` equal their pre-event values).
7. `DESIGN.md` motion block: add `agent-nudge-hop: 2 × (0.12s easeOut up + 0.12s easeIn down), 4pt, once per Nudge, none under Reduce Motion`. README Features line from plan 003 gets: `If an agent finishes while you are scrolling or on a coffee break, it taps you once.`

## Boundaries

- Do NOT modify `TimerEngine`, `GamificationEngine`, `DailyStore`, XP rules, the Scrolling Pool, or any existing test's expectations.
- Do NOT block, dim, minimize or otherwise interfere with any other app; no screen lock, no focus stealing.
- Do NOT nudge in Focus or Short Break, and do NOT nudge for `.stopped`.
- Do NOT add a second hop pattern or a looping attention animation.
- If `onTransition` fires on launch for pre-existing sessions, STOP and fix plan 001's "first observation" rule instead of filtering it here.

## Verification

- **Mechanical**: `swift build` clean; `swift test --filter AgentNudgeTests` and full `swift test` green (the 86 pre-existing tests unchanged).
- **Feel check**: start a Scrolling session with the Pill visible, let an omp turn end (a one-line prompt works): within about a second you hear `Tink`, get one notification, and the Bot hops exactly twice and stops. Run it again within 60 s: nothing. Switch to Focus and repeat: nothing. Turn on Reduce Motion: sound and notification only, no hop. Record the Pill at 60 fps and step through: the hop is 4 pt up and down twice in about half a second, the timer digits stay still.
- **Done when**: the conditions table behaves exactly as listed, no engine/XP behavior changed, and the hop respects Reduce Motion.
