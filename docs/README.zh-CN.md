<h1 align="center">Pomemo Notch</h1>

<p align="center"><strong>藏在 Mac 刘海里的番茄钟和随手记。</strong></p>

<p align="center">
  <a href="../README.md">English</a> · <a href="README.ja.md">日本語</a> · <strong>简体中文</strong> · <a href="README.ko.md">한국어</a> · <a href="README.es.md">Español</a>
</p>

<p align="center">
  <img src="gallery.png" width="842" alt="左侧是计时器和便签，右侧是专注和休息时的刘海显示。休息时，粉色像素小脸会露出笑容。">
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

## 安装（macOS 14 及以上）

如果[发布页](https://github.com/yootaki/pomemo-notch/releases)提供 **`.dmg`** 文件，请下载并打开，将 **Pomemo Notch** 拖入**应用程序**文件夹，再从该文件夹启动。这个安装包同时支持 Apple 芯片和 Intel 芯片的 Mac。如果尚无 DMG，可以按照以下步骤从源码构建。

### 从源码构建

需要 **macOS 14 或更高版本**，以及包含 Swift 5.9 或更高版本的 Xcode 或命令行工具。如果尚未安装开发工具，请先运行 `xcode-select --install`。无需第三方依赖。

```sh
git clone https://github.com/yootaki/pomemo-notch.git
cd pomemo-notch
bash build.sh
open "build/Pomemo Notch.app"
```

看到 `Pomodoro checks passed` 即表示构建和测试成功。脚本会为应用进行本地临时签名。如果想长期使用，请先退出应用，再将它从 `build/` 移到“应用程序”文件夹。

## 使用方法

点击菜单栏的计时器图标，或按 <kbd>⌃</kbd> + <kbd>⌥</kbd> + <kbd>⇧</kbd> + <kbd>⌘</kbd> + <kbd>P</kbd> 打开或关闭面板。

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

[main.swift](../main.swift) 包含计时器、界面和自测代码，[FaceFrames.swift](../FaceFrames.swift) 定义两种表情。构建时会验证签名，并测试暂停与继续、状态恢复、时段切换，以及有无刘海时的布局。用以下命令单独运行自测。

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
