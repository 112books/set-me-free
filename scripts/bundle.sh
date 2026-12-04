#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
APP=build/SetMeFree.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/SetMeFree "$APP/Contents/MacOS/"
cp Resources/Info.plist "$APP/Contents/"

# App icon: render from code (IconArt) into an .icns
ICONSET=build/AppIcon.iconset
rm -rf "$ICONSET"; mkdir -p "$ICONSET"
BIN=.build/release/SetMeFree
for s in 16 32 128 256 512; do
  "$BIN" --render-icon $s "$ICONSET/icon_${s}x${s}.png"
  "$BIN" --render-icon $((s*2)) "$ICONSET/icon_${s}x${s}@2x.png"
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$APP"
echo "OK: $APP"
