#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

app="${BUILD_DIR:-build}/Pomemo Notch.app"
binary="$app/Contents/MacOS/PomemoNotch"
minimum=$(plutil -extract LSMinimumSystemVersion raw Info.plist)
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp -X Info.plist "$app/Contents/Info.plist"
cp -X LICENSE "$app/Contents/Resources/LICENSE"

compile() {
    xcrun swiftc -O -target "$1-apple-macos$minimum" -module-name PomemoNotch \
        -file-prefix-map "$PWD"=. FaceFrames.swift main.swift -o "$2"
}

case "${1:-}" in
    --universal)
        slices=$(mktemp -d)
        trap 'rm -rf "$slices"' EXIT
        compile arm64 "$slices/arm64"
        compile x86_64 "$slices/x86_64"
        xcrun lipo -create "$slices/arm64" "$slices/x86_64" -output "$binary"
        xcrun lipo "$binary" -verify_arch arm64 x86_64
        ;;
    "") compile "$(uname -m)" "$binary" ;;
    *) echo 'Usage: bash build.sh [--universal]' >&2; exit 2 ;;
esac

# Some synced folders add Finder metadata that prevents ad hoc signing.
if xattr -p com.apple.FinderInfo "$app" >/dev/null 2>&1; then
    xattr -d com.apple.FinderInfo "$app"
fi
codesign --force --sign - --options runtime --timestamp=none "$app"
codesign --verify --strict --all-architectures "$app"
"$binary" --self-test
