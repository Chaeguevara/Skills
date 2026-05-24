---
name: macos-app-launch-diagnosis
description: macOS 앱이 "빌드는 되는데 실행 후 화면이 안 뜬다" / "프로세스는 살아있는데 보이지 않는다" / "100% CPU 만 잡힌다" 같은 모호한 증상을 체계적으로 진단하는 명령어 모음. 트리거 — 사용자가 "앱이 안 뜬다" / "구동 안 됨" / "메모리 문제인 것 같다" 같이 증상이 분명하지 않을 때, macOS SwiftUI 앱 디버깅 시작 시. 핵심 도구 — `ps -p $PID -o pid,state,%cpu` (CPU 폭주 확인) + `sample $PID 2` (stack trace) + `CGWindowList` (윈도우 bounds + 위치) + `screencapture -D N` (외부 디스플레이 캡쳐).
---

# "앱이 안 뜬다" 진단 워크플로우

사용자가 "앱이 안 뜬다" 라고 하면 다음 4단계로 좁혀가기. 각 단계가 다른 가설을 검증한다.

## 1. 프로세스 살아있나? + CPU 상태

```bash
PID=$(pgrep -f "MyApp" | head -1)
ps -p $PID -o pid,state,%cpu,%mem,etime,command
```

해석:
- **PID 없음** → 앱이 실행 자체 안 됨. crash log 확인 (4번)
- **STAT = R + %CPU ~100** → 무한 루프. sample 떠보기 (2번)
- **STAT = S + %CPU ~0** → 정상 sleeping. 윈도우 위치 확인 (3번)
- **STAT = Z** → zombie. 부모 프로세스 (Xcode debugger) 확인

## 2. 무한 루프 위치 — `sample`

```bash
sample $PID 2 -mayDie | head -120
```

핵심: 동일 stack 이 반복되면 그게 폭주 지점. 출력 시작 부분의 `Call graph:` 섹션에서 가장 깊은 leaf 가 hot spot.

예시 — `MenuBarExtraController.updateButton` 무한 호출:
```
1476 Thread_XXXXX   DispatchQueue_1: com.apple.main-thread
 + 1476 ...
 +   1476 Update.dispatchActions
 +     1476 MenuBarExtraHost.requestUpdate
 +       1476 MenuBarExtraController.updateButton    ← hot spot
```

→ `[[swiftui-menubarextra-no-timelineview]]` 패턴 의심.

## 3. 윈도우 위치 확인 — `CGWindowList` + screencapture

윈도우는 만들어졌는지, 만들어졌으면 어디에 있는지.

```bash
# 윈도우 bounds 확인 (외부 도구 없이 swift one-liner)
cat > /tmp/probe_windows.swift << 'SW'
import CoreGraphics
import Foundation
let infos = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as! [[String: Any]]
for w in infos where (w["kCGWindowOwnerName"] as? String ?? "").contains("MyApp") {
    let title = w["kCGWindowName"] as? String ?? ""
    let bounds = w["kCGWindowBounds"] ?? [:]
    print("title='\(title)' bounds=\(bounds)")
}
SW
swift /tmp/probe_windows.swift
```

해석:
- **결과 없음** → 윈도우 자체가 만들어지지 않음. `[[swiftui-window-vs-windowgroup-menubarextra]]` 의심
- **bounds (0, 0, 0, 0)** → 0×0 윈도우. `[[swiftui-window-defaultsize]]` 또는 layout 무한 루프 의심 — 2번으로 돌아가기
- **bounds X 좌표 음수 큰 값** (예: -1410) → 외부 모니터에 위치. `[[swiftui-window-offscreen-restore-fix]]`
- **bounds 정상** → 메인 디스플레이에 있는데 가려졌거나 minimize. dock / 다른 앱 확인

## 4. 외부 디스플레이 확인

```bash
# 현재 연결된 화면 목록
swift -e '
import AppKit
for s in NSScreen.screens { print("frame=\(s.frame) visibleFrame=\(s.visibleFrame)") }
print("main=\(NSScreen.main?.frame ?? .zero)")
'

# 디스플레이 N 만 캡쳐 (1 = primary, 2 = secondary)
screencapture -x -D 2 -t png /tmp/display2.png
```

→ 캡쳐된 이미지 확인. 외부 디스플레이에 앱이 떠 있으면 사용자가 거기 안 보고 있었던 것.

## 5. Crash log 확인

```bash
# Sandbox 안의 crash report
ls -la ~/Library/Containers/<bundleId>/Data/Library/Application\ Support/CrashReporter/

# 시스템 전역
ls -lt ~/Library/Logs/DiagnosticReports/ | grep -i "myapp" | head -5
```

`.ips` 파일은 JSON-like format. `Exception Type`, `Exception Code`, `Termination Reason` 확인.

## 6. State restoration / 저장된 윈도우 frame 확인

```bash
# Sandboxed app
defaults read ~/Library/Containers/<bundleId>/Data/Library/Preferences/<bundleId>.plist | grep -i frame

# Non-sandboxed
defaults read <bundleId> | grep -i frame
```

`NSWindow Frame <sceneId>` 키의 값 형식:
```
"originX originY width height screenOriginX screenOriginY screenWidth screenHeight"
```

마지막 4개가 saved-state 당시 화면 크기. 현재 화면과 다르면 restoration 이슈.

## 7. 디버그 빌드 launch + console log 추적

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project MyApp.xcodeproj -scheme MyApp -configuration Debug \
  -destination 'platform=macOS,arch=arm64' CODE_SIGNING_ALLOWED=NO build

# 빌드된 앱 launch (-n 으로 새 인스턴스)
APP=~/Library/Developer/Xcode/DerivedData/MyApp-*/Build/Products/Debug/MyApp.app
open -n "$APP"
sleep 3
# console log
/usr/bin/log show --predicate 'process == "MyApp"' --last 1m
```

## 회피해야 할 잘못된 진단

- ❌ 사용자가 "메모리 문제" 라고 하면 무조건 메모리 누수만 봄 — 대부분 layout 무한 루프 / state restoration / 외부 모니터 같은 다른 원인
- ❌ Xcode 만 열어서 cmd+R — 빌드 산출물의 binary 를 `open` 으로 직접 띄우는 게 더 격리된 진단 환경
- ❌ AppleScript `tell application "X" to ...` 로 윈도우 정보 가져오려 함 — Accessibility 권한 prompt 가 뜨고 자동화 환경에서 행
- ❌ `pkill` 만 하고 새로 띄우기 — `pkill -9 -f "MyApp"` 으로 강제 종료 후 `sleep 1` 필수 (sandboxed 앱은 종료에 시간 걸림)

## 관련 skill

- `[[swiftui-menubarextra-no-timelineview]]` — 100% CPU + 0×0 윈도우 케이스
- `[[swiftui-window-vs-windowgroup-menubarextra]]` — 윈도우 자체 미출현 케이스
- `[[swiftui-window-offscreen-restore-fix]]` — 외부 모니터 case
- `[[swiftui-window-defaultsize]]` — 0×0 만 (CPU 정상) 케이스
- `[[xcodebuild-developer-dir-override]]` — CommandLineTools-only 환경에서 xcodebuild 돌리기
