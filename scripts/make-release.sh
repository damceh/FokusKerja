#!/usr/bin/env bash
# Builds a universal (arm64 + x86_64) release build of FokusKerja, ad-hoc signs it and packs it
# into dist/FokusKerja-<version>.dmg: the app, an /Applications shortcut, and the installer window
# design from scripts/dmg.
#
# Set RELEASE_TAG (for example v0.3.0) to refuse building when the tag and the version in
# Info.plist disagree. The release workflow always sets it.
set -euo pipefail

APP_NAME="FokusKerja"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Info.plist)"
RELEASE_DIR="dist/release"
APP_BUNDLE="${RELEASE_DIR}/${APP_NAME}.app"
STAGING="${RELEASE_DIR}/dmg-staging"
DMG="dist/${APP_NAME}-${VERSION}.dmg"

if [ -n "${RELEASE_TAG:-}" ] && [ "$RELEASE_TAG" != "v${VERSION}" ]; then
    echo "error: tag ${RELEASE_TAG} does not match CFBundleShortVersionString ${VERSION} in Info.plist" >&2
    exit 1
fi

echo "Building ${APP_NAME} ${VERSION} (release, universal)..."
swift build -c release --arch arm64 --arch x86_64
BINARY="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/${APP_NAME}"

echo "Bundling ${APP_BUNDLE}..."
rm -rf "$RELEASE_DIR"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources" "$STAGING"
cp "$BINARY" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp Info.plist "$APP_BUNDLE/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
# English and Indonesian strings: Resources/Localizable.xcstrings becomes <lang>.lproj/Localizable.strings.
xcrun xcstringstool compile Resources/Localizable.xcstrings --output-directory "$APP_BUNDLE/Contents/Resources"

# The bundle holds one executable and no nested code, so `--deep` (deprecated) is not needed.
codesign --force --sign - "$APP_BUNDLE"
codesign --verify --strict "$APP_BUNDLE"

ARCHS="$(lipo -archs "$APP_BUNDLE/Contents/MacOS/$APP_NAME")"
echo "Architectures: ${ARCHS}"
case "$ARCHS" in
    *arm64*x86_64* | *x86_64*arm64*) ;;
    *) echo "error: expected a universal binary (arm64 + x86_64), got: ${ARCHS}" >&2; exit 1 ;;
esac

echo "Packing ${DMG}..."
cp -R "$APP_BUNDLE" "$STAGING/"
ln -s /Applications "$STAGING/Applications"
# The installer window: a picture behind the icons, and Finder's layout for it (committed, see
# scripts/dmg/regenerate-layout.sh). Dot files, so Finder keeps them out of sight. The layout names
# the volume ("FokusKerja") and the file ".background.tiff", so neither may change on its own.
cp scripts/dmg/background.tiff "$STAGING/.background.tiff"
cp scripts/dmg/DS_Store.template "$STAGING/.DS_Store"
cp Resources/AppIcon.icns "$STAGING/.VolumeIcon.icns"
rm -f "$DMG"
# Two steps, because the "custom volume icon" flag has to be set on the mounted volume: it does not
# carry over from the staging folder. Build a writable image, flag it, then compress it.
WRITABLE="${RELEASE_DIR}/${APP_NAME}-writable.dmg"
MOUNT="$(mktemp -d /tmp/fk-release-mount.XXXXXX)"
# Whatever happens below, leave nothing mounted and no mount folder behind.
trap 'hdiutil detach -force "$MOUNT" >/dev/null 2>&1 || true; rmdir "$MOUNT" 2>/dev/null || true' EXIT
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGING" -ov -format UDRW "$WRITABLE" >/dev/null
hdiutil attach -nobrowse -noverify -mountpoint "$MOUNT" "$WRITABLE" >/dev/null
SetFile -a C "$MOUNT"
for attempt in 1 2 3 4 5; do   # Spotlight can hold the volume for a moment
    hdiutil detach "$MOUNT" >/dev/null 2>&1 && break
    sleep 1
done
# Converting an image that is still mounted would pack a half-written volume.
if [ -e "$MOUNT/.VolumeIcon.icns" ]; then
    echo "error: could not unmount the writable image at $MOUNT" >&2
    exit 1
fi
hdiutil convert "$WRITABLE" -format UDZO -ov -o "$DMG" >/dev/null
rm -f "$WRITABLE"
rm -rf "$STAGING"
hdiutil verify "$DMG" >/dev/null
./scripts/dmg/verify-dmg.sh "$DMG"

echo
echo "Done: ${DMG} ($(du -h "$DMG" | cut -f1))"
shasum -a 256 "$DMG"
