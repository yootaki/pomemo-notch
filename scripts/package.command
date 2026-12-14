#!/bin/bash
# Run on the signing Mac. Only the interactive release flow uploads a DMG to Apple.
set -euo pipefail

fail() { echo "$*" >&2; exit 1; }

# Return one exact identity. Never guess between teams or duplicate certificates.
signing_hash() {
    awk -v team="$1" '
        /"Developer ID Application: / && $NF == "(" team ")\"" &&
        length($2) == 40 && $2 ~ /^[[:xdigit:]]+$/ { key = $2; matches++ }
        END { if (matches == 1) print key }'
}

choose_identity() {
    local identities
    identities=$(security find-identity -v -p codesigning)
    if ! grep -q '"Developer ID Application: ' <<< "$identities"; then
        fail 'No usable Developer ID Application identity. See docs/RELEASING.md.'
    fi
    echo 'Choose the team that owns this release. Its name will appear in the signature.'
    printf '%s\n' "$identities" | sed -n 's/^.*"Developer ID Application: \(.*\)"$/  \1/p'
    read -r -p 'Signing Team ID (10 characters): ' team
    [[ $team =~ ^[A-Z0-9]{10}$ ]] || fail 'Invalid Team ID.'
    identity=$(signing_hash "$team" <<< "$identities")
    [[ -n $identity ]] || fail 'Expected exactly one valid Developer ID Application identity for that team.'
    profile="PomemoNotch-$team"
}

prepare_notary() {
    local answer apple_id
    if xcrun notarytool history --keychain-profile "$profile" >/dev/null 2>&1; then
        return
    fi
    echo "Could not verify the Keychain profile $profile. Check your connection."
    read -r -p 'Create or update this profile using Apple’s secure password prompt? [y/N] ' answer
    [[ $answer == y || $answer == Y ]] || fail 'Stopped before signing.'
    read -r -p 'Apple Account email for the selected team: ' apple_id
    [[ $apple_id == ?*@?* ]] || fail 'Enter the email for your Apple Account.'
    echo 'Enter an app-specific password at the next prompt.'
    xcrun notarytool store-credentials "$profile" --apple-id "$apple_id" --team-id "$team"
}

finish_notarization() {
    local image=$1 keychain_profile=$2 request=$3 result status
    result=$(xcrun notarytool wait "$request" --keychain-profile "$keychain_profile" --output-format json) ||
        fail 'Could not finish waiting. Check the submission and resume later.'
    status=$(plutil -extract status raw -o - - <<< "$result" 2>/dev/null || true)
    [[ $status == Accepted ]] || fail "Notarization not accepted ($status). Submission ID $request"
    xcrun stapler staple "$image" || fail 'Could not attach the notarization ticket.'
    xcrun stapler validate "$image" || fail 'Invalid notarization ticket.'
}

submit_image() {
    mkdir -p build/pending
    pending=$(mktemp -d "build/pending/$version.XXXXXXXX")
    cp -X "$image" "$pending/submitted.dmg"
    cmp "$image" "$pending/submitted.dmg"
    printf '%s\n' "$commit" > "$pending/commit"
    printf '%s\n' "$team" > "$pending/team"
    echo "To resume after submission, run bash scripts/package.command resume $pending"
    xcrun notarytool submit "$image" --keychain-profile "$profile" --no-wait \
        --output-format json > "$pending/submission.json" ||
        fail 'Submission failed. Check notarytool history before retrying.'
}

resume_image() {
    [[ $pending =~ ^build/pending/[0-9.]+[[:alnum:]]{8}$ && -d $pending ]] ||
        fail 'Use the relative build/pending/... folder printed during submission.'
    commit=$(cat "$pending/commit")
    [[ $commit == "$(git rev-parse HEAD)" ]] || fail 'Check out the original commit before resuming.'
    team=$(cat "$pending/team")
    [[ $team =~ ^[A-Z0-9]{10}$ ]] || fail 'Invalid signing team.'
    profile="PomemoNotch-$team"
    cp -X "$pending/submitted.dmg" "$image"
    verify_identity "$image"
}

verify_identity() {
    local details
    codesign --verify --strict --all-architectures "$1"
    details=$(codesign --display --verbose=4 "$1" 2>&1)
    grep -q '^Authority=Developer ID Application: ' <<< "$details" || fail 'Unexpected signer.'
    grep -qx "TeamIdentifier=$team" <<< "$details" || fail 'Signing team mismatch.'
    if [[ $1 == *.app ]]; then
        grep -q 'flags=.*runtime' <<< "$details" || fail 'Missing hardened runtime.'
    fi
    grep -q '^Timestamp=' <<< "$details" || fail 'Missing secure timestamp.'
}

