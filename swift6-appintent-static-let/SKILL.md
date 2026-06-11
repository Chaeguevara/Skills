---
name: swift6-appintent-static-let
description: Swift 6 strict concurrency (`SWIFT_STRICT_CONCURRENCY=complete`) 에서 `AppIntent` / `LiveActivityIntent` / `WidgetConfigurationIntent` 의 `static var title`, `static var description`, `static var openAppWhenRun`, `static var parameterSummary` 등은 컴파일 에러 — "Static property is not concurrency-safe because it is nonisolated global shared mutable state". 트리거 — Swift 6 strict concurrency 켠 프로젝트에서 AppIntent / LiveActivityIntent / WidgetIntent 작성 시, `static var title: LocalizedStringResource` 패턴 보일 때, "is not concurrency-safe because it is nonisolated global shared mutable state" 에러. 한 줄 fix — `static var` → `static let` 전체 일괄 변환.
---

# Swift 6 strict concurrency + AppIntent — `static let` 의무화

## Trigger

- 빌드 에러 (verbatim):
  ```
  Static property 'title' is not concurrency-safe because it is
  nonisolated global shared mutable state
  ```
- Swift 6 strict concurrency (`SWIFT_STRICT_CONCURRENCY=complete`) 켠 프로젝트에서 intent / shortcut 프로토콜 작성 시. 같은 패턴이 나는 프로토콜: `AppIntent`, `LiveActivityIntent`, `WidgetConfigurationIntent`, `AudioPlaybackIntent`, `ForegroundContinuableIntent`, `AppShortcutsProvider.appShortcuts` 등 거의 모든 intent / shortcut 프로토콜.
- 이 코드 패턴이 보일 때:

```swift
import AppIntents

@available(iOS 17.0, *)
struct StartCadenceIntent: AppIntent {
    static var title: LocalizedStringResource = "Start a Cadence cycle"  // ❌
    static var description = IntentDescription("Begin a 20-8-2 cycle.")   // ❌
    static var openAppWhenRun: Bool = true                                // ❌

    func perform() async throws -> some IntentResult { ... }
}
```

## Steps

1. 검출 (확인용):
   ```bash
   grep -rn "static var \(title\|description\|openAppWhenRun\|parameterSummary\|appShortcuts\):" App/ Packages/
   ```
2. 모든 hit 에서 `static var` → `static let` 변경:
   ```swift
   @available(iOS 17.0, *)
   struct StartCadenceIntent: AppIntent {
       static let title: LocalizedStringResource = "Start a Cadence cycle"   // ✅
       static let description = IntentDescription("Begin a 20-8-2 cycle.")    // ✅
       static let openAppWhenRun: Bool = true                                 // ✅

       func perform() async throws -> some IntentResult { ... }
   }
   ```
3. intent 가 많으면 sed 로 일괄 변환 (위험 — 실행 후 git 으로 차이 확인 후 커밋):
   ```bash
   find App/ Packages/ -name '*.swift' -exec sed -i '' \
     -e 's/static var title:/static let title:/g' \
     -e 's/static var description /static let description /g' \
     -e 's/static var openAppWhenRun:/static let openAppWhenRun:/g' \
     -e 's/static var parameterSummary /static let parameterSummary /g' \
     {} +
   ```
4. sed 패턴이 못 잡는 케이스를 수동 점검해서 동일 변환:
   - `static var openAppWhenRun: Bool = false` (값까지 같은 줄) → `static let openAppWhenRun: Bool = false`
   - `static var description = IntentDescription(...)` (타입 추론) → `static let description = IntentDescription(...)`
5. **iOS Widget extension** / **App Clip** / **Watch app** 의 intent 파일도 Step 1 grep 으로 재확인 — 따로 컴파일되므로 별도 fix 필요. extension 타겟도 strict concurrency 적용인지 확인.
6. 빌드 실행해서 에러 0 확인.

## Expected result

- Step 1 grep 재실행 시 hit 0.
- 빌드 통과 — "is not concurrency-safe because it is nonisolated global shared mutable state" 에러 0.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| 메인 앱 타겟은 통과하는데 extension 타겟에서 같은 에러 | Widget extension / App Clip / Watch app 의 intent 파일은 따로 컴파일됨. 실제 사례: 한 프로젝트에서 메인의 12개 intent 를 잡고도 widget extension 의 `LiveActivityIntents.swift` 4개 누락 | extension 타겟 파일에도 Step 2 적용 |
| sed 후에도 에러 남음 | `static var openAppWhenRun: Bool = false` / 타입 추론 `description` 줄은 sed 패턴 미매치 | Step 4 수동 변환 |

## Don't

- ❌ `nonisolated(unsafe) static var` — escape hatch 라 컴파일은 통과하지만 의미상 거짓말 (intent metadata 는 진짜 immutable). 정직하게 `let` 으로.
- ❌ `static let title: LocalizedStringResource { ... }` (computed) — 매 호출마다 LocalizedStringResource 새로 만들어서 caching 손해.
- ❌ Swift 6 strict concurrency 끄기 (`SWIFT_STRICT_CONCURRENCY=minimal`) — 다른 진짜 data race 도 같이 못 잡음.
- ❌ `@MainActor` 를 intent 타입에 붙이기 — intent 는 일반적으로 actor-agnostic 으로 만들어야 함 (Siri 가 어디서든 호출 가능).

## Notes

- 원인: Swift 6 strict concurrency 모드에서 `static var` (mutable) 는 nonisolated global mutable state 로 취급. 다중 스레드가 write 할 가능성이 있어 data race 위험 — 컴파일러가 거부한다.
- `AppIntent` 의 metadata 프로퍼티들은 실제론 *immutable after declaration* 인데, Apple 의 protocol 정의가 `var` 로 돼 있다. 그래서 declaration site 에서 `let` 으로 줄여주면 된다 (Swift 가 protocol 의 var 요구사항을 let 으로 만족하는 걸 허용).
- 관련 skill: `[[xcodegen-share-files-widget-extension]]` — widget extension 이 main app 의 intent / type 을 못 봐서 생기는 별개 에러.
