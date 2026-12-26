#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
build="${BUILD_DIR:-$PWD/.build}"
mkdir -p "$build"
stage="$(mktemp -d "$build/stage.XXXXXX")"
app="$stage/LayoutTap.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Resources/Info.plist "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist"
swiftc -module-cache-path "$build/cache" Scripts/Icon.swift -o "$build/Icon"
"$build/Icon" "$app/Contents/Resources/LayoutTap.icns"
parts=()
for arch in arm64 x86_64; do
    binary="$stage/LayoutTap-$arch"
    swiftc -swift-version 5 -O -whole-module-optimization -module-cache-path "$build/cache" \
      -target "$arch-apple-macosx13.0" Sources/*.swift -o "$binary"
    parts+=("$binary")
done
lipo -create "${parts[@]}" -output "$app/Contents/MacOS/LayoutTap"
codesign --force --sign - "$app"
codesign --verify --deep --strict --verbose=2 "$app"
lipo -archs "$app/Contents/MacOS/LayoutTap"
if [[ -e "$build/LayoutTap.app" ]]; then
    mv "$build/LayoutTap.app" "$stage/Previous.build-only"
fi
mv "$app" "$build/LayoutTap.app"
echo "$build/LayoutTap.app"