make_image() {
    # Build a clean HFS+ volume without mounting a writable image.
    ln -s /Applications "$stage/Applications"
    hdiutil makehybrid -hfs -hfs-volume-name 'Pomemo Notch' -o "$work/source.dmg" "$stage"
    hdiutil convert "$work/source.dmg" -format UDZO -o "$image"
    hdiutil verify "$image"
}

verify_release() {
    local mount="$work/mounted" installed="$work/mounted/Pomemo Notch.app"
    verify_identity "$image"
    hdiutil verify "$image"
    spctl --assess --type open --context context:primary-signature --verbose=2 "$image"
    mkdir "$mount"
    hdiutil attach -readonly -nobrowse -mountpoint "$mount" "$image"
    mounted=true
    [[ $(readlink "$mount/Applications") == /Applications ]] || fail 'Missing Applications link.'
    verify_identity "$installed"
    xcrun lipo "$installed/Contents/MacOS/PomemoNotch" -verify_arch arm64 x86_64
    spctl --assess --type execute --verbose=2 "$installed"
    "$installed/Contents/MacOS/PomemoNotch" --self-test
    hdiutil detach "$mount"
    mounted=false
}

cleanup() {
    if [[ $mounted == true ]]; then
        hdiutil detach "$work/mounted" || return
    fi
    rm -rf "$work"
}

prepare_release() {
    local answer
    [[ -t 0 ]] || fail 'Run this command interactively on the signing Mac.'
    [[ -z $(git status --porcelain --untracked-files=normal) ]] || fail 'Commit or set aside local changes first.'
    commit=$(git rev-parse HEAD)
    echo "Pomemo Notch $version · $commit"
    choose_identity
    prepare_notary
    echo "This signs the app and DMG for $team and submits the DMG to Apple for notarization."
    echo 'Nothing will be published on GitHub.'
    read -r -p 'Continue? [y/N] ' answer
    [[ $answer == y || $answer == Y ]] || fail 'Cancelled.'
}

build_signed_image() {
    local bundle_id
    mkdir "$work/src"
    git archive "$commit" build.sh Info.plist main.swift FaceFrames.swift LICENSE | tar -xf - -C "$work/src"
    BUILD_DIR="$stage" bash "$work/src/build.sh" --universal
    bundle_id=$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")
    codesign --force --sign "$identity" --options runtime --timestamp "$app"
    verify_identity "$app"
    "$app/Contents/MacOS/PomemoNotch" --self-test
    make_image
    codesign --sign "$identity" --timestamp --identifier "$bundle_id.dmg" "$image"
    verify_identity "$image"
}

package() {
    local name request output
    version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
    [[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail 'Invalid version in Info.plist.'
    name="Pomemo-Notch-$version-universal"
    if [[ $mode == release ]]; then
        prepare_release
    elif [[ $mode == preview ]]; then
        name="$name-preview"
    fi

    work=$(mktemp -d /tmp/pomemo-dmg.XXXXXXXX)
    mounted=false
    trap cleanup EXIT
    stage="$work/stage"
    app="$stage/Pomemo Notch.app"
    image="$work/$name.dmg"
    if [[ $mode == preview ]]; then
        BUILD_DIR="$stage" bash build.sh --universal
        make_image
        echo 'Local preview only. Do not distribute this build.'
    else
        if [[ $mode == resume ]]; then
            resume_image
        else
            build_signed_image
            submit_image
        fi
        request=$(plutil -extract id raw "$pending/submission.json")
        [[ $request =~ ^[A-Fa-f0-9-]{36}$ ]] || fail 'Invalid Apple submission ID.'
        echo "Waiting for $request"
        finish_notarization "$image" "$profile" "$request"
        verify_release
        mode=release
    fi

    mkdir -p "build/$mode"
    output=$(mktemp -d "$PWD/build/$mode/$version.XXXXXXXX")
    cp -X "$image" "$output/$name.dmg"
    cmp "$image" "$output/$name.dmg"
    (cd "$output" && /usr/bin/shasum -a 256 "$name.dmg" > "$name.dmg.sha256" &&
        /usr/bin/shasum -a 256 -c "$name.dmg.sha256")
    echo "Output: $output"
    if [[ $mode == release ]]; then
        echo "Use commit $commit for tag v$version."
        open -R "$output/$name.dmg" || true
    fi
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    cd "$(dirname "$0")/.."
    mode=${1:-release}
    case "$mode" in
        check)
            xcrun --find notarytool >/dev/null
            xcrun --find stapler >/dev/null
            security find-identity -v -p codesigning | awk '
                /"Developer ID Application: / { n++ }
                END { print n+0, "usable Developer ID Application identities"; exit (n == 0) }'
            ;;
        release|preview) package ;;
        resume) pending=${2:-}; package ;;
        *) fail 'Usage: bash scripts/package.command [check|preview|release|resume FOLDER]' ;;
    esac
fi
