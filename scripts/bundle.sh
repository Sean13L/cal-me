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
cp scripts/CalMe-mark.png "$APP/Contents/Resources/"
# CalMe.icon (edit in Icon Composer) → Assets.car with the light, dark and tinted icons, plus CalMe.icns. Needs full Xcode.
xcrun actool scripts/CalMe.icon --compile "$APP/Contents/Resources" --app-icon CalMe --platform macosx \
  --minimum-deployment-target 26.0 --output-partial-info-plist build/icon-info.plist --errors --warnings
cp scripts/Info.plist "$APP/Contents/Info.plist"

# Ad-hoc signatures change every build, and macOS keys Calendar access to the signature.
# Pinning the designated requirement to the bundle id keeps the grant across rebuilds.
codesign --force -s - --identifier app.calme.calme-mcp "$APP/Contents/MacOS/calme-mcp"
codesign --force -s - --identifier app.calme.CalMe -r='designated => identifier "app.calme.CalMe"' "$APP"
echo "Built $APP"
