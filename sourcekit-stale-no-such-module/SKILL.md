---
name: sourcekit-stale-no-such-module
description: Claude Code / IDE diagnostic 에 "No such module 'X'" 가 떴는데 실제 `xcodebuild` 는 통과하는 경우가 흔하다. SourceKit (Apple 의 source-level 분석기) 이 multi-platform framework (WatchKit on macOS host, AppKit on iOS host) 또는 local Swift Package product (`CadenceCore`, 사용자 자작 `MyPackage`) 의 인덱스를 SDK / 빌드 시점 차이로 못 따라잡으면 *false alarm* 으로 module-missing 보고. 이거 보고 agent 가 panic 해서 `import` 들어내거나 `#if canImport()` 우회 추가하면 실제 빌드를 깸. 트리거 — Claude Code 의 `<new-diagnostics>` 에 "No such module 'WatchKit'" / "No such module 'CadenceCore'" / "No such module 'CoreNFC'" 같은 메시지가 떴는데 (1) 그 `import` 가 원래 코드에 있었음, (2) 같은 파일이 직전에 빌드 통과한 적 있음, (3) xcodebuild 가 SUCCEEDED 임. 올바른 반응 — *무시*. 실제 빌드 결과를 source of truth 로. 사용자한테 알릴 때도 "SourceKit stale diagnostic, 빌드는 정상" 한 줄 코멘트.
---

# SourceKit "No such module 'X'" — false alarm 인식

## Trigger

파일 편집한 직후 IDE / agent diagnostic 에 떠다니는 메시지:

```
TimerHomeView.swift:
  ✘ [Line 3:8] No such module 'CadenceCore' (SourceKit)
```

또는:

```
CadenceWatchApp.swift:
  ✘ [Line 2:8] No such module 'WatchKit' (SourceKit)
```

또는 (다른 흔한 패턴):

```
SomeView.swift:
  ✘ [Line 5:8] No such module 'AppKit' (SourceKit)   ← iOS 파일 인덱싱 중
  ✘ [Line 6:8] No such module 'UIKit' (SourceKit)    ← macOS 파일 인덱싱 중
```

## Steps

1. False alarm 판정 — 다음 4개가 *모두* 참인지 확인. 모두 참이면 false alarm 99% 확률:
   1. **해당 `import` 는 원래 그 파일에 있었음** — agent 가 방금 추가한 게 아님.
   2. **같은 프로젝트가 *이전* 빌드 통과** — 그 import 가 실제로 깨진 거였으면 첫 빌드부터 실패했을 것.
   3. **`xcodebuild` 가 BUILD SUCCEEDED** — agent 가 빌드 돌렸을 때 통과함.
   4. **에러 출처가 `(SourceKit)`** — 빌드 에러가 아니라 source-level 인덱서 에러.
2. 확신 없으면 xcodebuild 한 번 돌려서 확인:
   ```bash
   DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
     xcodebuild -project X.xcodeproj -scheme X-watchOS \
     -destination 'generic/platform=watchOS Simulator' \
     -configuration Debug build 2>&1 | tail -5
   ```
   BUILD SUCCEEDED 면 끝.
3. False alarm 확정이면 **무시** 하고 계속 작업 진행. 그 diagnostic 메시지는 다음 SourceKit 인덱스 재빌드 (자동) 후 사라짐.
4. 사용자한테 알릴 때는 짧게 한 줄:
   > SourceKit "No such module 'WatchKit'" 은 stale diagnostic — 실제 빌드는 정상.
5. 사용자가 IDE 에 빨간 줄 보고 "여기 import 못 한대" 라고 보고하면 이렇게 답:
   > 그건 SourceKit (인덱서) 의 stale state 입니다. 빌드 명령으로 확인해보면 통과할 거예요. `Cmd+Shift+K` (Clean Build Folder) → `Cmd+B` 또는 Xcode 재시작하면 보통 사라집니다.

## Expected result

- Step 2 의 xcodebuild 출력 마지막에 `** BUILD SUCCEEDED **`.
- import / Project.yml / Package.swift 무변경 상태로 작업 계속.

