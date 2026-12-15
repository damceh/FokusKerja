# FokusKerja

A menu-bar focus timer for people who work alongside coding agents. It rewards focused work and makes the habit of scrolling while waiting visible and costly, without ever locking the screen.

## Language

**Focus Session**:
A timed block of work in Focus mode that counts toward the Daily Goal and earns XP.
_Avoid_: Pomodoro, work block

**Daily Goal**:
The amount of focus time to reach each day (default 4h). Reaching it extends the Streak.
_Avoid_: Target, quota (a quota is the Scrolling pool)

**Short Break**:
A rest that simply ends at 00:00. It never enters Overtime and never costs XP.
_Avoid_: Pause, rest

**Coffee**:
A longer break (default 15m) that enters Overtime if it runs past 00:00.
_Avoid_: Long break

**Scrolling**:
Time spent on social feeds (Reels, TikTok, Shorts) while waiting on a coding agent. It draws from a daily pool (default 25m/day); the pool is the thing being tracked and reduced.
_Avoid_: Doomscrolling, distraction, social media time

**Scrolling Pool**:
Today's remaining Scrolling allowance. It is shared across sessions and resets at midnight; at zero, the next Scrolling session starts in Overtime.
_Avoid_: Scrolling quota, budget

**Overtime**:
The count-up state a Coffee or Scrolling session enters at 00:00. It plays a sound and notification once, marks the day not clean, and drains XP until the user returns to Focus or snoozes.
_Avoid_: Penalty, timeout

**Soft Friction**:
The design stance that going over a break is made costly (Overtime, XP drain) but never blocked: no screen lock, no forced quit.
_Avoid_: Punishment, lockout, blocking

**Snooze**:
A 5-minute grace period granted from Overtime, after which Overtime resumes.
_Avoid_: Extension

**Clean Day**:
A day with no Overtime so far. It earns the streak-based XP multiplier; the first Overtime ends it for that day.
_Avoid_: Perfect day

**XP**:
Points earned from Focus Sessions (10 per focus minute, scaled by the Clean Day multiplier) and drained by Overtime. It never lowers the Level.
_Avoid_: Score, points

**Level**:
A rank derived from XP; each level costs 500 × its number.

**Streak**:
Consecutive days on which the Daily Goal was reached. It resets only after more than one calendar day passes without reaching it; Overtime never resets it.
_Avoid_: Chain

**Pill**:
The small floating, always-on-top timer that stands in for the popover while a session runs.
_Avoid_: Widget, mini window, PiP (that is the button label only)

**Popover**:
The 380×500 pt window opened from the menu bar item, holding the timer, modes and settings drawer.
_Avoid_: Menu, dropdown

## Agents

**Agent**:
A coding tool the user works with alongside FokusKerja (omp, Claude Code). Distinct from a person or from a session of the tool.
_Avoid_: Assistant, AI, bot (a Bot is how an Agent is drawn)

**Agent Session**:
One live conversation or process of an Agent. An Agent can have several at once; each is observed through the transcript file it writes.
_Avoid_: Chat, run, instance

**Agent State**:
What an Agent is doing, summarised over all its Agent Sessions: Asleep (none live), Working (any session mid-turn), Waiting for you (a turn just ended and nothing is working), Needs you (a session is blocked on the user, such as a permission prompt; Claude Code only, and only with the Agent Hook), or Stopped (the last turn errored or was aborted).
_Avoid_: Status, mode (a mode is Focus, Coffee, Scrolling, Short Break)

**Agent Bot**:
The small pixel character that shows one Agent's State, drawn in the Popover and the Pill. Each Agent has its own original species.
_Avoid_: Mascot, pet, avatar

**Nudge**:
The single, non-blocking signal given while a Scrolling or Coffee session is running when an Agent finishes a turn, or when Claude Code needs the user (a permission request reported by the Agent Hook). It tells the user an Agent is waiting on them. It never changes the timer, XP or the Scrolling Pool.
_Avoid_: Alert, warning, penalty

**Agent Hook**:
An optional entry the user lets FokusKerja add to Claude Code's settings so Claude Code reports permission requests as they happen. It records only the event name, the session id and the time, and never leaves the machine.
_Avoid_: Integration, plugin, webhook

