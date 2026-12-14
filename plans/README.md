# Plans: Agent Bots

A feature, not a fix: small pixel characters (one original species per coding agent) that show whether **omp** and **Claude Code** are working or waiting for you, so you stop peeking at the terminal, plus a single nudge when an agent finishes while you are scrolling. Decisions below came from a grilling session on 13 Dec 2026 and are not reopened by the plans.

Read first: [`CONTEXT.md`](../CONTEXT.md) (section "Agents"), [`docs/adr/0001-observe-agent-sessions-passively.md`](../docs/adr/0001-observe-agent-sessions-passively.md), [`motion-gate-report.md`](motion-gate-report.md).

## Plans

| # | Plan | Severity | Status | Depends on |
| --- | --- | --- | --- | --- |
| 001 | [Observe agent sessions and reduce them to an Agent State](001-agent-activity-model.md) | MEDIUM | DONE | none |
| 002 | [Pixel sprite renderer and the two species](002-pixel-sprite-renderer.md) | LOW | DONE | none (needs `AgentKind`; may add a placeholder) |
| 003 | [Opt-in per Agent and the popover "Agents" strip](003-popover-agents-section.md) | MEDIUM | DONE | 001, 002 |
| 004 | [Bots in the Pill, static](004-pill-agent-sprites.md) | MEDIUM | DONE | 001, 002, 003 |
| 005 | [Nudge when an agent finishes during Scrolling/Coffee](005-agent-finished-nudge.md) | MEDIUM | DONE | 001, 003, 004 |
| 006 | ["Needs you": optional Claude Code hook](006-claude-code-hook-channel.md) (slices a to d) | MEDIUM | TODO | 001, 003, 005 |

## Recommended order

`001` and `002` can run in parallel (disjoint files). Then `003` → `004` → `005`. Then `006`, one slice at a time and each reviewed and committed alone: `006a` (state, pose, nudge) → `006b` (hook channel) → `006c` (settings editor) → `006d` (installer and consent card).

## Decisions log

| Topic | Decision |
| --- | --- |
| Purpose | Ambient status first (working / finished); XP-linked pet behavior is out of scope |
| Detection | Hybrid: passive file observation now, optional Claude Code hook later (006) |
| Agents in v1 | omp and Claude Code; one small adapter per agent |
| Where | Popover strip (full animation) and Pill (static); menu bar unchanged |
| Art | 12×12 pixel grids in code, rendered with `Canvas`; original species; no logos, no Pokemon designs |
| Unit | One Bot per Agent, state merged over sessions, `×N` for several |
| Engine impact | None. A Nudge only reads engine state; XP, timer and Scrolling Pool are untouched |
| Motion | Popover: two-frame loop only while it is open. Pill: changed on 14 Dec 2026 from "no loop" to the same loop while the agent works and the pill is on screen (user request, after measuring that a static pill felt unresponsive), plus a 2 pt hop when an agent starts working. Both stop under Reduce Motion. Nudge hop only for a Nudge |
| Privacy | Reads only the kind of the last entry; never stores, logs or shows text |
| Default | Opt-in per Agent; nothing drawn in the Pill when no Agent is live |
| Hook (006) | Claude Code only; installed by the app only after an in-app confirmation card, with preview, backup, validation and removal; `async` command that writes a tiny per-session file; no socket, no network; "Needs you" expires after 10 minutes and nudges under the same rules as a finish |

## Verification for the whole feature

`swift build` with zero warnings and `swift test` green after every plan; a real session of each agent running while you check the Bots; Reduce Motion on and off; Activity Monitor at ~0 % CPU with the popover closed.
