---
name: xcodebuild-developer-dir-override
description: macOS 에서 `xcode-select` 가 CommandLineTools 로 설정돼 있을 때 `xcodebuild` 가 "tool 'xcodebuild' requires Xcode" 에러를 낸다. `sudo xcode-select -s` 로 글로벌 변경하지 말고 `DEVELOPER_DIR` 환경변수로 명령 단위 우회. 트리거 — `xcodebuild` 실행 시 "xcode-select: error: tool 'xcodebuild' requires Xcode" 에러, CI/스크립트에서 Xcode 와 CommandLineTools 둘 다 설치된 macOS 에서 빌드 시도, sudo 권한 없이 Xcode 빌드 필요할 때, 다른 사용자의 xcode-select 설정 건드리기 싫을 때. 한 줄 fix — `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild ...` (sudo 안 필요, 글로벌 영향 없음, 그 명령에만 적용).
---

# `xcode-select` 글로벌 설정 안 건드리고 Xcode 쓰기

## 증상

```bash
$ xcodebuild -project MyApp.xcodeproj -scheme MyApp build
xcode-select: error: tool 'xcodebuild' requires Xcode, but active developer
              directory '/Library/Developer/CommandLineTools' is a command
              line tools instance
```

`xcode-select -p` 로 확인하면:
```bash
$ xcode-select -p
/Library/Developer/CommandLineTools
```

CommandLineTools (xcrun, swift, swiftc 만 있음) 가 activate 상태고 `xcodebuild` 는 full Xcode 가 필요한 상태.

## 흔한 (그러나 잘못된) fix

```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

- sudo 권한 필요
- 글로벌 시스템 설정 변경 — 다른 도구가 CommandLineTools 를 가정하는 경우 깨질 수 있음
- CI / 자동화에선 idempotent 하지도 않음

## 올바른 fix — `DEVELOPER_DIR` 환경변수

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project MyApp.xcodeproj \
  -scheme MyApp \
  -configuration Debug \
  -destination 'platform=macOS,arch=arm64' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

- sudo 안 필요
- 그 한 번의 명령에만 적용 — 글로벌 영향 0
- `xcode-select -p` 결과 변경 안 됨
- CI 에서 그대로 쓸 수 있음

## 스크립트화

```bash
#!/usr/bin/env bash
set -euo pipefail

# Auto-detect Xcode location
XCODE_DEVELOPER_DIR="${XCODE_DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
if [ ! -d "$XCODE_DEVELOPER_DIR" ]; then
    echo "Xcode not found at $XCODE_DEVELOPER_DIR" >&2
    exit 1
fi

DEVELOPER_DIR="$XCODE_DEVELOPER_DIR" xcodebuild "$@"
```

또는 alias / function 로:

```bash
# ~/.zshrc
xcb() {
    DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild "$@"
}

# 사용
xcb -project MyApp.xcodeproj -scheme MyApp build
```

## 다중 Xcode 버전 (e.g. Xcode 15 + Xcode 26 beta)

```bash
# 기본 Xcode
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild ...

# Beta Xcode
DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer xcodebuild ...
```

`xcversion` (rbenv 스타일) 같은 도구도 있지만 — 단순함이 최고. 환경변수가 가장 명시적.

## 같이 자주 쓰는 옵션

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project MyApp.xcodeproj \
  -scheme MyApp \
  -configuration Debug \
  -destination 'platform=macOS,arch=arm64' \
  CODE_SIGNING_ALLOWED=NO \                  # 서명 없이 로컬 빌드만
  build 2>&1 | tail -10                      # 마지막 10줄 (BUILD SUCCEEDED 확인)
```

iOS 시뮬레이터 generic destination:
```
-destination 'generic/platform=iOS Simulator'
```

특정 simulator:
```
-destination 'platform=iOS Simulator,name=iPhone 16,OS=18.0'
```

## 회피해야 할 잘못된 fix

- ❌ 매번 `sudo xcode-select -s ...` 호출 — sudo 필요, 글로벌 변경
- ❌ `/usr/bin/xcodebuild` 같은 직접 경로 호출 — 어차피 `xcode-select` 가 결정한 developer dir 따라감
- ❌ Xcode.app 안의 binary 직접 실행 (`/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild`) — 동작은 하지만 환경 설정 (SDK path, toolchain) 누락 가능
- ❌ 빌드 전마다 `xcode-select` 분기 스크립트 — DEVELOPER_DIR 한 줄이면 끝남

## 검증

```bash
# 현재 active toolchain 확인
xcode-select -p
# 어떤 xcodebuild 가 호출될지 확인
which xcodebuild
# DEVELOPER_DIR override 가 먹는지 확인
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -version
```
