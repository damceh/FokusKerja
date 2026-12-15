## name: "FokusKerja — macOS Graphite Utility"
description: "High-craft native macOS dark graphite frosted glass utility design system inspired by Apple Control Center, Raycast, and Things 3."

## Overview

A restrained, precision-engineered dark mode utility system modeled after native macOS Control Center, Raycast, and Things 3. The interface relies on true neutral dark graphite frosted glass, crisp `0.5pt` perimeter hairlines, `1pt` top-edge specular highlights, and strict concentric corner geometry rather than heavy drop shadows or saturated gradients.

**Design Engineering & Anti-Slop Mandate:**

* **Do** use true neutral dark graphite (`#1E1E20` at 78% opacity paired with macOS `.ultraThinMaterial`).

* **Do** enforce strict concentric geometry: `12pt` outer padding paired with `20pt` outer radius and `8pt` inner card/input radius (`innerRadius = outerRadius - padding`).

* **Do** apply `.monospacedDigit()` (`tabular-nums`) on all timers, XP counters, streak counts, and daily quotas.

* **Don't** use Material Design 3 color tokens, purple-tinted dark backgrounds (`#13131B`), colorful pastel cards, heavy outer neon glows, or drop shadows on inner elements.

* **Don't** substitute web fonts (`Inter`, `JetBrains Mono`) in SwiftUI—use native Apple **SF Pro** (`Font.system(...)`).

## Colors

Neutral dark graphite surfaces paired with crisp off-white typography and authentic macOS system accents used strictly for `6pt` status dots, `2.5pt` progress strokes, `1pt` active borders, and `8%–14%` translucent active tints.

```
colors:
  # Neutral Graphite Surfaces
  surface-canvas: "#0E0E10"
  surface-popover: "#1E1E20"          # Rendered at 0.78 opacity over .ultraThinMaterial
  surface-recessed: "#121214"         # Task input slot (rgba(0, 0, 0, 0.24))
  surface-card: "#28282B"             # Neutral mode tile (rgba(255, 255, 255, 0.035))
  surface-card-hover: "#323236"       # Hover mode tile (rgba(255, 255, 255, 0.055))
  surface-pill-control: "#36363A"     # Tactile button pill (rgba(255, 255, 255, 0.09))

  # Typography Hierarchy
  text-primary: "#F5F5F7"
  text-secondary: "#E5E5EA"
  text-tertiary: "#AEAEB2"
  text-muted: "#8E8E93"

  # Semantic Mode & Gamification Accents (macOS System Colors)
  system-blue: "#0A84FF"              # Focus mode, daily goal bar & XP bar
  system-green: "#30D158"             # Short Break, clean multiplier & +XP delta
  system-orange: "#FF9F0A"            # Coffee Time & Streak flame icon
  system-pink: "#FF375F"              # Scrolling mode (within daily allowance)
  system-red: "#FF453A"               # Overtime / Quota Exceeded & -15 XP/m drain

  # Specular & Hairline Strokes
  hairline-border: "rgba(255, 255, 255, 0.08)"      # 0.5pt perimeter & section dividers
  specular-top-edge: "rgba(255, 255, 255, 0.16)"    # 1pt top-edge glass highlight
  overtime-rim-border: "rgba(255, 69, 58, 0.45)"    # 1pt perimeter border in overtime
  overtime-top-wash: "rgba(255, 69, 58, 0.07)"      # Subtle top gradient wash in overtime

```

## Typography

Rendered natively using Apple **SF Pro** (`Font.system(size:weight:design:.default)`) and SF Symbols (`1.5pt` stroke weight), enforcing `.monospacedDigit()` on every numeric readout so digits never jitter horizontally while ticking.

