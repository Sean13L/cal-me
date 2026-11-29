#!/bin/zsh
# Builds CalMe in release mode and wraps it into build/CalMe.app (ad-hoc signed).
set -euo pipefail
cd "${0:A:h}/.."

swift build -c release
BIN="$(swift build -c release --show-bin-path)"
APP=build/CalMe.app

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/CalMe" "$BIN/calme-mcp" "$APP/Contents/MacOS/"
# SwiftPM resource bundles; Bundle.module looks next to the executable and in Resources.
for b in CalMe_CalMe CalMe_CalMeCore; do cp -R "$BIN/$b.bundle" "$APP/Contents/Resources/"; done
cp scripts/Info.plist "$APP/Contents/Info.plist"

codesign --force --deep -s - "$APP"
echo "Built $APP"
