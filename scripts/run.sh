#!/usr/bin/env bash
set -euo pipefail

APP_NAME="FokusKerja"
BUILD_DIR=".build/debug"
APP_BUNDLE="dist/${APP_NAME}.app"

echo "Building ${APP_NAME}..."
swift build

echo "Bundling ${APP_BUNDLE}..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BUILD_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "Info.plist" "$APP_BUNDLE/Contents/Info.plist"

codesign --force --deep --sign - "$APP_BUNDLE"

pkill -x "$APP_NAME" 2>/dev/null || true
open "$APP_BUNDLE"
echo "${APP_NAME} launched in Menu Bar."
