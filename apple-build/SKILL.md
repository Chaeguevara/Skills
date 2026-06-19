---
name: apple-build
description: Apple / Xcode 빌드 & 프로젝트-구성 (xcodegen Project.yml / xcodebuild / SourceKit / cross-platform 타겟) 의 다섯 가지 함정을 증상별로 진단하고 맞는 fix shard 로 라우팅한다 — Apple build & project-config pitfalls. (1) xcodegen `Project.yml` 에서 app 과 widget/extension 타겟이 소스 파일을 share 못 함 — extension 타겟 빌드에서만 "cannot find 'XYZ' in scope", `LiveActivityIntent` 가 메인 앱 싱글톤 참조 → extension 타겟 `sources:` 에 그 파일 명시 추가 → xcodegen-share-files-widget-extension. (2) 잘못된 Xcode / `DEVELOPER_DIR` — 빌드가 wrong toolchain 이나 Xcode-beta 를 씀, `xcode-select` 가 CommandLineTools 라 "tool 'xcodebuild' requires Xcode", xcodebuild 가 wrong SDK 를 고름 → `DEVELOPER_DIR=...` 명령 단위 우회 → xcodebuild-developer-dir-override. (3) SourceKit / IDE 가 "No such module 'X'" 를 보이는데 `xcodebuild` 는 SUCCEEDS — stale index false alarm 이니 `import` 를 *지우지 말 것* → sourcekit-stale-no-such-module. (4) watchOS 타겟이 큰 shared iOS view 를 컴파일하다 깨짐 — `.popover` / `.fileImporter` / segmented modifier 에러가 두더지 잡기로 끝없이 나옴 → xcodegen `excludes:` 로 watchOS 가 안 쓰는 view 원천 제외 → apple-watchos-target-exclude-shared-views. (5) SwiftUI modifier 가 한 플랫폼에서 unavailable — view 파일을 iOS+macOS+watchOS 가 공유 컴파일할 때 "X is unavailable in watchOS/macOS", `textInputAutocapitalization` no member → `#if os()` 한 줄 가드 → swiftui-cross-platform-conditional-modifiers. (6) Swift 6 strict concurrency (`SWIFT_STRICT_CONCURRENCY=complete`) 가 AppIntent `static var title` / `static var description` 등에서 "Static property is not concurrency-safe ... nonisolated global shared mutable state" → `static var` → `static let` → appintent-static-let. (7) Swift 6 strict concurrency 가 non-Sendable Apple 타입 (ActivityKit `Activity<T>`, WatchConnectivity `WCSession`, `[String Any]` payload) 을 actor boundary 너머로 보낼 때 "sending 'X' risks causing data races" → Apple 타입은 `@retroactive @unchecked Sendable`, payload 는 `Box` → sending-non-sendable. 트리거 — xcodegen, Project.yml, DEVELOPER_DIR, xcode-select, "No such module", `#if os(watchOS)`, `.fileImporter`, textInputAutocapitalization, "cannot find in scope", "requires Xcode", "is unavailable in watchOS", SWIFT_STRICT_CONCURRENCY, `@retroactive`, ActivityKit, "not concurrency-safe", "sending ... risks causing data races".
argument-hint: [symptom or Project.yml/path]
allowed-tools: Read, Glob, Grep, Bash, Edit
---

# apple-build — Apple / Xcode build & project-config pitfalls

Apple 빌드/프로젝트 구성에서 자주 터지는 다섯 가지 증상 (widget extension 의 shared-file include, `DEVELOPER_DIR` toolchain 우회, SourceKit "No such module" false alarm, watchOS 타겟의 shared-view exclude, cross-platform modifier 가드) 을 구분해 맞는 fix shard 로 라우팅한다. **toolchain / SDK 가 모호한 증상이면 추측 전에 `assets/build_doctor.sh xcode` 로 실측부터 한다.**

## Trigger

다음 중 하나라도 매치하면 적용 (EN + KO):

