---
status: accepted
---

# Learn when Claude Code needs permission through an optional hook the user approves

Passive observation (ADR 0001) cannot tell "finished" from "blocked on a permission prompt". Claude Code reports the second exactly through its `PermissionRequest` hook, so FokusKerja can, after an explicit in-app confirmation, add a small hook to `~/.claude/settings.json`. The hook is a `command` that runs `async`, always exits 0, and writes only the event name, the session id and the time to one small file per session under the app's own folder, which the app already watches. Nothing is sent anywhere, so "no network access" still holds.

## Considered options

- **Paste a snippet by hand.** Never touches another tool's configuration, but asks the user to edit a 58 KB file full of other hooks for a cosmetic feature; most would skip it.
- **A script the user runs.** Same risk as an in-app install with less visibility and no in-app confirmation.
- **An `http` hook or a socket.** Cannot be made without a listener in the app, which breaks the README's "no network access" promise.
- **The `Notification` hook.** Fires only after about six seconds without typing, which is too late to be a Nudge.
- **Re-serialising `settings.json`.** Simplest to write, but reorders and reformats a file other tools (Orca, rtk) also write to. The installer edits the text surgically instead.

## Consequences

- The app writes to another tool's configuration. That is only acceptable because every edit is previewed, confirmed with a button, backed up, validated and reversible, and because the file is never read unless Claude Code is enabled and the drawer is open. The one exception is a removal the user starts from "Remove All Data & Hook…" in the status item menu: that opens the drawer on the removal preview even with Claude Code switched off, because the user has just asked for exactly that edit. The app's own receipt records that FokusKerja added the hook earlier, so the menu knows to offer the removal without reading the file. The receipt is not proof that the hook is still there: if it was removed by hand since, the removal preview finds nothing to remove and the flow simply moves on.
- Orca and Claude Code may write the same file; the installer aborts if it changed between reading and writing.
- `PostToolUse` is one of the closing events, so the script runs once per tool call (async, a few milliseconds each).
- A new Claude Code release can rename events or change the payload; the script then records nothing and the bot falls back to the passive states.
- "Remove hook" edits only `settings.json` and never deletes `claude-hook.sh`. If the app is deleted while the entry is still in `settings.json`, Claude Code keeps running the script after each tool call; it only writes a few bytes into the app's own folder. Remove the hook before deleting the app.
