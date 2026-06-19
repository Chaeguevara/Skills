---
name: apple-widgets
description: Apple Widget / Live Activity (ActivityKit / WidgetKit / SwiftUI 위젯) 의 네 가지 함정을 증상별로 진단하고 맞는 fix shard 로 라우팅한다 — Apple widget & Live Activity pitfalls. (1) Live Activity 가 stale — `Activity.update(_:)` 가 조용히 drop 되거나 widget extension 가 죽음, 매 tick 마다 빠르게 변하는 값을 push 할 때 ("live activity 가 멈춘다" / "lock screen 이 stale"). ActivityKit update 는 시스템 throttle 대상 → manager 에 `lastPushAt` + ~5초 debounce + deferred catch-up Task, 또는 self-ticking SwiftUI 위젯에 표시 위임 → live-activity-debounce. (2) `Text(timerInterval:countsDown:)` self-ticking 타이머 함정 (방향 틀림 / 멈춤 / push 불필요), count-up 의 `ClosedRange<Date>` finite bound + multi-line range parser trap ("Missing argument label 'pauseTime:'") → text-timerinterval. (3) `Image(systemName:"\(n).circle.fill")` 를 n>50 으로 보간 → "No symbol named" + IconRendering / XPC console 노이즈. SF Symbols 숫자 시리즈는 0–50 만 존재 → 의미 기반 symbol 또는 ZStack(circle+Text) 합성 → sfsymbols-numeric-range. (4) widget 이 앱 대비 stale counter / value 를 보여줌 — app↔widget 데이터 bridge (App Group store + version/counter + `WidgetCenter.reloadTimelines`), `@Observable` 아닌 store mutation 을 SwiftUI / 위젯이 react 못 함 → version-counter-bridge. 트리거 — Activity.update, ActivityKit, `Text(timerInterval:`, `Image(systemName:`, `.circle.fill`, WidgetCenter, App Group, `UserDefaults(suiteName:`, "live activity 멈춘다", "lock screen stale", "No symbol named", "위젯이 앱이랑 다르다", "바로 안 갱신된다".
argument-hint: [symptom or path]
allowed-tools: Read, Glob, Grep, Bash, Edit
---

# apple-widgets — Apple Widget / Live Activity pitfalls

Apple 위젯 / Live Activity 에서 자주 터지는 네 가지 증상 (ActivityKit update budget throttle, `Text(timerInterval:)` self-ticking 타이머 함정, SF Symbols 숫자 0–50 제한, app↔widget store bridge stale) 을 구분해 맞는 fix shard 로 라우팅한다. **어느 함정인지 모호하면 추측 전에 `assets/widget_lint.sh <path>` 로 정적 스캔부터 한다.**

## Trigger

다음 중 하나라도 매치하면 적용 (EN + KO):

- Live Activity 가 stale — Lock Screen / Dynamic Island Activity 가 "최근 값" 으로 갱신 안 됨. `Activity.update(_:)` 가 조용히 drop 되거나 widget extension 가 죽음. "live activity 가 멈춘다" / "lock screen 이 stale". 시뮬레이터는 OK 인데 실기기만 stale. `os_log` 에 "Activity update rejected" / "exceeded budget". 매 0.5s ticker / SwiftUI tick / 키 입력마다 `await activity.update(...)` 패턴.
- `Text(timerInterval:countsDown:)` self-ticking 타이머 함정 — widget / Live Activity 에서 count-up 타이머가 방향이 틀리거나 멈추거나 push 없이 갱신돼야 하는데 안 됨. `Text(timerInterval: a \n ... \n b, countsDown: false)` 같은 multi-line range 에서 "Missing argument label 'pauseTime:'" / "Cannot convert Date to ClosedRange<Date>" / "PartialRangeThrough<Date> to Date" cascade 에러. `Text(timerInterval: startedAt...Date.distantFuture, ...)` 패턴.
- `Image(systemName: "\(n).circle.fill")` 식 문자열 보간으로 n>50 — console 에 "No symbol named 'X' found in system symbol set" + IconRendering framework "precondition failure: unable to load binary archive" + "Connection invalidated" 노이즈 줄줄. 회색 placeholder 네모. achievement / milestone / counter 뱃지에 숫자 symbol 쓰려는 계획.
- widget 이 앱 대비 stale counter / value 를 보여줌 — app 에서 데이터 바꿨는데 widget 이 옛 값. `@Observable` 아닌 protocol-backed store 의 mutation 을 SwiftUI / 위젯이 즉시 react 못 함. "Add tile 눌러도 바로 안 생긴다", "위젯이 앱이랑 다르다", "탭 전환해야 보인다". app↔widget 은 App Group `UserDefaults(suiteName:)` store + version/counter + `WidgetCenter.reloadTimelines` 로 bridge.

## Diagnose first

