#!/usr/bin/env bash
# Rebuilds the two committed assets of the DMG installer window:
#
#   scripts/dmg/background.tiff    the picture behind the icons, 1x and 2x in one file
#   scripts/dmg/DS_Store.template  Finder's layout: window size, icon positions, background
#
# Run it when the design or the layout changes. Nothing else needs it: make-release.sh just copies
# the two files. It needs Xcode's swift, and installs the packages pinned in requirements.txt into a
# throwaway virtualenv (used only to write the .DS_Store, never at release time).
set -euo pipefail
cd "$(dirname "$0")/../.."

WORK="$(mktemp -d /tmp/fk-dmg-layout.XXXXXX)"
trap 'hdiutil detach "$WORK/mnt" >/dev/null 2>&1 || true; rm -rf "$WORK"' EXIT

echo "Rendering the background..."
./scripts/dmg/render-background.swift scripts/dmg
tiffutil -cathidpicheck scripts/dmg/background.png scripts/dmg/background@2x.png -out scripts/dmg/background.tiff

echo "Installing the pinned dmgbuild in a throwaway virtualenv..."
python3 -m venv "$WORK/venv"
"$WORK/venv/bin/pip" install --quiet -r scripts/dmg/requirements.txt

echo "Laying out a sample installer..."
mkdir -p "$WORK/src/FokusKerja.app"
"$WORK/venv/bin/dmgbuild" -s scripts/dmg/dmg-settings.py \
    -D app="$WORK/src/FokusKerja.app" -D background="$PWD/scripts/dmg/background.tiff" \
    FokusKerja "$WORK/layout.dmg" >/dev/null

mkdir -p "$WORK/mnt"
hdiutil attach -nobrowse -readonly -mountpoint "$WORK/mnt" "$WORK/layout.dmg" >/dev/null
cp "$WORK/mnt/.DS_Store" scripts/dmg/DS_Store.template
for attempt in 1 2 3 4 5; do   # Spotlight can hold the volume for a moment
    hdiutil detach "$WORK/mnt" >/dev/null 2>&1 && break
    sleep 1
done
hdiutil detach -force "$WORK/mnt" >/dev/null 2>&1 || true

echo "Done: scripts/dmg/background.tiff and scripts/dmg/DS_Store.template"
