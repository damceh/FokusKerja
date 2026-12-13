# 002 — Pixel sprite renderer and the two Agent Bot species

- **Status**: TODO
- **Commit**: 3411a5f
- **Severity**: LOW
- **Category**: Missed opportunities (new feature, drawing layer; no motion, no state)
- **Estimated scope**: 4 new files under `DesignSystem/` and `UI/Agents/`, 2 token additions, 1 new test file

## Problem

The "Agent Bots" feature needs small pixel characters, one original species per Agent. There is no pixel-drawing code, no sprite data, and no colors for agents in the design system. Decisions already made (do not reopen): sprites are defined **in code** as character grids rendered by SwiftUI `Canvas` with no interpolation, no image files; each Agent has its own original species; they must not copy the Agent's logo and must not resemble any Nintendo/Game Freak creature; the repo is public and MIT, so everything here is original.

Current design tokens (`Sources/FokusKerja/DesignSystem/GraphiteTokens.swift:26-30`):

```swift
static let systemBlue = Color(hex: 0x0A84FF)
static let systemGreen = Color(hex: 0x30D158)
static let systemOrange = Color(hex: 0xFF9F0A)
static let systemPink = Color(hex: 0xFF375F)
static let systemRed = Color(hex: 0xFF453A)
```

Blue/green/orange/pink already mean Focus / Short Break / Coffee / Scrolling and red means overtime, so agent colors must be different hues.

## Target

**Grid format.** Every sprite is exactly 12 rows of 12 characters. Palette keys: `.` transparent, `o` outline, `b` body, `w` eye white, `k` pupil, `a` spark. Rendered with an **integer** cell size: `cell = 2` pt gives a 24×24 pt sprite (Pill), `cell = 3` gives 36×36 pt (Popover). Never a fractional cell: it blurs the pixels on Retina.

**Tokens** (add to `Graphite` in `GraphiteTokens.swift`, in a new `// MARK: Agent Bots` block):

```swift
static let agentOrbitBody = Color(hex: 0xBF5AF2)     // omp
static let agentOrbitOutline = Color(hex: 0x5E2A7E)
static let agentEmberBody = Color(hex: 0xE8805C)     // Claude Code
static let agentEmberOutline = Color(hex: 0x7A3A24)
static let agentSpark = Color(hex: 0xFFD60A)
```

Shared palette entries: `w` = `Graphite.textPrimary`, `k` = `Graphite.popover` (`0x1E1E20`).

**Poses** (`AgentBotPose`): `sleep`, `workA`, `workB`, `done`, `stopped`. `workA`/`workB` differ only in where the pupils look and which antenna/tail pixels glow; alternating them reads as "looking around and thinking".

**Species "Orbit"** (omp, round head, antenna):

sleep:
```text
............
.....oo.....
.oooooooooo.
.obbbbbbbbo.
.obbbbbbbbo.
.oboobboobo.
.obbbbbbbbo.
.obbbbbbbbo.
.oooooooooo.
...o....o...
...oo..oo...
............
```

work-A:
```text
.....aa.....
.....oo.....
.oooooooooo.
.obbbbbbbbo.
.obwwbbwwbo.
.obkwbbkwbo.
.obbbbbbbbo.
.obbbbbbbbo.
.oooooooooo.
...o....o...
...oo..oo...
............
```

work-B:
```text
....a..a....
.....oo.....
.oooooooooo.
.obbbbbbbbo.
.obwwbbwwbo.
.obwkbbwkbo.
.obbbbbbbbo.
.obbbbbbbbo.
.oooooooooo.
...o....o...
...oo..oo...
............
```

done:
```text
.....aa...a.
a....oo.....
.ooooooooooa
.obbbbbbbbo.
.oboobboobo.
.obbbbbbbbo.
.obbbbbbbbo.
.obboooobbo.
.oooooooooo.
...o....o...
...oo..oo...
............
```

stopped:
```text
............
.....oo.....
.oooooooooo.
.obbbbbbbbo.
.obobbbbobo.
.obbobbobbo.
.obbbbbbbbo.
.obbboobbbo.
.oooooooooo.
...o....o...
...oo..oo...
............
```

**Species "Ember"** (Claude Code, eared, with a tail):

sleep:
```text
..o......o..
..oo....oo..
.oboooooobo.
.obbbbbbbbo.
.obbbbbbbbo.
.oboobboobo.
.obbbbbbbbo.
.obbbbbbbbo.
.oooooooooo.
..oo....oo..
............
............
```

