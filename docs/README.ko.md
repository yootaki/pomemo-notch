<h1 align="center">Pomemo Notch</h1>

<p align="center"><strong>Mac 노치에 쏙 들어가는 뽀모도로 타이머와 메모장.</strong></p>

<p align="center">
  <a href="../README.md">English</a> · <a href="README.ja.md">日本語</a> · <a href="README.zh-CN.md">简体中文</a> · <strong>한국어</strong> · <a href="README.es.md">Español</a>
</p>

<p align="center"><img src="kitty.png" width="336" alt="Pomemo Notch"></p>

**소스 빌드** · Dock의 고양이를 클릭하면 패널이 열립니다. 설정에서 집중과 휴식 시간을 각각 1~99분으로 입력하고 표시 위치(노치 또는 메뉴 막대), 테마, 언어(일본어 또는 영어), 단축키를 바꿀 수 있습니다. ■를 누르면 현재 세션을 중단하고 집중 시작 전으로 돌아갑니다.

<p align="center"><img src="settings.png" width="652" alt="Pomemo Notch · Settings"></p>

### DMG · v0.3.0

<p align="center">
  <a href="https://github.com/yootaki/pomemo-notch/releases/download/v0.3.0/Pomemo-Notch-0.3.0-universal-unnotarized.dmg"><strong>↓ Mac용 다운로드 · DMG</strong></a> &nbsp;·&nbsp; <a href="https://github.com/yootaki/pomemo-notch/releases/tag/v0.3.0">v0.3.0</a><br>
  <sub>macOS 14+ &nbsp;·&nbsp; Apple silicon &amp; Intel &nbsp;·&nbsp; Apple 공증 미완료</sub>
</p>

**25분 집중**을 시작하면 노치 왼쪽에 분홍색 픽셀 얼굴이, 오른쪽에 남은 시간이 나타납니다. 문득 떠오른 생각은 패널을 열어 적고 <kbd>Esc</kbd>를 눌러 작업으로 돌아가세요. 타이머는 계속 돌아갑니다. 준비되면 **5분 휴식**을 시작하세요.

노치가 없는 Mac에서는 화면 상단 중앙에 타이머가 표시됩니다. 앱 화면은 일본어로 제공됩니다.

<details>
<summary>스크린샷을 한 장씩 보기</summary>

| 집중 | 휴식 |
| :---: | :---: |
| <img src="panel.png" width="336" alt="집중 · 25:00"> | <img src="break.png" width="336" alt="휴식 · 05:00"> |
| <img src="timer.png" width="296" alt="집중 · 18:34"> | <img src="break-timer.png" width="296" alt="휴식 · 03:23"> |

</details>

## DMG로 설치하기

DMG를 열어 **Pomemo Notch**를 **응용 프로그램** 폴더로 드래그한 뒤 그 폴더에서 실행하세요. 메뉴 막대에 타이머가 표시됩니다.

