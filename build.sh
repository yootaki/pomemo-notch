#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

app="${BUILD_DIR:-build}/Pomemo Notch.app"
binary="$app/Contents/MacOS/PomemoNotch"
mkdir -p "$app/Contents/MacOS"
cp -X Info.plist "$app/Contents/Info.plist"
xcrun swiftc -O -target "$(uname -m)-apple-macos14.0" FaceFrames.swift main.swift -o "$binary"

# Some synced folders add Finder metadata that prevents ad hoc signing.
if xattr -p com.apple.FinderInfo "$app" >/dev/null 2>&1; then
    xattr -d com.apple.FinderInfo "$app"
fi
codesign --force --sign - "$app"
codesign --verify "$app"
"$binary" --self-test