어느 함정인지 **모호하면** 추측하지 말고 정적 스캔한다. 네 패턴 (`Activity.update` debounce 누락 / `Text(timerInterval` self-tick / `Image(systemName:` 숫자 보간 / App-Group store bridge 누락) 을 한 번에 grep 한다:

```bash
assets/widget_lint.sh <path-to-swift-file-or-dir>
# 예: assets/widget_lint.sh App/Shared   또는   assets/widget_lint.sh App/iOSWidget/LiveActivity.swift
```

heuristic linter (false positive OK — best-effort) — 출력하는 것:

1. **`Activity.update(`** — 근처에 `lastPushAt` / debounce 없으면 budget throttle 위험 flag → live-activity-debounce.
2. **`Text(timerInterval`** — self-ticking 위젯이니 `countsDown:` 방향 확인하라고 note → text-timerinterval.
3. **`Image(systemName:` 문자열 보간 + `.circle.fill` / 50 초과 숫자** — SF Symbols 0–50 range 위험 flag (heuristic) → sfsymbols-numeric-range.
4. **`Activity.update` / `reloadTimelines` / `WidgetCenter`** 가 보이는데 근처에 App Group `UserDefaults(suiteName:` 없음 — app↔widget store bridge 누락 note → version-counter-bridge.

판정: Route 표의 discriminator (가장 강한 신호) 로 간다. linter 는 어디를 볼지 좁히는 용도일 뿐, verdict 아님.

## Route

| Symptom (discriminator) | Fix | Shard |
|---|---|---|
| Live Activity stale — `Activity.update(_:)` drop / widget extension 죽음. 매 tick / 0.5s / 키 입력마다 push. "lock screen stale", "live activity 멈춘다", "exceeded budget" | manager 하나로 모아 `lastPushAt` + ~5초 debounce + deferred catch-up Task. 시간 표시는 self-ticking `Text(timerInterval:)` 에 위임해 push 자체를 안 함. `staleDate` 길게 | `references/live-activity-debounce.md` |
| `Text(timerInterval:countsDown:)` self-ticking 타이머 함정 — 방향 / 멈춤 / multi-line range cascade ("Missing argument label 'pauseTime:'"), count-up `.distantFuture` | range 한 줄로 합치기 / parens / 헬퍼 추출 (`static func elapsedRange(from:) -> ClosedRange<Date>`) + 24h finite upper bound + `countsDown:` 방향 확인 | `references/text-timerinterval.md` |
| `Image(systemName: "\(n).circle.fill")` n>50 — "No symbol named" + IconRendering / XPC console 노이즈, 회색 placeholder | SF Symbols 숫자 시리즈는 0–50 만 — 50 초과는 의미 기반 symbol (`trophy.fill` / `crown.fill` / `medal.fill` / `rosette` / `seal.fill`) 또는 ZStack(circle + Text) 직접 합성 | `references/sfsymbols-numeric-range.md` |
| widget 이 앱 대비 stale counter / value. `@Observable` 아닌 store mutation 후 즉시 안 보임. "바로 안 생긴다", "위젯이 앱이랑 다르다" | App Group `UserDefaults(suiteName:)` store + `@Observable` 에 `version: Int` counter + mutation wrapper (`version &+= 1`) + view body 첫 줄 `let _ = model.…Version`, widget 쪽은 `WidgetCenter.shared.reloadAllTimelines()` | `references/version-counter-bridge.md` |

## Notes

- `live-activity-debounce` 와 `text-timerinterval` 는 연쇄한다: debounce 의 핵심 회피책이 "시간 표시는 push 하지 말고 self-ticking 위젯에 위임" 인데, 그 self-ticking 위젯이 바로 `Text(timerInterval:countsDown:)` 다 — `references/text-timerinterval.md` 가 그 위젯의 올바른 사용법 (count-up + finite range) 을 담는다. Live Activity 에서 elapsed 를 push 로 안 갱신하려면 두 shard 를 같이 본다.
- `version-counter-bridge` 의 SwiftUI 쪽 fix (`@Observable` 에 version counter + body 에서 read) 와 app↔widget 쪽 fix 는 같은 메커니즘의 두 면: 같은 프로세스 안에선 version counter 가 view 를 invalidate 하고, app↔widget 처럼 *프로세스가 다르면* App Group `UserDefaults(suiteName:)` 로 값을 공유하고 `WidgetCenter.shared.reloadAllTimelines()` 로 위젯 타임라인을 강제 reload 한다 (위젯은 메모리 공유 안 됨).
- `sfsymbols-numeric-range` 는 다른 셋과 무관 — discriminator (console "No symbol named" + 숫자 보간) 로 바로 라우팅, 다른 shard 참조 불필요. Cross-project: iOS / macOS / watchOS / visionOS 모든 Apple 앱.
- 4 shards: `references/live-activity-debounce.md`, `references/text-timerinterval.md`, `references/sfsymbols-numeric-range.md`, `references/version-counter-bridge.md`. 각 shard 는 self-contained — 해당 fix 의 steps + code + failure table + notes 전체를 담는다.
