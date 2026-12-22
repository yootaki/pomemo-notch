#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

app="${BUILD_DIR:-build}/Pomemo Notch.app"
binary="$app/Contents/MacOS/PomemoNotch"
minimum=$(plutil -extract LSMinimumSystemVersion raw Info.plist)
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp -X Info.plist "$app/Contents/Info.plist"
cp -X LICENSE "$app/Contents/Resources/LICENSE"
cp -X CatWheel.png "$app/Contents/Resources/CatWheel.png"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
resources="$app/Contents/Resources"
cp -X AppIcon.png "$resources/classic.png"
generator="$work/Icons.app/Contents"
mkdir -p "$generator/MacOS" "$generator/Resources"
cp Info.plist "$generator/"
cp CatWheel.png "$generator/Resources/"
xcrun swiftc -D EXPORT_ICONS FaceFrames.swift PanelShortcut.swift main.swift -o "$generator/MacOS/PomemoNotch"
selected=$("$generator/MacOS/PomemoNotch")
cp "$generator/Resources/"*.png "$resources/"
style="${POMEMO_ICON:-classic}"
if [[ "$style" == current ]]; then style="$selected"; fi
case "$style" in
    classic|white|morning|day|dusk|night) ;;
    *) echo "Invalid POMEMO_ICON" >&2; exit 2 ;;
esac
echo "App icon: $style"
icons="$work/AppIcon.iconset"
mkdir -p "$icons"
for size in 16 32 128 256 512; do
  name="$icons/icon_${size}x${size}"
  sips -z "$size" "$size" "$resources/$style.png" --out "$name.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" "$resources/$style.png" --out "$name@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/AppIcon.icns"

compile() {
    xcrun swiftc -O -target "$1-apple-macos$minimum" -module-name PomemoNotch \
        -file-prefix-map "$PWD"=. FaceFrames.swift PanelShortcut.swift main.swift -o "$2"
}

case "${1:-}" in
    --universal)
        compile arm64 "$work/arm64"
        compile x86_64 "$work/x86_64"
        xcrun lipo -create "$work/arm64" "$work/x86_64" -output "$binary"
        case "$(xcrun lipo -archs "$binary")" in
            "arm64 x86_64"|"x86_64 arm64") ;;
            *) echo "Missing universal slices" >&2; exit 1 ;;
        esac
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
