<h1 align="center">Pomemo Notch</h1>

<p align="center"><strong>A Pomodoro timer and a scratchpad tucked into your Mac’s notch.</strong></p>

<p align="center">
  <strong>English</strong> · <a href="docs/README.ja.md">日本語</a> · <a href="docs/README.zh-CN.md">简体中文</a> · <a href="docs/README.ko.md">한국어</a> · <a href="docs/README.es.md">Español</a>
</p>

<p align="center"><img src="docs/kitty.png" width="336" alt="Pomemo Notch"></p>

**Source build** · Click the pixel cat in the Dock to open your notes and timer. In Settings, type focus and break durations (1–99 minutes each), choose the notch or menu bar, and set the theme, language (English or Japanese) and shortcut. ■ stops either session and returns to focus. Notifications show the next session’s duration.

<p align="center"><img src="docs/settings.png" width="652" alt="Pomemo Notch · Settings"></p>

### DMG · v0.3.0

<p align="center">
  <a href="https://github.com/yootaki/pomemo-notch/releases/download/v0.3.0/Pomemo-Notch-0.3.0-universal-unnotarized.dmg"><strong>↓ Download for Mac · DMG</strong></a> &nbsp;·&nbsp; <a href="https://github.com/yootaki/pomemo-notch/releases/tag/v0.3.0">v0.3.0</a><br>
  <sub>macOS 14+ &nbsp;·&nbsp; Apple silicon &amp; Intel &nbsp;·&nbsp; Not notarized by Apple</sub>
</p>

Start a **25-minute focus session**. A tiny pink face sits to the left of the notch, with the countdown on the right. When a thought interrupts you, open the panel, jot it down and press <kbd>Esc</kbd>. The timer keeps running. Start your **5-minute break** when you’re ready.

On Macs without a notch, the timer sits at the top center of the screen. The app interface is in Japanese.

<details>
<summary>View the individual screenshots</summary>

| Focus | Break |
| :---: | :---: |
| <img src="docs/panel.png" width="336" alt="Focus · 25:00"> | <img src="docs/break.png" width="336" alt="Break · 05:00"> |
| <img src="docs/timer.png" width="296" alt="Focus · 18:34"> | <img src="docs/break-timer.png" width="296" alt="Break · 03:23"> |

</details>

## Install the DMG

Open the DMG, drag **Pomemo Notch** to **Applications**, then launch it from that folder. Look for the timer in the menu bar.

> **Not notarized by Apple**<br>
> macOS may block the first launch. The app has an ad hoc signature, no Developer ID, and no Apple notarization. If you see a warning, read [Apple’s guidance](https://support.apple.com/en-us/102445) before deciding whether to open it.

<details>
<summary>Check the download</summary>

Save the [SHA-256 file](https://github.com/yootaki/pomemo-notch/releases/download/v0.3.0/Pomemo-Notch-0.3.0-universal-unnotarized.dmg.sha256) beside the DMG. In Terminal, run this command in that folder. The result should be `OK`. If it fails, discard the download.

```sh
shasum -a 256 -c Pomemo-Notch-0.3.0-universal-unnotarized.dmg.sha256
```

</details>

## Build from source

**macOS 14+** · Swift 5.9+ · Xcode or Command Line Tools. If you need the tools, run `xcode-select --install` first. There are no third-party dependencies.

```sh
git clone https://github.com/yootaki/pomemo-notch.git
cd pomemo-notch
bash build.sh
open "build/Pomemo Notch.app"
```

Choose **Match theme**, **White** or **Black** in Settings. The Dock follows your choice. New notifications attach the selected cat. macOS controls the sender icon and attachment visibility. To use the current selection as a fixed Finder icon, rebuild with the command below.

```sh
export POMEMO_ICON=current
bash build.sh
```

Look for `Pomodoro checks passed`. The script signs the app locally with an ad hoc signature. If you want to keep it, quit the app and move it from `build/` to Applications.

## Using the timer

Click the Pomemo Notch icon in the menu bar or press <kbd>⌃</kbd> + <kbd>⌥</kbd> + <kbd>⇧</kbd> + <kbd>⌘</kbd> + <kbd>P</kbd> to toggle the panel.

To change the default, click the gear in the panel and select **Panel Shortcut**. Press a key with Control, Option or Command and click **Save**. Avoid shortcuts used by macOS or other apps.

| Control | Action |
| --- | --- |
| **開始** | Start the current session. Focus and break sessions wait for you to start them. |
| **一時停止** / **再開** | Pause or resume the countdown. |
| ↺ | Reset the current session to its full duration. |
| **一時メモ** | Type a note. It saves automatically. Clear the field to erase it. |
| **Pomemo Notchを終了** | Right-click the menu bar icon and choose this item to quit. |

## Notifications and privacy

The first time you start a timer, macOS asks for notification permission. While the app is running, it sends a local alert at the end of each session or plays a system beep if alerts are unavailable. Notifications never include your note.

The app stores the note and timer in `UserDefaults` on your Mac. It makes no network requests. Your note reappears on launch, so keep passwords and API keys out of it. If a session ended while the app was closed, the next one waits for you.

<details>
<summary><strong>Development and troubleshooting</strong></summary>

[main.swift](main.swift) contains the timer, UI and self-tests. [FaceFrames.swift](FaceFrames.swift) loads the cat animation frames. The build checks the signature, timer transitions, pause and resume, state restoration, and layout with and without a notch. To rerun the tests on a built app, use the following command.

```sh
"build/Pomemo Notch.app/Contents/MacOS/PomemoNotch" --self-test
```

If a synced folder interferes with code signing, build in a temporary directory.

```sh
out="$(mktemp -d)"
BUILD_DIR="$out" bash build.sh
open "$out/Pomemo Notch.app"
```

When [reporting a bug](https://github.com/yootaki/pomemo-notch/issues), include your macOS version, whether your Mac has a notch, and steps to reproduce it. Hide private notes and notifications in screenshots.

</details>

---

[MIT License](LICENSE) · © 2026 yootaki
