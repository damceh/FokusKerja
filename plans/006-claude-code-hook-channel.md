# 006 — (Deferred) "Needs you" state for Claude Code through an optional hook

- **Status**: DEFERRED (not ready to execute; open decisions below)
- **Commit**: 3411a5f
- **Severity**: LOW
- **Category**: Missed opportunities (accuracy upgrade)
- **Estimated scope**: unknown until the decisions are made

Depends on: **001**, **003**, **005** shipped and used for a while.

## Problem

Passive observation (ADR 0001) cannot tell "the agent finished" from "the agent is blocked on a permission prompt": both stop writing to the transcript. The second is the case where the user most needs a Nudge. Claude Code exposes it exactly: the `Notification` hook event, plus `Stop`, `UserPromptSubmit`, `PreToolUse`, `PostToolUse`, `SessionStart` and `SessionEnd`. Hooks receive JSON on stdin (`session_id`, `transcript_path`, `cwd`, `hook_event_name`, ...) and can be `command` or `http` type, per the Claude Code hooks documentation.

The user's `~/.claude/settings.json` already has `PreToolUse` hooks (rtk and an Orca hook), so a new hook must coexist with them.

## Target (direction, not final)

A **command** hook that appends one small JSON line (event name, session id, timestamp; no prompt text) to a file under `~/Library/Application Support/FokusKerja/agent-events/claude.jsonl`, which the app watches with the same FSEvents machinery as plan 001. This adds exactly one new state, `needsYou`, on top of the existing `AgentState`, and the app never opens a socket or port, so the README's "no network access" stays true.

## Open decisions (grill these before writing steps)

1. **Install UX.** FokusKerja must never edit `~/.claude/settings.json` itself. Recommended: the drawer shows a copyable snippet and a one-line explanation; the user pastes it.
2. **Command vs http hook.** `http` needs a listener (new ADR, breaks the "no network" promise even on loopback); `command` writing a file does not. Recommended: `command`.
3. **Hook failure mode.** A hook that errors or is slow must never slow Claude Code. Recommended: `printf >> file` with `|| true`, no timeout dependency.
4. **State precedence.** `needsYou` outranks `waiting`; how long does it persist if no `PostToolUse` ever arrives (user answered in another terminal)?
5. **Other agents.** omp and others have no equivalent yet; confirm before promising parity.

## Boundaries

- Do NOT write this plan's steps until the five decisions are made.
- Do NOT add a socket, port, or `http` hook without a new ADR.
- Do NOT modify the user's Claude Code configuration from the app.

## Verification

Not applicable until the plan leaves DEFERRED.