- xcodegen `Project.yml` 에서 app 과 widget/extension 타겟이 소스 파일을 share 못 함. extension 타겟 빌드에서만 "cannot find 'XYZ' in scope". `LiveActivityIntent` / `WidgetConfigurationIntent` 가 메인 앱의 `IntentEngineBridge.shared` 같은 싱글톤 참조. VS Code/Xcode 자동완성은 되는데 extension 빌드만 실패.
- 잘못된 Xcode / `DEVELOPER_DIR`. 빌드가 wrong toolchain 또는 Xcode-beta 를 씀. `xcode-select -p` 가 `/Library/Developer/CommandLineTools` 라 "xcode-select: error: tool 'xcodebuild' requires Xcode". xcodebuild 가 wrong SDK 를 고름. sudo 없이, 글로벌 안 건드리고 빌드해야 함.
- SourceKit / IDE 가 "No such module 'X'" 를 보이는데 `xcodebuild` 는 SUCCEEDS. `(SourceKit)` 출처의 "No such module 'WatchKit'" / "No such module 'CadenceCore'" / "No such module 'CoreNFC'". 그 `import` 가 원래 있었고 같은 파일이 직전에 빌드 통과함 — stale index false alarm. **`import` 를 지우거나 `#if canImport()` 추가하지 말 것.**
- watchOS 빌드가 큰 shared iOS/Mac view 를 컴파일하다 modifier-unavailable 에러 **cluster** 로 깨짐. 사용자가 하나 잡으면 또 다른 게 보고됨 ("popover 안 되네, 이번엔 segmented, 다음엔 fileImporter...") — 두더지 잡기. 에러 나는 view 가 watch app entry 에서 호출조차 안 됨.
- SwiftUI modifier 가 한 플랫폼에서 unavailable. `App/Shared/Views/*.swift` 공유 파일에서 "'X' is unavailable in watchOS/macOS", "no member 'textInputAutocapitalization'", `popover` / `roundedBorder` / `navigationBarTitleDisplayMode` / `keyboardShortcut(Optional)` 빌드 에러. **단발 1개** 면 인라인 `#if os()` 가드 (cluster 면 위 watchOS exclude 로).

## Diagnose first

`(2) DEVELOPER_DIR` 처럼 **toolchain / SDK 가 모호한 증상**이면 추측하지 말고 실측한다:

```bash
assets/build_doctor.sh xcode          # active toolchain + 설치된 Xcode 목록 + override 한 줄
assets/build_doctor.sh sdks           # xcodebuild -showsdks (destination/SDK 혼동)
assets/build_doctor.sh stale <scheme> # "build SUCCEEDS 면 SourceKit 'No such module' 는 stale" 규칙 + dry build
assets/swift6_doctor.sh intents <path> # intent 파일에서 `static var` metadata 패턴 grep → appintent-static-let
assets/swift6_doctor.sh sending <scheme> # build 후 "sending … risks causing data races" grep → sending-non-sendable
```

heuristic helper (best-effort) — 출력하는 것:

1. **`xcode` 서브커맨드** — `xcode-select -p`, 현재 `DEVELOPER_DIR`, 설치된 `/Applications/Xcode*.app` 목록, 그리고 override 한 줄 (`DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer xcodebuild ...`). active dir 가 CommandLineTools 면 `(3) DEVELOPER_DIR` shard.
2. **`sdks` 서브커맨드** — `xcodebuild -showsdks`. wrong SDK / destination 혼동일 때 설치된 SDK 확인.
3. **`stale <scheme>` 서브커맨드** — "`xcodebuild` 가 SUCCEEDS 면 SourceKit 'No such module' 는 stale false alarm 이니 빌드를 신뢰하라" 규칙을 echo 하고, scheme 을 주면 dry `xcodebuild build` 를 돌려 SUCCEEDED/FAILED 보고.

판정: active dir 가 CommandLineTools / wrong Xcode → developer-dir-override. xcodebuild SUCCEEDED 인데 IDE 만 빨간 줄 → sourcekit-stale-module (무시). (나머지 세 증상은 `assets` 진단 불필요 — 아래 Route 의 discriminator 로 바로 간다.)

## Route

