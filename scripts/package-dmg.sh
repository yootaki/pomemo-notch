#!/bin/bash
# Build an ad hoc signed, unnotarized DMG. Never uploads anything.
set -euo pipefail
cd "$(dirname "$0")/.."

version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo 'Invalid app version.' >&2; exit 1; }
name="Pomemo-Notch-$version-universal-unnotarized.dmg"
work=$(mktemp -d /tmp/pomemo-dmg.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
stage="$work/stage"
app="$stage/Pomemo Notch.app"

# Stage only the freshly built bundle and a shortcut to Applications.
BUILD_DIR="$stage" bash build.sh --universal
codesign --display --verbose=2 "$app" 2>&1 | grep -x 'Signature=adhoc'
ln -s /Applications "$stage/Applications"

# HFS+ preserves the executable mode and the symlink without a writable mount.
hdiutil makehybrid -hfs -hfs-volume-name 'Pomemo Notch' -o "$work/source.dmg" "$stage"
hdiutil convert "$work/source.dmg" -format UDZO -o "$work/$name"
hdiutil verify "$work/$name"

mkdir -p build/dmg
out=$(mktemp -d "$PWD/build/dmg/$version.XXXXXXXX")
cp -X "$work/$name" "$out/$name"
cmp "$work/$name" "$out/$name"
cd "$out"
/usr/bin/shasum -a 256 "$name" > "$name.sha256"
/usr/bin/shasum -a 256 -c "$name.sha256"
echo 'No Developer ID signature or Apple notarization. macOS may block first launch.'
echo "Output: $out"