```
typography:
  display-timer:
    fontFamily: "SF Pro Display"
    fontSize: 44pt
    fontWeight: .regular (400)
    lineHeight: 48pt
    letterSpacing: -0.03em
    numerals: monospacedDigit
  pill-timer:
    fontFamily: "SF Pro Text"
    fontSize: 15pt
    fontWeight: .medium (500)
    lineHeight: 18pt
    letterSpacing: -0.02em
    numerals: monospacedDigit
  label-md:
    fontFamily: "SF Pro Text"
    fontSize: 12pt
    fontWeight: .medium (500)
    lineHeight: 16pt
    letterSpacing: -0.01em
  label-sm:
    fontFamily: "SF Pro Text"
    fontSize: 11pt
    fontWeight: .medium (500)
    lineHeight: 14pt
    letterSpacing: 0pt
    numerals: monospacedDigit
  status-micro:
    fontFamily: "SF Pro Text"
    fontSize: 10pt
    fontWeight: .semibold (600)
    lineHeight: 12pt
    letterSpacing: +0.08em
    numerals: monospacedDigit

```

## Layout, Concentric Geometry & Form Factors

### 1. Menu Bar Popover (`380 × 500 pt`)

* **Shell Geometry:** `380 pt` width × `500 pt` height (the window grows downward only, top edge fixed, in step with the `drawer-reveal` spring when the `Quotas & Durations` footer drawer is opened). The window never exceeds `720 pt` (`PopoverLayout.maximumHeight`); if the drawer's rows would push past it, they scroll inside the drawer and the header, hero and mode grid stay put. With no Agent Bots enabled the open drawer is `718 pt` and never scrolls..

* **Concentric Curvature:** `20 pt` outer radius (`RoundedRectangle(cornerRadius: 20, style: .continuous)`) minus `12 pt` outer padding yields an exact `8 pt` corner radius on all inner mode cards and recessed inputs.

* **Vertical Rhythm:** `12 pt` spacing between the 5 stacked sections; `8 pt` gutter inside the 2×2 mode selector grid.

### 2. Compact Floating Pill (`224 × 48 pt`)

* **Shell Geometry:** `224 pt` width × `48 pt` height, `Capsule(style: .continuous)` (`24 pt` radius).

* **Zero-Layout-Shift Hover Rule:** The left/center text stack next to the `6 pt` status dot is **locked to 2 lines in all states** (`15 pt` timer on top; `10 pt` mode/multiplier/XP sub-label on bottom). On pointer hover, only the right slot crossfades (`150ms`) between the `16 pt` mini progress ring and the three `24 × 24 pt` quick-action buttons (`Pause`, `Stop`, `Expand`)—never shifting the timer numerals.

* **Agent Bot Zone:** inside the existing `80 pt` trailing slot, on the side away from the progress ring, only for enabled Agents that are not asleep. Bots are `24 × 24 pt` (`cell = 2`) with a `4 pt` gap: two fit beside the `20 pt` ring (`60 pt` free). In overtime the `59 pt` Focus button leaves `21 pt`, so only one bot is shown (needs you, then waiting for you, working and stopped) and it steps `8 pt` left into the empty space before the slot, clear of both the button and the subtitle. Bots move like the popover's: a working bot loops its two frames while the pill is on screen, hops `2 pt` once when its Agent starts working, and a pose change is a `0.15 s` crossfade. A bot appearing or leaving scales from `0.9` with `state-change`; under Reduce Motion there is no loop and no hop, and appearing is a plain fade. They fade out while the hover controls are showing, are never hit targets, and never change the pill's size or text stack.

```
spacing:
  gap-xs: 4pt
  gap-sm: 8pt
  gap-md: 12pt
  gap-lg: 16pt
  popover-pad: 12pt

rounded:
  inner: 8pt
  popover: 20pt
  pill: 24pt
  full: 9999pt

```

## Elevation & Depth

Depth is achieved exclusively through translucent dark graphite frosted glass (`rgba(30, 30, 32, 0.78)` over `.ultraThinMaterial`), a `1pt` top-edge specular highlight (`rgba(255, 255, 255, 0.16)`), and `0.5pt` perimeter hairline borders (`rgba(255, 255, 255, 0.08)`). Inner cards, inputs, and progress rings carry **zero drop shadows** and **zero blur glow**.

## Gamification & Overtime Visual Specifications

Gamification telemetry sits cleanly inside the `380 × 500 pt` budget without adding modals or extra rows:

