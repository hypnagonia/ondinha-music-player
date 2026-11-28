#!/bin/bash
# Builds "Ondinha Player.app" (universal: arm64 + x86_64). No Xcode project needed.
#   ./build.sh            -> build/Ondinha Player.app
#   ./build.sh install    -> also copies to /Applications
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Ondinha Player.app"
MIN=12.0
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/obj

for arch in arm64 x86_64; do
  swiftc -O -swift-version 5 -target "$arch-apple-macos$MIN" \
    Sources/*.swift -o "build/obj/OndinhaPlayer-$arch"
done
lipo -create build/obj/OndinhaPlayer-* -output "$APP/Contents/MacOS/OndinhaPlayer"
strip -x "$APP/Contents/MacOS/OndinhaPlayer"

cp Resources/Info.plist "$APP/Contents/"
if [ ! -f Resources/AppIcon.icns ]; then
  ICON=build/AppIcon.iconset; mkdir -p "$ICON"
  swift scripts/make-icon.swift Resources/logo.png build/icon.png
  for s in 16 32 128 256 512; do
    sips -z $s $s build/icon.png --out "$ICON/icon_${s}x${s}.png" >/dev/null
    sips -z $((s*2)) $((s*2)) build/icon.png --out "$ICON/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICON" -o Resources/AppIcon.icns
fi
cp Resources/AppIcon.icns Resources/logo.png "$APP/Contents/Resources/"

codesign --force --sign - "$APP" >/dev/null
echo "Built $APP ($(du -sh "$APP" | cut -f1))"

if [ "${1:-}" = "install" ]; then
  rm -rf "/Applications/Ondinha Player.app"
  cp -R "$APP" /Applications/
  LSR=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
  # Only the installed copy should handle audio files, not the one in build/.
  "$LSR" -u "$PWD/$APP" 2>/dev/null || true
  "$LSR" -f "/Applications/Ondinha Player.app"
  echo "Installed to /Applications/Ondinha Player.app"
fi
