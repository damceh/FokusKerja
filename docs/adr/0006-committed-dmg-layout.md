---
status: accepted
---

# The DMG installer window is committed as a picture and a Finder layout

FokusKerja is distributed as an ad-hoc signed DMG, and every new user meets Gatekeeper's block on the first launch. The DMG window is the one place the project controls before that moment, so it does two jobs: it shows the drag to Applications, and it prints the first-launch steps (System Settings › Privacy & Security › Open Anyway, and right-click › Open on macOS 14), in English with an Indonesian line under each.

The window is two committed assets in `scripts/dmg/`: `background.tiff` (the picture, 1x and 2x in one file) and `DS_Store.template` (Finder's layout: window size, icon positions and the link to the picture). They are generated from `render-background.swift` (the picture), `dmg-settings.py` (the layout), `requirements.txt` (the pinned tools) and `regenerate-layout.sh`, which runs them; regenerating updates both assets, and the release build copies only the two assets. `make-release.sh` copies the picture to `.background.tiff` and the layout to `.DS_Store` in the image, and needs no extra package: `hdiutil`, `SetFile`, `diskutil` and `GetFileInfo`, which come with macOS and Xcode's command line tools, build and check the image.

## Considered options

- **Run `dmgbuild` in every release build.** The simplest to change, but the release pipeline, which holds a `contents: write` token, would install a third-party package from PyPI on every run, and a changed or removed package would break a release.
- **Drive Finder with AppleScript** (the approach of `create-dmg`). Needs a GUI session and an open Finder window, is flaky on a headless runner, and touches the Finder of whoever builds locally.
- **Write the `.DS_Store` ourselves.** The format is undocumented and easy to get subtly wrong.
- **Generate the layout once with `dmgbuild` and commit the result (chosen).** `scripts/dmg/regenerate-layout.sh` installs the packages pinned in `scripts/dmg/requirements.txt` into a throwaway virtualenv, renders the picture, lays out a sample image and keeps its `.DS_Store`. Release builds stay deterministic and dependency-free.

## Consequences

- The layout names the volume (`FokusKerja`) and the file `.background.tiff`, so neither may change on its own. `verify-dmg.sh` (run by `make-release.sh`) mounts the finished image and fails if anything differs, and tests keep the picture, the settings and the render script agreeing on icon positions and sizes.
- Finder, not the project, draws the icon labels, in black or white depending on the user's appearance. On a dark picture that is unreadable in one mode, so each label sits on a mid-tone plate (`#777777`, about 4.5:1 against both). The plates must stay under the icons if the positions change.
- The picture is 440 pt tall while the window's content area is 400 pt, because the title bar height differs between macOS versions and Finder anchors the picture at the top left. Everything that matters stays in the top 390 pt.
- Text in the picture cannot follow the system language, hence the two lines per step. The macOS menu names in it are the English ones.
- The volume's custom icon flag has to be set on the mounted volume, not the staging folder, so the image is built writable, flagged, then converted to a compressed one.
- A binary file (`DS_Store.template`) and a 1 MB TIFF are in the repository, and regenerating them adds to its history.