1. **Top Header Telemetry (2 Micro-Rows, Center-Right):**

   * **Left:** `Daily Goal` + tabular `2h 15m / 4h` above a `136 × 3 pt` `#0A84FF` progress track.

   * **Center-Right (left of PiP & Settings icons):**

     * **Micro-Row 1:** `10 pt` `#FF9F0A` flame icon + `7d` streak + multiplier capsule (`1.3×` in `#30D158` on `12%` green tint; becomes `line-through` `#8E8E93` on `5%` white fill when voided by overtime).

     * **Micro-Row 2:** `Lv.4` (`10 pt` `#AEAEB2`) + `64 × 2 pt` micro XP bar (`#0A84FF` fill, shifting to `#FF453A` during XP drain).

2. **Inline Hero Ring Delta Slot (`18 pt` fixed height):**

   * Reserved inside the `196 pt` hero ring between the timer digits and control buttons so badges appear/disappear with **zero layout shift**:

     * **Session Complete (`>= 80%` duration):** Displays `+325 XP` green capsule (`#30D158`) for `3.0s`.

     * **Overtime Active:** Displays `-15 XP/m` crimson capsule (`#FF453A`) counting live drain above `Back to Focus` CTA and `Snooze 5m` text button.

## Motion & Micro-Interaction (SwiftUI Springs)

Animations follow Apple Design Engineering principles: **interruptible springs**, **tactile press scale**, and **no loops while you are meant to be focusing**. The only repeating motion is the Agent Bot's two-frame working loop, and only while an Agent is working and the popover is open or the pill is on screen.

```
motion:
  state-change:
    type: interruptible-spring
    response: 0.25
    dampingFraction: 0.85
  press-feedback:
    scale: 0.97
    duration: 0.10s
  ring-tick:
    type: easeOut
    duration: 0.25s
  drawer-reveal:
    type: interruptible-spring
    response: 0.3
    dampingFraction: 1.0     # critically damped: the glass never overshoots the window edge
  window-fade-in: 0.18s      # popover and pill panels, easeOut
  window-fade-out: 0.14s     # leaving is quicker than arriving, easeIn
  pill-entrance:
    scale: 0.96 -> 1.0       # anchored top
    offset-y: -6pt -> 0
  reduce-motion: easeInOut 0.15s replaces every spring; press scale becomes a 0.7 opacity dim
  agent-bot-loop: 0.25s per frame, hard swap (no easing), only while the popover is open or the pill is on screen, the Agent is working and Reduce Motion is off
  agent-wake-hop: 1 x (0.12s up + 0.12s down), 2pt, once when an Agent starts working, none under Reduce Motion
  agent-bot-crossfade: 0.15s easeInOut (hover-crossfade), when an Agent's mood changes
  agents-strip: drawer-reveal spring when the first Agent is turned on or the last is turned off
  agent-nudge-hop: 2 x (0.12s up + 0.12s down), 4pt, cubic, once per Nudge, none under Reduce Motion

```

State changes animate on events (`.adaptiveAnimation(_, value:)`), never on every timer tick.

## Menu Bar Item

