---
status: accepted
---

# The only network request is an update check the user starts

FokusKerja is distributed as an ad-hoc signed DMG on GitHub, with no Apple Developer ID. Until now it made no network request at all, so a user could only learn about a new version by visiting the releases page. "Check for Updates…" in the status item menu closes that gap with one request, made only when the user chooses it.

The request is a bare `GET https://api.github.com/repos/damceh/FokusKerja/releases/latest` with `Accept` and `User-Agent: FokusKerja` headers, no body, no cookies, no credentials and no identifier. It runs in an ephemeral `URLSession` that keeps nothing. The answer is read for one field, `tag_name`, which must be a plain numeric version of one to three parts (`1`, `1.2` or `1.2.3`), with an optional leading lowercase `v` as in this repository's `v0.2.0` tags. A tag with anything else in it (`1.2.3-rc1`, `nightly`) is reported as a failure, not guessed at. The result is either "up to date", or an alert offering the release page. The page link is built from the validated version, never copied from the response, so a hostile answer cannot send the user elsewhere. Nothing is downloaded or installed.

## Considered options

- **No check; point to the releases page.** Keeps "no network access" literally true. Most users never look, and an old build keeps running unnoticed.
- **Sparkle.** The usual answer, but it is a third-party dependency (the project has none), and its automatic install does not fit an ad-hoc signed app: every update would meet Gatekeeper again.
- **A background check once a day.** The most convenient, but the app would be online on its own, and every user's IP would reach GitHub daily without having asked.
- **A check only when the user chooses it (chosen).** One request, visible to the user because they caused it, and nothing happens unless they do.

## Consequences

- The README's "no network access" becomes "the only network request is Check for Updates…, when you choose it". Every other part of the app, including Agent Bots and the Claude Code hook, still makes none.
- GitHub learns the user's IP address and that a client called FokusKerja asked for the latest release, as for any visitor to the releases page.
- The unauthenticated API allows 60 requests an hour per IP. A shared network can hit that limit; the alert says so and offers the releases page.
- Adding any other request needs a new ADR and the README changed with it.
