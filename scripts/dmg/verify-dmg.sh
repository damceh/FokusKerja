#!/usr/bin/env bash
# Checks that a FokusKerja DMG has everything the installer window needs, by mounting it read-only.
#
#   ./scripts/dmg/verify-dmg.sh dist/FokusKerja-0.3.0.dmg
#
# It cannot see how Finder draws the window. It does make sure that nothing the design depends on
# is missing or renamed: the app, the Applications link, the background, the layout and the icon.
set -euo pipefail

DMG_ARGUMENT="${1:?usage: verify-dmg.sh <dmg>}"
# Resolve the path before changing directory, so a relative path means what the caller meant.
DMG="$(cd "$(dirname "$DMG_ARGUMENT")" && pwd)/$(basename "$DMG_ARGUMENT")"
cd "$(dirname "$0")/../.."
MOUNT="$(mktemp -d /tmp/fk-verify-dmg.XXXXXX)"
trap 'hdiutil detach "$MOUNT" >/dev/null 2>&1 || true; rmdir "$MOUNT" 2>/dev/null || true' EXIT

# hdiutil's own message stays visible if the image cannot be mounted.
hdiutil attach -nobrowse -readonly -mountpoint "$MOUNT" "$DMG" >/dev/null

fail() { echo "error: $1" >&2; exit 1; }

[ "$(diskutil info "$MOUNT" | awk -F': *' '/Volume Name/ {print $2}')" = "FokusKerja" ] \
    || fail "the volume is not named FokusKerja, so the committed layout would not find its background"
[ -d "$MOUNT/FokusKerja.app" ] || fail "FokusKerja.app is missing"
codesign --verify --strict "$MOUNT/FokusKerja.app" || fail "the app in the DMG has an invalid signature"
[ "$(readlink "$MOUNT/Applications")" = "/Applications" ] || fail "Applications is not a link to /Applications"
cmp -s "$MOUNT/.background.tiff" scripts/dmg/background.tiff || fail ".background.tiff is missing or differs from scripts/dmg/background.tiff"
cmp -s "$MOUNT/.DS_Store" scripts/dmg/DS_Store.template || fail ".DS_Store is missing or differs from scripts/dmg/DS_Store.template"
cmp -s "$MOUNT/.VolumeIcon.icns" Resources/AppIcon.icns || fail ".VolumeIcon.icns is missing or differs from the app icon"
GetFileInfo -a "$MOUNT" | grep -q C || fail "the volume is not flagged as having a custom icon"

echo "DMG layout OK: $(basename "$DMG")"
