#!/bin/bash
# Test the release gates without using the Keychain or contacting Apple.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/package.command
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
first=$(printf '%040d' 1)
second=$(printf '%040d' 2)
cert="1) $first \"Developer ID Application: Example (ABCDE12345)\""
other="2) $second \"Developer ID Application: Other (OTHER12345)\""
installer="3) $second \"Developer ID Installer: Example (ABCDE12345)\""
[[ $(printf '%s\n' "$other" "$cert" "$installer" | signing_hash ABCDE12345) == "$first" ]]
[[ -z $(echo "$installer" | signing_hash ABCDE12345) ]]
[[ -z $(echo "$cert" | signing_hash OTHER12345) ]]
[[ -z $(printf '%s\n' "$cert" "$cert" | signing_hash ABCDE12345) ]]

xcrun() {
    echo "$1 $2" >> "$temp/calls"
    [[ $1-$2 != "$failure" ]] || return 1
    case "$1 $2" in
        'notarytool submit') echo '{"id":"test-id"}' ;;
        'notarytool wait') printf '%s\n' "$reply" ;;
        'stapler staple'|'stapler validate') return 0 ;;
        *) exit 2 ;;
    esac
}
# A zero process exit alone is insufficient. Check Apple's status explicitly.
failure=''
for reply in '{"status":"Invalid"}' '{"status":"In Progress"}' '{}' 'invalid'; do
    if (finish_notarization "$temp/test.dmg" local-profile test-id) 2>/dev/null; then
        echo 'Unaccepted submission passed' >&2
        exit 1
    fi
    ! grep -q stapler "$temp/calls" || exit 1
done
reply='{"status":"Accepted"}'
for failure in notarytool-wait stapler-staple stapler-validate; do
    if (finish_notarization "$temp/test.dmg" local-profile test-id) 2>/dev/null; then
        echo "Failed operation passed: $failure" >&2
        exit 1
    fi
done
failure=''
: > "$temp/calls"
finish_notarization "$temp/test.dmg" local-profile test-id
[[ $(cat "$temp/calls") == $'notarytool wait\nstapler staple\nstapler validate' ]]

# A submission can be resumed using the same bytes, without uploading again.
commit=$(git rev-parse HEAD)
team=ABCDE12345
version=0.3.0
profile=local-profile
cd "$temp"
image="$temp/test.dmg"
printf 'test' > "$image"
failure=notarytool-submit
if (submit_image) >/dev/null 2>&1; then
    echo 'Failed upload passed' >&2
    exit 1
fi
failure=''
submit_image >/dev/null
[[ $(plutil -extract id raw "$pending/submission.json") == test-id ]]
cmp "$pending/submitted.dmg" "$image"
original=$commit
git() { echo "$original"; }
verify_identity() { [[ $1 == "$image" ]]; }
printf 'changed' > "$image"
resume_image
[[ $(cat "$image") == test ]]
[[ $(grep -c 'notarytool submit' "$temp/calls") == 2 ]]
original=changed
if (resume_image) 2>/dev/null; then
    echo 'Wrong commit passed' >&2
    exit 1
fi
echo 'Packaging checks passed'
