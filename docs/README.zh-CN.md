<h1 align="center">Pomemo Notch</h1>

<p align="center"><strong>藏在 Mac 刘海里的番茄钟和随手记。</strong></p>

<p align="center">
  <a href="../README.md">English</a> · <a href="README.ja.md">日本語</a> · <strong>简体中文</strong> · <a href="README.ko.md">한국어</a> · <a href="README.es.md">Español</a>
</p>

<p align="center"><img src="kitty.png" width="336" alt="Pomemo Notch"></p>

**源码构建版** · 点击程序坞中的像素猫即可打开面板。可在设置中分别输入专注和休息时长（1–99 分钟），选择刘海或菜单栏，并更改主题、语言（日语或英语）和快捷键。点击 ■ 可中止当前计时并回到专注准备状态。

<p align="center"><img src="settings.png" width="652" alt="Pomemo Notch · Settings"></p>

### DMG · v0.3.0

<p align="center">
  <a href="https://github.com/yootaki/pomemo-notch/releases/download/v0.3.0/Pomemo-Notch-0.3.0-universal-unnotarized.dmg"><strong>↓ 下载 Mac 版 · DMG</strong></a> &nbsp;·&nbsp; <a href="https://github.com/yootaki/pomemo-notch/releases/tag/v0.3.0">v0.3.0</a><br>
  <sub>macOS 14+ &nbsp;·&nbsp; Apple silicon &amp; Intel &nbsp;·&nbsp; 未经 Apple 公证</sub>
</p>

开始 **25 分钟的专注**后，刘海左边会出现一张粉色像素小脸，右边显示倒计时。突然有了灵感？打开面板记下来，再按 <kbd>Esc</kbd> 回到手头的工作，计时不会中断。准备好了，再手动开始 **5 分钟的休息**。

没有刘海的 Mac 会在屏幕顶部居中显示计时器。应用界面为日语。

<details>
<summary>查看单张截图</summary>

| 专注 | 休息 |
| :---: | :---: |
| <img src="panel.png" width="336" alt="专注 · 25:00"> | <img src="break.png" width="336" alt="休息 · 05:00"> |
| <img src="timer.png" width="296" alt="专注 · 18:34"> | <img src="break-timer.png" width="296" alt="休息 · 03:23"> |

</details>

## 从 DMG 安装

打开 DMG，将 **Pomemo Notch** 拖入“应用程序”文件夹，再从该文件夹启动。计时器会出现在菜单栏中。

> **未经 Apple 公证**<br>
> 首次打开时，macOS 可能会阻止应用运行。此版本采用临时签名，没有 Developer ID 签名，也未经过 Apple 公证。如果出现警告，请先阅读 [Apple 的说明](https://support.apple.com/zh-cn/102445)。

<details>
<summary>验证下载文件</summary>

将 [SHA-256 校验文件](https://github.com/yootaki/pomemo-notch/releases/download/v0.3.0/Pomemo-Notch-0.3.0-universal-unnotarized.dmg.sha256)与 DMG 保存在同一文件夹中，然后在该文件夹中运行以下命令。结果应为 `OK`。如果校验失败，请删除下载的文件。

```sh
shasum -a 256 -c Pomemo-Notch-0.3.0-universal-unnotarized.dmg.sha256
```

</details>

## 从源码构建

需要 **macOS 14 或更高版本**，以及包含 Swift 5.9 或更高版本的 Xcode 或命令行工具。如果尚未安装开发工具，请先运行 `xcode-select --install`。无需第三方依赖。

```sh
git clone https://github.com/yootaki/pomemo-notch.git
cd pomemo-notch
bash build.sh
open "build/Pomemo Notch.app"
```

程序坞图标可跟随主题或固定为白色、黑色。通知会附上所选的猫咪图片。发送方图标和附件是否显示由 macOS 管理。要让访达固定使用当前图标，请重新构建。

```sh
export POMEMO_ICON=current
bash build.sh
```

看到 `Pomodoro checks passed` 即表示构建和测试成功。脚本会为应用进行本地临时签名。如果想长期使用，请先退出应用，再将它从 `build/` 移到“应用程序”文件夹。

## 使用方法

点击菜单栏中的 Pomemo Notch 图标，或按 <kbd>⌃</kbd> + <kbd>⌥</kbd> + <kbd>⇧</kbd> + <kbd>⌘</kbd> + <kbd>P</kbd> 打开或关闭面板。

| 日文界面 | 操作 |
| --- | --- |
| **開始** | 开始当前时段。专注和休息均需手动开始。 |
| **一時停止** / **再開** | 暂停或继续倒计时。 |
| ↺ | 将当前时段重置为初始时长。 |
| **一時メモ** | 输入内容后自动保存。清空输入框即可删除。 |
| **Pomemo Notchを終了** | 右键点击菜单栏图标，选择此项退出应用。 |

## 通知与隐私

首次开始计时时，macOS 会请求通知权限。应用运行期间，每个时段结束时都会发出本地通知。如果无法通知，系统会播放提示音。通知中不会显示便签内容。

计时状态和便签保存在 Mac 本机的 `UserDefaults` 中，应用不会向外发送数据。重新打开应用时会显示上一次的便签，请勿在此保存密码或 API 密钥。如果当前时段在应用关闭期间结束，下次打开时会等待你手动开始下一时段。

<details>
<summary><strong>开发、测试与故障排查</strong></summary>

[main.swift](../main.swift) 包含计时器、界面和自测代码，[FaceFrames.swift](../FaceFrames.swift) 加载猫咪动画和图标。构建时会验证签名，并测试暂停与继续、状态恢复、时段切换，以及有无刘海时的布局。用以下命令单独运行自测。

```sh
"build/Pomemo Notch.app/Contents/MacOS/PomemoNotch" --self-test
```

如果同步文件夹导致签名失败，可以将输出目录改为临时文件夹。

```sh
out="$(mktemp -d)"
BUILD_DIR="$out" bash build.sh
open "$out/Pomemo Notch.app"
```

[反馈问题](https://github.com/yootaki/pomemo-notch/issues)时，请提供 macOS 版本、屏幕是否有刘海以及复现步骤。分享截图前，请遮住便签和通知中的个人信息。

</details>

---

[MIT 许可证](../LICENSE) · © 2026 yootaki
