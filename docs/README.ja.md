<h1 align="center">Pomemo Notch</h1>

<p align="center"><strong>Macのノッチに、ポモドーロタイマーと小さなメモ帳を。</strong></p>

<p align="center">
  <a href="../README.md">English</a> · <strong>日本語</strong> · <a href="README.zh-CN.md">简体中文</a> · <a href="README.ko.md">한국어</a> · <a href="README.es.md">Español</a>
</p>

<p align="center"><img src="kitty.png" width="336" alt="Pomemo Notch"></p>

**ソースからビルドした版** · Dockのドット絵の猫をクリックすると、タイマーとメモが開きます。歯車から集中・休憩時間をそれぞれ1〜99分で入力でき、表示位置（ノッチ／メニューバー）、テーマ、言語（日本語／英語）、ショートカットも変更できます。■で集中や休憩を中止すると、集中の開始前に戻ります。通知には次の時間が表示されます。

<p align="center"><img src="settings.png" width="652" alt="Pomemo Notch · Settings"></p>

### DMG · v0.3.0

<p align="center">
  <a href="https://github.com/yootaki/pomemo-notch/releases/download/v0.3.0/Pomemo-Notch-0.3.0-universal-unnotarized.dmg"><strong>↓ Mac版をダウンロード · DMG</strong></a> &nbsp;·&nbsp; <a href="https://github.com/yootaki/pomemo-notch/releases/tag/v0.3.0">v0.3.0</a><br>
  <sub>macOS 14+ &nbsp;·&nbsp; Apple silicon &amp; Intel &nbsp;·&nbsp; Apple未公証</sub>
</p>

**25分の集中**を始めると、ノッチの左にピンクのドット顔、右に残り時間が現れます。ふと思いついたことは、パネルにメモして <kbd>Esc</kbd> で作業に戻れます。タイマーはそのまま進みます。区切りがついたら、好きなタイミングで**5分の休憩**をどうぞ。

ノッチのないMacでは、画面上部の中央に表示します。アプリの表示言語は日本語です。

<details>
<summary>スクリーンショットを個別に見る</summary>

| 集中 | 休憩 |
| :---: | :---: |
| <img src="panel.png" width="336" alt="集中 · 25:00"> | <img src="break.png" width="336" alt="休憩 · 05:00"> |
| <img src="timer.png" width="296" alt="集中 · 18:34"> | <img src="break-timer.png" width="296" alt="休憩 · 03:23"> |

</details>

## DMGからインストール

DMGを開き、**Pomemo Notch** を **Applications** にドラッグします。「アプリケーション」から起動すると、メニューバーにタイマーが表示されます。

> **Apple未公証**<br>
> 初回起動時にmacOSがアプリをブロックすることがあります。このアプリはアドホック署名で、Developer IDによる署名とAppleの公証は受けていません。警告が出たら、[Appleの案内](https://support.apple.com/ja-jp/102445)を確認してください。

<details>
<summary>ダウンロードしたファイルを確認する</summary>

[SHA-256ファイル](https://github.com/yootaki/pomemo-notch/releases/download/v0.3.0/Pomemo-Notch-0.3.0-universal-unnotarized.dmg.sha256)をDMGと同じフォルダに保存し、そのフォルダで次のコマンドを実行します。`OK` と表示されれば一致しています。一致しない場合はファイルを削除してください。

```sh
shasum -a 256 -c Pomemo-Notch-0.3.0-universal-unnotarized.dmg.sha256
```

</details>

## ソースからビルド

**macOS 14以降**、Swift 5.9以降を含むXcodeまたはCommand Line Toolsが必要です。開発ツールが入っていなければ、先に `xcode-select --install` を実行してください。外部パッケージは使いません。

```sh
git clone https://github.com/yootaki/pomemo-notch.git
cd pomemo-notch
bash build.sh
open "build/Pomemo Notch.app"
```

歯車の「Dockアイコン」で「テーマに合わせる」「白」「黒」を選べます。新しい通知には選んだ猫の画像が添付されます。通知の送信元アイコンと添付画像の表示はmacOSが管理します。Finder用のアイコンを今の設定に合わせるには、次のコマンドでビルドし直します。色はビルド時点で固定されます。

```sh
export POMEMO_ICON=current
bash build.sh
```

`Pomodoro checks passed` が表示されたらビルドとテストは完了です。手元のMacで動かすためにアドホック署名します。普段使いする場合は、アプリを終了してから `build/` にあるアプリを「アプリケーション」に移動してください。

## 使い方

メニューバーのPomemo Notchのアイコンをクリックするか、<kbd>⌃</kbd> + <kbd>⌥</kbd> + <kbd>⇧</kbd> + <kbd>⌘</kbd> + <kbd>P</kbd> でパネルを開閉できます。

初期設定を変更するには、パネル右上の歯車を押して「開閉ショートカット」を選びます。Control、Option、Command のいずれかと使いたいキーを同時に押し、「保存」を選んでください。macOSや他のアプリで使っている組み合わせは避けてください。

| 操作 | 動作 |
| --- | --- |
| **開始** | 集中または休憩を開始します。次の区間は自分で開始するまで待機します。 |
| **一時停止** / **再開** | カウントダウンを止めたり、続きから始めたりできます。 |
| ↺ | 現在の区間の残り時間を最初に戻します。 |
| **一時メモ** | 入力するたびに自動保存します。削除するときは欄を空にします。 |
| **Pomemo Notchを終了** | メニューバーのアイコンを右クリックして選びます。 |

## 通知とプライバシー

初回のタイマー開始時に、macOSが通知の許可を求めます。アプリの起動中に集中や休憩が終わると、ローカル通知でお知らせします。通知が使えない場合はシステム音が鳴ります。通知にメモの内容は含めません。

メモとタイマーの状態はMacの `UserDefaults` に保存し、外部には送信しません。メモは次回起動時にも表示されます。パスワードやAPIキーの保管には使わないでください。アプリを閉じている間に終了時刻を過ぎた場合は、次の区間の開始待ちになります。

<details>
<summary><strong>開発・テストとトラブル対処</strong></summary>

[main.swift](../main.swift) にタイマー、画面、セルフテスト、[FaceFrames.swift](../FaceFrames.swift) で猫のアニメーションを読み込みます。ビルド時に署名を検証し、一時停止と再開、状態の復元、集中と休憩の切り替え、ノッチの有無に応じた表示位置をテストします。テストだけを再実行するには、次のコマンドを使います。

```sh
"build/Pomemo Notch.app/Contents/MacOS/PomemoNotch" --self-test
```

同期フォルダで署名エラーが出る場合は、出力先を一時フォルダに変更できます。

```sh
out="$(mktemp -d)"
BUILD_DIR="$out" bash build.sh
open "$out/Pomemo Notch.app"
```

[不具合の報告](https://github.com/yootaki/pomemo-notch/issues)には、macOSのバージョン、ノッチの有無、再現手順を添えてください。画像を共有する前にメモや通知の個人情報を隠してください。

</details>

---

[MITライセンス](../LICENSE) · © 2026 yootaki