work-A:
```text
..o......o..
..oo....oo..
.oboooooobo.
.obbbbbbbbo.
.obwwbbwwbo.
.obkwbbkwboa
.obbbbbbbboa
.obbbbbbbbo.
.oooooooooo.
..oo....oo..
............
............
```

work-B:
```text
..o......o..
..oo....oo..
.oboooooobo.
.obbbbbbbbo.
.obwwbbwwbo.
.obwkbbwkbo.
.obbbbbbbboa
.obbbbbbbboa
.oooooooooo.
..oo....oo..
............
............
```

done:
```text
a.o..a...o..
..oo.a..oo..
.oboooooobo.
.obbbbbbbbo.
.oboobboobo.
.obbbbbbbboa
.obbbbbbbboa
.obboooobboa
.oooooooooo.
..oo....oo..
............
............
```

stopped:
```text
..o......o..
..oo....oo..
.oboooooobo.
.obbbbbbbbo.
.obobbbobbo.
.obbobbbobo.
.obbbbbbbboa
.obbboobbboa
.oooooooooo.
..oo....oo..
............
............
```

These are first drafts. They are meant to be redrawn by a human after they are on screen; the renderer must make that a one-file edit (the grids live in one file as `static let` string arrays).

## Repo conventions to follow

- Tokens in `GraphiteTokens.swift`; no hard-coded colors in views.
- One primary type per file. Views are `View` structs, not computed `some View` properties (AGENTS.md).
- Every numeric/readout uses `.monospacedDigit()`; not relevant here, but never show text inside the sprite.
- Swift Testing for new tests.

## Steps

1. Add the five color tokens above to `GraphiteTokens.swift`.
2. Create `DesignSystem/Pixel/PixelSprite.swift`: `struct PixelSprite: Equatable { let rows: [String]; init(_ rows: [String]) }` with a precondition-style validation helper `var isWellFormed: Bool` (12 rows, each 12 characters).
3. Create `DesignSystem/Pixel/PixelSpriteView.swift`: `struct PixelSpriteView: View { let sprite: PixelSprite; let palette: [Character: Color]; let cell: CGFloat }`. Body is a `Canvas` of size `12*cell` square. For every non-`.` character fill `CGRect(x: col*cell, y: row*cell, width: cell, height: cell)` with `context.fill(Path(rect), with: .color(color), style: FillStyle(antialiased: false))`. Merge horizontal runs of the same character into one rect to cut draw calls. `.accessibilityHidden(true)`; the owner provides the label.
4. Create `UI/Agents/AgentBotPose.swift` (enum above) and `UI/Agents/AgentSprites.swift` with the grids as `static let` arrays plus `static func sprite(for kind: AgentKind, pose: AgentBotPose) -> PixelSprite` and `static func palette(for kind: AgentKind) -> [Character: Color]`. (`AgentKind` comes from plan 001; if plan 001 is not merged yet, add a minimal placeholder enum in the same commit and note it.)
5. Create `UI/Agents/AgentBotView.swift`: `struct AgentBotView: View { let kind: AgentKind; let pose: AgentBotPose; let cell: CGFloat }` that composes the two views above. No animation here.
6. Tests `Tests/FokusKerjaTests/AgentSpriteTests.swift`: every (kind, pose) sprite `isWellFormed`; only palette keys appear in any grid; `workA` and `workB` differ for both kinds; the two species' `sleep` grids differ.

## Boundaries

- Do NOT add animation, timers, state or any reference to `AgentObserver` (plans 003/004).
- Do NOT add image assets, SF Symbols or fonts.
- Do NOT use a fractional `cell`.
- Do NOT imitate the real logos of Anthropic or the omp project, nor any Pokemon design.
- If a grid you generate is not 12×12, STOP and fix the grid; never resize the renderer around bad data.

## Verification

- **Mechanical**: `swift build` clean; `swift test --filter AgentSpriteTests` passes.
- **Feel check** (static only): add a temporary `#Preview` or a throwaway view that shows all 10 poses at `cell = 3` on `Graphite.popover` and at `cell = 2` on the pill color. Confirm: pixels are crisp with no seams between cells on a Retina display, the species are distinguishable at 24 pt, and eyes/antenna/ears are readable. Delete the throwaway view afterwards.
- **Done when**: all 10 sprites render crisply at both sizes and the files above are the only ones changed.
