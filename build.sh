#!/bin/bash
# Builds "Ondinha Player.app", a universal binary for Apple Silicon and Intel.
#
#   ./build.sh            build into build/
#   ./build.sh install    build and install into /Applications
#   ./build.sh zip        build and package build/OndinhaPlayer-<version>.zip for a release
set -euo pipefail
cd "$(dirname "$0")"

NAME="Ondinha Player"
EXECUTABLE="OndinhaPlayer"
APP="build/$NAME.app"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Resources/Info.plist)
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

step() { printf "\033[1;34m==>\033[0m %s\n" "$*"; }

build_binary() {
  for arch in arm64 x86_64; do
    step "Compiling $arch"
    swift build -c release --arch "$arch" --product "$EXECUTABLE" >/dev/null
  done
  mkdir -p build
  lipo -create .build/{arm64,x86_64}-apple-macosx/release/"$EXECUTABLE" -output "build/$EXECUTABLE"
  strip -x "build/$EXECUTABLE"
}

build_icon() {
  [ -f Resources/AppIcon.icns ] && return
  step "Drawing icon"
  local iconset=build/AppIcon.iconset
  mkdir -p "$iconset"
  swift scripts/make-icon.swift Resources/logo.png build/icon.png
  for size in 16 32 128 256 512; do
    sips -z $size $size build/icon.png --out "$iconset/icon_${size}x${size}.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) build/icon.png --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
  done
  iconutil -c icns "$iconset" -o Resources/AppIcon.icns
}

bundle() {
  step "Bundling $NAME $VERSION"
  rm -rf "$APP"
  mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
  mv "build/$EXECUTABLE" "$APP/Contents/MacOS/"
  cp Resources/Info.plist "$APP/Contents/"
  cp Resources/AppIcon.icns "$APP/Contents/Resources/"
  # The window shows the logo at 64 pt; 256 px covers Retina and Now Playing at a quarter of the memory.
  sips -Z 256 Resources/logo.png --out "$APP/Contents/Resources/logo.png" >/dev/null
  codesign --force --sign - "$APP" 2>/dev/null
  echo "    $APP ($(du -sh "$APP" | cut -f1))"
}

install_app() {
  step "Installing to /Applications"
  rm -rf "/Applications/$NAME.app"
  cp -R "$APP" /Applications/
  # Only the installed copy should handle audio files, not the one in build/.
  "$LSREGISTER" -u "$PWD/$APP" 2>/dev/null || true
  "$LSREGISTER" -f "/Applications/$NAME.app"
}

package_zip() {
  local zip="build/$EXECUTABLE-$VERSION.zip"
  step "Packaging $zip"
  rm -f "$zip"
  ditto -c -k --keepParent "$APP" "$zip"
}

build_binary
build_icon
bundle
case "${1:-}" in
  install) install_app ;;
  zip) package_zip ;;
  "") ;;
  *) echo "unknown command: $1" >&2; exit 1 ;;
esac
