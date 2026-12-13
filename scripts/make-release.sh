#!/usr/bin/env bash
# Builds a universal (arm64 + x86_64) release build of FokusKerja, ad-hoc signs it and packs it
# into dist/FokusKerja-<version>.dmg together with an /Applications shortcut.
set -euo pipefail

APP_NAME="FokusKerja"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Info.plist)"
RELEASE_DIR="dist/release"
APP_BUNDLE="${RELEASE_DIR}/${APP_NAME}.app"
STAGING="${RELEASE_DIR}/dmg-staging"
DMG="dist/${APP_NAME}-${VERSION}.dmg"

echo "Building ${APP_NAME} ${VERSION} (release, universal)..."
swift build -c release --arch arm64 --arch x86_64
BINARY="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/${APP_NAME}"

echo "Bundling ${APP_BUNDLE}..."
rm -rf "$RELEASE_DIR"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources" "$STAGING"
cp "$BINARY" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp Info.plist "$APP_BUNDLE/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP_BUNDLE/Contents/Resources/AppIcon.icns"

codesign --force --deep --sign - "$APP_BUNDLE"
codesign --verify --deep --strict "$APP_BUNDLE"
echo "Architectures: $(lipo -archs "$APP_BUNDLE/Contents/MacOS/$APP_NAME")"

echo "Packing ${DMG}..."
cp -R "$APP_BUNDLE" "$STAGING/"
ln -s /Applications "$STAGING/Applications"
rm -f "$DMG"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGING" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$STAGING"

echo
echo "Done: ${DMG} ($(du -h "$DMG" | cut -f1))"
shasum -a 256 "$DMG"
