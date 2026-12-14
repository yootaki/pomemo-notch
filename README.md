<h1 align="center">Pomemo Notch</h1>

<p align="center"><strong>A Pomodoro timer and a scratchpad tucked into your Mac’s notch.</strong></p>

<p align="center">
  <strong>English</strong> · <a href="docs/README.ja.md">日本語</a> · <a href="docs/README.zh-CN.md">简体中文</a> · <a href="docs/README.ko.md">한국어</a> · <a href="docs/README.es.md">Español</a>
</p>

<p align="center">
  <img src="docs/gallery.png" width="842" alt="The scratchpad and timer on the left. A pink pixel face counts down a focus session and smiles during a break on the right.">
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

## Install on macOS 14 or later

Check [Releases](https://github.com/yootaki/pomemo-notch/releases) for a **`.dmg`**. Open it, drag **Pomemo Notch** to **Applications**, then launch the app from there. One download works on Apple silicon and Intel Macs. If no DMG is listed, you can build from source below.

### Build from source

**macOS 14+** · Swift 5.9+ · Xcode or Command Line Tools. If you need the tools, run `xcode-select --install` first. There are no third-party dependencies.

```sh
git clone https://github.com/yootaki/pomemo-notch.git
cd pomemo-notch
bash build.sh
open "build/Pomemo Notch.app"
```

Look for `Pomodoro checks passed`. The script signs the app locally with an ad hoc signature. If you want to keep it, quit the app and move it from `build/` to Applications.

## Using the timer

Click the timer icon in the menu bar or press <kbd>⌃</kbd> + <kbd>⌥</kbd> + <kbd>⇧</kbd> + <kbd>⌘</kbd> + <kbd>P</kbd> to toggle the panel.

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

[main.swift](main.swift) contains the timer, UI and self-tests. [FaceFrames.swift](FaceFrames.swift) defines the two expressions. The build checks the signature, timer transitions, pause and resume, state restoration, and layout with and without a notch. To rerun the tests on a built app, use the following command.

```sh
"build/Pomemo Notch.app/Contents/MacOS/PomemoNotch" --self-test
```

For signed builds, see the [macOS distribution guide](docs/RELEASING.md).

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
