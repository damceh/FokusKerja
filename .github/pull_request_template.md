<!-- Title: conventional commit style, for example `feat(agents): add a thing`. Pull requests are squash-merged, so the title becomes the commit subject. -->

## Summary

<!-- What changes and why, in two or three sentences. Link an issue if there is one: Fixes #123 -->

## Changes

<!-- Group by area. Call out anything that writes outside the app's own data, asks for a permission or touches the network. -->

## How I verified it

- [ ] `swift build` finishes with zero warnings
- [ ] `swift test` passes
- [ ] Ran `./scripts/run.sh` and checked the changed screens against `DESIGN.md`
- [ ] Checked with Reduce Motion on, if motion changed

<!-- Paste what you ran, and say what you could not check. -->

## Checklist

- [ ] User-visible changes are in `CHANGELOG.md` under `[Unreleased]`
- [ ] A decision with real alternatives has an ADR in `docs/adr/`, and `README.md`, `DESIGN.md` and `docs/` match the behavior
- [ ] No agent transcript text or hook payload text is stored, logged or shown, and any other user data the change keeps is intentional and documented
- [ ] Tests and manual checks use temporary paths, never real `~/.claude` or Application Support files
- [ ] No new dependency or network access, and no idle loops or wakeups beyond what an opt-in feature needs

## Notes for the reviewer

<!-- Risky spots, follow-ups, and screenshots or a short recording for UI changes. -->