> **Apple 공증 미완료**<br>
> 처음 실행할 때 macOS가 앱을 차단할 수 있습니다. 이 버전은 임시 서명만 적용했으며 Developer ID 서명과 Apple 공증을 받지 않았습니다. 경고가 표시되면 [Apple 안내](https://support.apple.com/ko-kr/102445)를 먼저 확인하세요.

<details>
<summary>다운로드한 파일 확인하기</summary>

[SHA-256 파일](https://github.com/yootaki/pomemo-notch/releases/download/v0.3.0/Pomemo-Notch-0.3.0-universal-unnotarized.dmg.sha256)을 DMG와 같은 폴더에 저장한 뒤 해당 폴더에서 아래 명령을 실행하세요. `OK`가 표시되면 두 값이 일치합니다. 검증에 실패하면 다운로드한 파일을 삭제하세요.

```sh
shasum -a 256 -c Pomemo-Notch-0.3.0-universal-unnotarized.dmg.sha256
```

</details>

## 소스에서 빌드하기

**macOS 14 이상**과 Swift 5.9 이상이 포함된 Xcode 또는 Command Line Tools가 필요합니다. 개발 도구가 없다면 먼저 `xcode-select --install`을 실행하세요. 외부 패키지는 필요하지 않습니다.

```sh
git clone https://github.com/yootaki/pomemo-notch.git
cd pomemo-notch
bash build.sh
open "build/Pomemo Notch.app"
```

Dock 아이콘은 테마 연동, 흰색, 검은색 중에서 선택하세요. 알림에는 선택한 고양이가 첨부됩니다. 발신자 아이콘과 첨부 이미지 표시 여부는 macOS에서 관리합니다. 현재 아이콘을 Finder에 고정하려면 다시 빌드하세요.

```sh
export POMEMO_ICON=current
bash build.sh
```

`Pomodoro checks passed`가 나오면 빌드와 테스트가 끝난 것입니다. 스크립트는 이 Mac에서 실행할 수 있도록 앱에 애드혹 서명을 합니다. 계속 사용하려면 앱을 종료한 뒤 `build/`에서 응용 프로그램 폴더로 옮기세요.

## 사용 방법

메뉴 막대의 Pomemo Notch 아이콘을 클릭하거나 <kbd>⌃</kbd> + <kbd>⌥</kbd> + <kbd>⇧</kbd> + <kbd>⌘</kbd> + <kbd>P</kbd> 키를 눌러 패널을 열고 닫을 수 있습니다.

| 화면 표시 | 기능 |
| --- | --- |
| **開始** | 현재 구간을 시작합니다. 집중과 휴식은 각각 직접 시작합니다. |
| **一時停止** / **再開** | 타이머를 일시 정지하거나 다시 시작합니다. |
| ↺ | 현재 구간의 시간을 초기화합니다. |
| **一時メモ** | 입력하면 자동으로 저장됩니다. 지우려면 입력란을 비우세요. |
| **Pomemo Notchを終了** | 메뉴 막대 아이콘을 오른쪽 클릭한 뒤 이 항목을 선택하면 앱이 종료됩니다. |

## 알림 및 개인정보

타이머를 처음 시작할 때 macOS에서 알림 권한을 요청합니다. 앱이 실행 중이면 구간이 끝날 때 로컬 알림을 보내며 알림을 사용할 수 없으면 시스템 소리가 납니다. 알림에 메모 내용은 표시되지 않습니다.

메모와 타이머 상태는 Mac의 `UserDefaults`에 저장되며 앱은 외부로 데이터를 전송하지 않습니다. 다음 실행 시 메모가 다시 보이므로 비밀번호나 API 키를 적어 두지 마세요. 앱을 종료한 동안 시간이 다 지나면 다음 구간을 시작할 때까지 기다립니다.

<details>
<summary><strong>개발, 테스트 및 문제 해결</strong></summary>

[main.swift](../main.swift)에는 타이머, 화면과 자체 테스트가, [FaceFrames.swift](../FaceFrames.swift)에는 고양이 애니메이션과 아이콘 코드가 있습니다. 빌드할 때 서명을 검증하고 일시 정지와 재개, 상태 복원, 집중과 휴식 전환, 노치 유무에 따른 배치를 테스트합니다. 아래 명령으로 테스트만 다시 실행할 수 있습니다.

```sh
"build/Pomemo Notch.app/Contents/MacOS/PomemoNotch" --self-test
```

동기화 폴더에서 서명 오류가 나면 임시 폴더를 출력 경로로 지정하세요.

```sh
out="$(mktemp -d)"
BUILD_DIR="$out" bash build.sh
open "$out/Pomemo Notch.app"
```

[문제를 신고](https://github.com/yootaki/pomemo-notch/issues)할 때는 macOS 버전, 노치 유무와 재현 방법을 알려 주세요. 스크린샷의 메모와 알림에서 개인정보를 가려 주세요.

</details>

---

[MIT 라이선스](../LICENSE) · © 2026 yootaki