| Symptom (discriminator) | Fix | Shard |
|---|---|---|
| xcodegen `Project.yml`: app 과 widget/extension 이 소스 파일 share. extension 빌드에서만 "cannot find 'XYZ' in scope", `LiveActivityIntent` 가 메인 앱 싱글톤 참조 | extension 타겟 `sources:` 아래 `- path: App/Shared/SharedThing.swift   # shared with widget` 추가 후 `xcodegen generate` (큰 코드면 Swift Package 추출) | `references/xcodegen-share-files.md` |
| wrong Xcode / `DEVELOPER_DIR`. "tool 'xcodebuild' requires Xcode", wrong toolchain/Xcode-beta, wrong SDK | `sudo xcode-select -s` 글로벌 변경 대신 `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild ...` 명령 단위 우회 (sudo X, 글로벌 영향 0) | `references/developer-dir-override.md` |
| SourceKit / IDE "No such module 'X'" 인데 `xcodebuild` SUCCEEDS. 출처 `(SourceKit)`, import 원래 있었음, 직전 빌드 통과 | **무시** — 빌드 결과가 source of truth. `import` 삭제/`#if canImport()` 추가 금지. 사용자엔 "SourceKit stale diagnostic, 빌드는 정상" 한 줄 | `references/sourcekit-stale-module.md` |
| watchOS 빌드가 shared iOS view 컴파일하다 modifier-unavailable **cluster** (`.popover`/`.fileImporter`/segmented) 두더지 잡기. view 가 watch entry 에서 미사용 | xcodegen `Project.yml` watchOS 타겟에 `- path: App/Shared` + `excludes: [Views/StatsView.swift, ...]` 로 안 쓰는 view 원천 제외 후 `xcodegen generate` | `references/watchos-exclude-views.md` |
| SwiftUI modifier 가 한 플랫폼 unavailable (단발). `App/Shared/Views/*.swift` 공유 파일에서 "X is unavailable in watchOS/macOS", `textInputAutocapitalization` no member | 그 한 줄만 `#if os(iOS)` / `#if !os(watchOS)` 인라인 가드. 복잡하면 `ViewModifier` 추출 | `references/cross-platform-modifiers.md` |
| Swift 6 strict concurrency: AppIntent/LiveActivityIntent/WidgetConfigurationIntent 의 `static var title/description/openAppWhenRun` 에서 "Static property is not concurrency-safe … nonisolated global shared mutable state" | `static var` → `static let` (declaration site; protocol `var` 요구사항을 `let` 으로 만족) | `references/appintent-static-let.md` |
| Swift 6 strict concurrency: "sending 'X' risks causing data races" on non-Sendable Apple 타입 (`Activity<T>` / `WCSession` / `CBPeripheral`) 또는 `[String: Any]` payload | Apple 타입 → `extension Activity: @retroactive @unchecked Sendable {}`; `Any`-payload → 호출 지점 `struct Box: @unchecked Sendable` 또는 Sendable 값 추출 | `references/sending-non-sendable.md` |

## Notes

- `watchos-exclude-views` (target-level `excludes:`) 와 `cross-platform-modifiers` (per-line `#if os()`) 는 같은 문제의 두 답: 에러가 **cluster** (2개 이상, view 가 watch 에서 기능적으로 미사용) 면 exclude, **단발 1개** 면 인라인 `#if`. 둘은 `[[references/watchos-exclude-views.md]]` ↔ `[[references/cross-platform-modifiers.md]]` 로 상호참조.
- `xcodegen-share-files` 는 widget 쪽 *include* 만 (extension 이 shared 코드를 봐야 함), `watchos-exclude-views` 는 watchOS 쪽 *exclude* (안 쓰는 view 를 빼야 함) — 같은 `Project.yml` 패턴의 반대 방향.
- `sourcekit-stale-module` 의 진짜 빌드 검증은 `developer-dir-override` 에 의존한다: CommandLineTools 만 active 면 `xcodebuild` 자체가 안 돌아 source-of-truth 를 못 얻는다 → 먼저 `references/developer-dir-override.md`.
- 5 shards: `references/xcodegen-share-files.md`, `references/developer-dir-override.md`, `references/sourcekit-stale-module.md`, `references/watchos-exclude-views.md`, `references/cross-platform-modifiers.md`. 각 shard 는 self-contained — 해당 fix 의 steps + code + failure table + notes 전체를 담는다.
