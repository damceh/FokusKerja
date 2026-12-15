#!/usr/bin/env bash
# Builds a universal (arm64 + x86_64) release build of FokusKerja, ad-hoc signs it and packs it
# into dist/FokusKerja-<version>.dmg together with an /Applications shortcut.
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
rm -f "$DMG"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGING" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$STAGING"
hdiutil verify "$DMG" >/dev/null

echo
echo "Done: ${DMG} ($(du -h "$DMG" | cut -f1))"
shasum -a 256 "$DMG"