## Failure table

다음은 false alarm 아니라 *진짜* 에러 — 이 경우는 진짜 fix 필요:

| Symptom | Cause | Fix |
|---|---|---|
| 에러 출처가 `(swiftc)` 또는 `(Compile)` | SourceKit 가 아니라 컴파일러 자체 에러 | 진짜 빌드 에러로 처리 |
| `xcodebuild` 가 `** BUILD FAILED **` 출력 | 실제 모듈 문제 | 진짜 빌드 에러로 처리 |
| 에러가 *agent 가 방금 추가한 import* 에 대해서 | 진짜로 없는 모듈을 추가했을 가능성 | import 재검토 |
| 같은 에러가 *모든 빌드에서 계속* 재현됨 | 실제 dependency / 타겟 설정 문제 | 진짜 fix 필요 |

## Don't

```swift
// ❌ import 들어내기
// import WatchKit   // SourceKit 가 못 찾는다고 함

// ❌ 다른 모듈로 우회
#if canImport(WatchKit)
import WatchKit
#endif

// ❌ Project.yml 수정 또는 Package.swift dependency 재추가

// ❌ 사용자한테 "WatchKit 못 찾겠다는데요?" 라고 panic
```

이렇게 하면 실제 빌드 멀쩡한 걸 깨버림.

## Notes

진짜 원인 — SourceKit 가 source 분석할 때 *현재 활성 SDK + target triple* 기준으로 import 해결을 시도. 멀티 플랫폼 / 패키지 환경에서 이게 자주 실패:

- **케이스 1: Platform-specific framework**
  ```swift
  // CadenceWatchApp.swift
  import SwiftUI
  import WatchKit          // ← watchOS-only framework
  import CadenceCore
  ```
  SourceKit 가 macOS host 에서 인덱싱할 때 default SDK 는 MacOSX.sdk → WatchKit framework 없음 → "No such module 'WatchKit'". 실제 xcodebuild 는 `-target arm64-apple-watchos10.0-simulator` 로 watchOS SDK 사용 → WatchKit 정상 발견. 같은 패턴: `import AppKit` (macOS-only), `import UIKit` (iOS/macCatalyst), `import CoreNFC` (iOS-only), `import ActivityKit` (iOS 16+).
- **케이스 2: Local Swift Package product** — `import CadenceCore` (Packages/CadenceCore 의 product) 를 SourceKit 가 모듈 인덱스 빌드 전 또는 cache invalidation 후 일시적으로 못 찾을 수 있음. 빌드 시스템 (xcodebuild) 은 Package.swift 의 dependency graph 보고 정확히 컴파일.
- **케이스 3: 다른 modifier 의 도미노** — `[[swiftui-form-binding-closure-typecheck-timeout]]` 같은 경우. SourceKit 의 type-checker 가 timeout 되면 그 파일의 *모든 import* 가 갑자기 "Cannot find type 'X'" / "No such module" 으로 줄줄이 뜸. 이때도 실제 컴파일은 통과.

비슷한 stale diagnostic 가족 — 같은 부류로 의심해야 할 SourceKit-출처 false alarm. 이 가족 전부 *xcodebuild 결과* 가 source of truth, SourceKit diagnostic 만으론 판단 X:

- "Cannot find type 'X'" — 직전에 그 type 정의 파일을 다른 곳에서 편집한 직후 자주.
- "Cannot find 'foo' in scope" — 같은 원인.
- "Initializer 'init' is unavailable" — multi-platform type 의 platform 분기를 헷갈렸을 때.
- "Use of unresolved identifier" — SourceKit cache 가 비어 있을 때.

관련 스킬:

- `[[swiftui-form-binding-closure-typecheck-timeout]]` — SourceKit 가 *type-checker timeout* 으로 같은 파일의 import 들을 줄줄이 못 찾겠다고 거짓말하는 더 specific 한 케이스.
- `[[xcodebuild-developer-dir-override]]` — agent 가 `xcodebuild` 돌리려면 Xcode 가 active 여야 함. CommandLineTools 만 active 면 build 자체 안 됨.
