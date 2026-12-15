# Observe coding agents by reading their session files, not by hooking into them

FokusKerja shows what omp and Claude Code are doing by watching the transcript files they already write (`~/.omp/agent/sessions`, `~/.claude/projects`) and reading only the *kind* of the last entry (tool call, tool result, end of turn). It does not install hooks, open a socket, or require changes to either tool's configuration. Observation is opt-in per agent.

## Considered options

- **Hooks only.** Exact states (including "needs your permission"), but only Claude Code has mature hooks, each tool needs its own configuration edit, and the app would have to listen on a local socket or port, which breaks the README's "no network access" promise.
- **File metadata only (mtime, size).** Never opens file content, but cannot tell "finished" from "thinking for two minutes", so it produces false Done and false Working.
- **Passive tail read (chosen).** Works for every agent without setup. Accuracy depends on file formats the tools do not promise to keep stable, so each agent has a small adapter and a test with a real-shaped fixture.

## Consequences

- Transcript files contain the user's whole conversation. The reader keeps only an enum and never stores, logs, shows or transmits any text from them; tests enforce that the parser's return type cannot carry text.
- "Needs your permission" is not detectable passively. It comes from an optional, user-approved Claude Code hook, which refines this decision for that one case: see [ADR 0002](0002-optional-claude-code-hook.md).
- A format change in an agent silently degrades its Bot to Asleep rather than breaking the app.