* **Glyph:** the Hero Focus Ring as an `18 × 18 pt` monochrome template image (faint `0.32` track, `2.2 pt` arc from 12 o'clock, `2.2 pt` core dot), tinted by the system for light/dark menu bars. Idle shows a 75% arc, running and paused follow session progress, overtime closes the ring. Overtime is never signalled by color; the countdown switches to `+MM:SS`.
* **Behavior:** click toggles the popover, right-click (or control-click) opens a menu: `About FokusKerja`, `Check for Updates…`, a `Launch at Login` checkmark, `Remove All Data & Hook…`, and `Quit FokusKerja` (⌘Q), with separators between the groups. The popover is centered under the item, clamped `8 pt` from the screen edges, `2 pt` below the menu bar.

## Notification Hint

When notifications are denied, or allowed without alerts enabled, a `32 pt` recessed row sits below the mode grid: a `bell.slash` glyph, "Notifications are off. Overtime only plays a sound.", an `Open Settings` text button and a dismiss `xmark`. It appears and disappears with the drawer spring, like the Agents strip, and the window grows at once and shrinks after the animation. Dismissing is remembered; allowing notifications again clears the dismissal.

## DMG Installer

The window you see on opening `FokusKerja-<version>.dmg`: `660 × 400 pt` of content (the picture is `440 pt` tall so no macOS version shows a gap), Graphite canvas (`#1E1E20` to `#0E0E10`), a faint copy of the icon's ring behind a dotted blue drag path from the app to Applications, `128 pt` icons at `(170, 150)` and `(490, 150)`, and the first-launch steps below. Step 1 is *Drag FokusKerja to Applications*; step 2 is *Blocked on first launch? System Settings › Privacy & Security › Open Anyway*, with *macOS 14: right-click the app › Open · klik kanan aplikasi › Open* in muted text, because the app is not notarized. Every line has an Indonesian line under it (the macOS 14 footnote carries its Indonesian on the same line, after a `·`), since the picture cannot follow the system language. Finder's own icon labels sit on mid-tone `#777777` plates (about `4.5:1` against both white and black), because Finder colors them by the user's appearance, not by the picture. Keep important content inside the top `390 pt`.

## Languages

English and Indonesian. Indonesian text is often longer (`Istirahat Singkat`, `Target Fokus Harian`), so a label in a fixed-width slot keeps `lineLimit(1)` and `minimumScaleFactor`, and wrapping text sits in slots that grow. Units follow the language: `2h 15m` becomes `2j 15m`, `/day` becomes `/hari`. Mode names, the status label and the overtime pill subtitle come from `String(localized:)`, so they change with the system language. The normal pill subtitle (`Focus • 1.3×`, `+40 XP • Focus`) is built from the localized mode name and carries no words of its own.

## Keyboard

`⌃⌥F` toggles the popover system-wide. Inside the popover: `Space` Start / Pause / Resume (ignored while the task field is being edited, and in overtime), `⌘↩` Back to Focus, `⌘P` show or hide the pill. A held key does not repeat the action. The shortcut appears in the tooltip of the popover control it triggers (kept out of the VoiceOver label).

## Agent Bots

Optional pixel characters that show whether a coding agent is working or waiting for you. Off until the user turns an Agent on (drawer: `Agent Bots (optional)`); nothing is read before that.

* **Species:** one original character per Agent, never the tool's own logo. `Orbit` (omp, purple, round head with an antenna) and `Ember` (Claude Code, terracotta, eared, with a tail). Colors: `agentOrbitBody/Outline`, `agentEmberBody/Outline`, `agentSpark` (hues kept apart from the mode accents and overtime red).
* **Sprites:** `12 × 12` character grids drawn with `Canvas`, one unsmoothed rectangle per run of cells. Only the working loop uses images: the same grid cached as nearest-neighbor `CGImage` frames that Core Animation swaps. The cell size is a whole number of points (`2 pt` = `24 pt` bot in the pill, `3 pt` = `36 pt` bot in the popover) so pixels stay sharp on Retina.
* **Poses:** `sleep` (no live session), `workA` / `workB` (working; they differ in pupils, spark position and a one-cell bob), `done` (waiting for you; a smile and sparks), `needsYou` (Claude Code needs a response; wide eyes, a small open mouth and a yellow `!`, no loop), `stopped` (the last turn errored).
* **Drawer switches:** one row under the stepper rows: the two Agents side by side (sleeping bot, name, switch), then a privacy caption. When an Agent is enabled, a second line says `"Needs you" is available for Claude Code only.` Steppers are `24 pt` rows with `4 pt` gaps.
* **Claude Code hook:** inside the drawer's scroll area, never a modal. The offer uses `Graphite.card`, `8 pt` radius, `12 pt` padding, `labelMD` title and `statusMicro` body. The preview scrolls inside an `80 pt` recessed area (maximum `120 pt`) with monospaced `statusMicro` and a backup filename underneath. `Show changes` enables the blue `Add hook` action. Removal also shows the exact edits before confirmation. No additional animation.
  1. Offer: `Let Claude Code tell FokusKerja when it needs you?` with `Show changes`, `Not now` and `Add hook`.
  2. Preview: `Backup: settings.json.fokuskerja-backup-YYYYMMDD-HHMMSS`.
  3. Installed: `Needs-you hook active` with `Remove hook`.
  4. Declined or removed: `Add the needs-you hook…`.
  5. Failure: `settings.json changed while editing. Nothing was changed. Try again.` or `settings.json is not valid JSON, so FokusKerja left it alone.` with `Copy snippet` and `Try again`. No offer when the Claude folder is missing.
* **Popover strip:** `52 pt` tall card (`Graphite.card`, `8 pt` radius) between the mode grid and the drawer, one equal column per enabled Agent: bot, name (`labelMD`), state (`statusMicro`, `Working ×2` when several sessions work). Absent when no Agent is enabled.
* **Nudge:** when an Agent ends its turn or Claude Code enters `Needs you` during Scrolling or Coffee, its bot hops twice in the pill and the popover (`4 pt`, about half a second) and the app plays `Tink` and posts one notification. Each reason can trigger once a minute per Agent. A Nudge never changes the timer, XP or the Scrolling Pool, and there is no hop under Reduce Motion.
* **Motion:** the working loop runs only while the bot is on screen (the popover is visible, or the pill is presented) and its Agent is working; a mood change crossfades in `0.15 s`; Reduce Motion pins a working bot to `workA`. No other pill element loops.

## Break-UI & Edge Case Guardrails

1. **Long Overtime (`> 60m`):** `+1:04:32` (7 chars) inside the `188 pt` overtime ring applies `.lineLimit(1)` and `.minimumScaleFactor(0.75)` so numerals never collide with the `2.5 pt` stroke.

2. **Long Task Title (`80+ chars`):** Single-line `TextField` inside the `34 pt` recessed slot scrolls horizontally without expanding vertical height.

3. **Light vs. Dark Desktop Wallpaper:** Enforces `.preferredColorScheme(.dark)` on the glass material with `0.5 pt` hairline contrast rims so text remains razor-sharp over bright wallpapers.

4. **Zero Quota Left (`0m left`):** Selecting `Scrolling` when daily allowance is `0m` immediately triggers `.overtime` soft-friction state.

## SwiftUI Component Architecture

Canonical components under `Sources/FokusKerja/`:

* **DesignSystem:**

  * `GraphiteTokens.swift` — Color palette, concentric radii (`20pt` / `8pt`), and typography helpers.

  * `GraphiteGlassModifier.swift` — `.ultraThinMaterial` + `1pt` top specular highlight + normal/overtime rim border.

  * `SpringCurves.swift` — Interruptible spring presets, window fade durations and Reduce Motion resolution (`adaptiveAnimation`, `pressFeedback`).

* **Popover (`380 × 500 pt`):**

  * `PopoverRootView.swift` — Main container switching seamlessly between normal and `.overtime` crimson rim.

  * `HeaderTelemetryView.swift` — `Daily Goal` progress bar + `7d`, `1.3×`, `Lv.4`, and `64 × 2 pt` XP bar.

  * `HeroRingView.swift` — `196 pt` progress ring, `44 pt` `monospacedDigit()` timer, and `18 pt` inline XP delta slot.

  * `TaskSlotView.swift` — `34 pt` recessed task input field (`8 pt` radius).

  * `ModeGridView.swift` — 2×2 mode cards (`Focus`, `Short Break`, `Coffee Time`, `Scrolling` + `18m left` badge).

  * `QuotasDrawerView.swift` — Expandable footer drawer for adjusting session durations and daily allowances.

* **Menu Bar & Windowing:**

  * `StatusItemController.swift` / `FocusRingGlyph.swift` — status item, template ring glyph, live countdown.

  * `PopoverPanel.swift` / `PopoverPanelController.swift` — non-activating popover window with placement, fades and dismissal.

* **Agent Bots:**

  * `Core/Agents/` — `AgentObserver` (watches session files), `AgentSettings` (opt-in per Agent, persisted).

  * `DesignSystem/Pixel/` — `PixelSprite`, `PixelSpriteView`.

  * `UI/Agents/` — `AgentSprites` (the pixel art), `AgentBotView`, `AgentBotStage` (loop + crossfade), `AgentBotCell`, `AgentsStrip`, `AgentPresentation`.

  * `UI/Popover/AgentToggleRows.swift` — the opt-in switches inside the quotas drawer.

* **Floating Pill (`224 × 48 pt`):**

  * `FloatingPillView.swift` — Non-activating `NSPanel` capsule with locked 2-line timer/XP readout; settles in via `PillEntranceModel`.

  * `PillHoverControls.swift` — Crossfades right slot between `16 pt` mini ring and `Pause` / `Stop` / `Expand` buttons.