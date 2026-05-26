---
name: swiftui-text-timerinterval-pitfalls
description: SwiftUI `Text(timerInterval:pauseTime:countsDown:showsHours:)` 의 두 가지 함정 — (1) count-up 모드 (`countsDown: false`) 시 `ClosedRange<Date>` finite upper bound 필요 (`.distantFuture` 위험), (2) ClosedRange 를 multi-line 으로 쓰면 Swift parser 가 첫 줄을 expression 종료로 잡고 `...` 를 PartialRangeThrough 단항 연산자로 재해석해서 "Missing argument label 'pauseTime:'" / "Cannot convert Date to ClosedRange<Date>" / "PartialRangeThrough<Date> to Date" 캐스케이드 에러 발생. 트리거 — Live Activity / Widget / 일반 SwiftUI 에서 count-up 타이머 만들 때, `Text(timerInterval: startedAt...end)` 호출에서 위 에러 cluster 가 뜰 때, 또는 `Text(timerInterval: a \n ... \n b, countsDown: false)` 같이 줄바꿈 친 range 가 보일 때. 한 줄 fix — 헬퍼 함수로 range 추출 (`static func elapsedRange(from: Date) -> ClosedRange<Date>`) + 24h 같은 finite upper bound + 한 줄 호출.
---

# `Text(timerInterval:countsDown:)` — count-up + multi-line range 함정

## 함정 1: count-up 시 finite upper bound

SwiftUI 의 `Text(timerInterval:pauseTime:countsDown:showsHours:)` 는 widget extension 안에서 reload 없이 *자동 ticking* 하는 유일한 텍스트 위젯. `countsDown: false` 면 lower bound 부터 경과 시간 표시.

```swift
// 잘못된 패턴: distantFuture 는 overflow 위험
Text(timerInterval: startedAt...Date.distantFuture, countsDown: false)

// 옳은 패턴: 24h finite upper bound (display 에서 무시되지만 ClosedRange 가 finite 요구)
Text(timerInterval: startedAt...startedAt.addingTimeInterval(86400), countsDown: false)
```

`.distantFuture` 는 Apple framework 내부 render-budget 계산에서 weird behavior 보고 다수. 24h 면 충분 + 안전.

## 함정 2: multi-line ClosedRange 가 parser 를 깨뜨림

```swift
// 빌드 깨짐 — 13개 cascade 에러
Text(timerInterval: state.startedAt
        ...state.startedAt.addingTimeInterval(86400),
     countsDown: false)
```

에러 메시지:
```
✘ Missing argument label 'pauseTime:' in call
✘ Cannot convert value of type 'Date' to expected argument type 'ClosedRange<Date>'
✘ Expected ',' separator
✘ Cannot convert value of type 'PartialRangeThrough<Date>' to expected argument type 'Date'
✘ Generic parameter 'Expanded' could not be inferred  (downstream DynamicIsland builder 실패)
```

### Why

Swift parser 가:
1. `state.startedAt` 을 첫 번째 위치 인자 (`timerInterval:`) 의 값으로 잡고
2. **줄바꿈 = statement 종료** 로 해석
3. 다음 줄의 `...state.startedAt.addingTimeInterval(...)` 를 **`PartialRangeThrough` 단항 연산자** 로 재해석
4. 그래서 `Text` 의 두 번째 위치 인자 (`pauseTime:` 라벨이 와야 함) 로 `PartialRangeThrough<Date>` 가 들어가서 라벨/타입 모두 mismatch
5. `dynamicIsland { }` 의 DynamicIsland builder 가 return type 추론에 실패해서 cascade 에러

## Fix

### 한 줄로 합치기
```swift
Text(timerInterval: state.startedAt...state.startedAt.addingTimeInterval(86400),
     countsDown: false)
```

### 헬퍼 추출 (호출지점 여러 개일 때)
```swift
struct CrazyLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: CrazyActivityAttributes.self) { context in
            // 호출 1: lock screen
            Text(timerInterval: Self.elapsedRange(from: context.state.startedAt),
                 countsDown: false)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.trailing) {
                    // 호출 2: expanded island
                    Text(timerInterval: Self.elapsedRange(from: context.state.startedAt),
                         countsDown: false)
                }
            } compactTrailing: {
                // 호출 3: compact island
                Text(timerInterval: Self.elapsedRange(from: context.state.startedAt),
                     countsDown: false)
            }
        }
    }

    /// 24-hour range from start. `countsDown: false` ignores upper bound for
    /// display but needs *finite* ClosedRange<Date>. Single-expression — see
    /// multi-line parser trap above.
    static func elapsedRange(from start: Date) -> ClosedRange<Date> {
        start...(start.addingTimeInterval(60 * 60 * 24))
    }
}
```

### Parens 로 강제도 가능 (한 줄에 못 넣는 경우)
```swift
Text(timerInterval: (state.startedAt
        ...state.startedAt.addingTimeInterval(86400)),
     countsDown: false)
```

## 진단 체크리스트

같은 파일에서 갑자기 13개 에러가 한꺼번에 떴고, "Missing argument label 'pauseTime:'" 가 그 중에 있으면:
1. `Text(timerInterval:` 호출지점 찾기
2. range 가 multi-line 인지 확인
3. 한 줄로 합치거나 헬퍼 추출

## 관련

- `live-activity-update-budget-debounce` — Live Activity 안 self-ticking 위젯 활용
- `swiftui-form-binding-closure-typecheck-timeout` — 비슷한 cascade 에러 패턴 (closure-Binding)
