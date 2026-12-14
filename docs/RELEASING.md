# Releasing Pomemo Notch

These steps are for the maintainer. A Mac with full Xcode builds one DMG for both Apple silicon and Intel. The signing key stays in the Mac’s Keychain. The script sends the signed DMG to Apple for notarization and leaves publication to you.

## Prepare the Mac

1. Open [Apple Developer](https://developer.apple.com/account/) and check the **Team ID** under **Membership details**. The developer name and Team ID are visible in the distributed signature.
2. In Xcode, open **Settings → Apple Accounts**, select the account and team, and open **Manage Certificates**. Use an existing **Developer ID Application** certificate with its private key. If needed, the Account Holder can [create one](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/). An Installer certificate is for a different format.
3. Run `bash scripts/package.command check` to count usable Developer ID Application identities. If two belong to the same team, select a Mac or Keychain with just the intended identity available. Keep the originals safe.
4. For the first submission, create an [app-specific password](https://account.apple.com/) under **Sign-In and Security**. Enter it only at the secure prompt from Apple’s `notarytool`. It saves a Keychain profile named `PomemoNotch-<TeamID>`. Never put credentials in Git, shell commands or release notes.

## Test without credentials

```sh
bash tests/package.sh
bash scripts/package.command preview
```

The tests simulate Apple’s responses. Preview runs the app’s self-tests and creates a locally signed disk image under `build/preview/`. Keep this build local.

## Sign and notarize

Start from a clean checkout of the reviewed commit. Confirm the version and build number in `Info.plist`. Double-click **scripts/package.command** in Finder or run the following in Terminal.

```sh
bash scripts/package.command release
```

Enter the Team ID shown next to the correct developer. If a profile needs setup, check your network and the team before agreeing to save or replace it. Confirm the Apple submission. Allow Keychain access for code signing if macOS asks.

The script builds from the selected commit, signs the app with the hardened runtime, signs the disk image, and submits the DMG. After Apple accepts it, the script staples and validates the ticket, checks Gatekeeper, mounts the image read-only and runs the packaged app’s self-tests. Finder reveals the DMG and its SHA-256 checksum in a fresh folder under `build/release/`.

The signed DMG, commit, Team ID and submission receipt stay under the ignored `build/pending/` directory. After an interruption or a failed verification, run the exact `bash scripts/package.command resume build/pending/…` command shown in Terminal from the same commit. This reuses the original DMG and submission ID. Keep the pending folder private.

If Apple rejects a submission, inspect it privately with `xcrun notarytool log SUBMISSION_ID --keychain-profile PROFILE`. For an interrupted request, use `xcrun notarytool history --keychain-profile PROFILE` to find its ID. Fix any problem before trying again. See [Apple’s notarization guide](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow).

## Publish on GitHub

1. Test the final DMG on a second Mac if possible. Install by dragging to Applications, then check first launch, the timer, local notifications, note persistence and an upgrade. A Gatekeeper rejection blocks release.
2. [Draft a release](https://github.com/yootaki/pomemo-notch/releases/new). Set the tag to `v<version>` and target the exact commit printed by the script. Check any existing tag before using it.
3. Attach only the final `.dmg` and `.dmg.sha256` from the same release folder. Save the draft and download both attachments to a clean directory. Run `shasum -a 256 -c *.dmg.sha256` there. Check the result against the local checksum.
4. Publish the reviewed draft. Confirm the public download works from the README.

### Suggested release notes

> **macOS 14+ · Apple silicon and Intel**
> Download the DMG under Assets, drag Pomemo Notch to Applications, and open it from there. Click the timer in the menu bar to start a 25-minute session or jot down a note. The interface is in Japanese.
>
> **macOS 14以降 · Appleシリコン／Intel対応**
> Assets のDMGを開き、Pomemo Notchを「アプリケーション」にドラッグして起動します。メニューバーのタイマーをクリックすると、25分の集中タイマーと一時メモを使えます。
