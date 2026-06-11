---
name: swiftui-text-timerinterval-pitfalls
description: SwiftUI `Text(timerInterval:pauseTime:countsDown:showsHours:)` 의 두 가지 함정 — (1) count-up 모드 (`countsDown: false`) 시 `ClosedRange<Date>` finite upper bound 필요 (`.distantFuture` 위험), (2) ClosedRange 를 multi-line 으로 쓰면 Swift parser 가 첫 줄을 expression 종료로 잡고 `...` 를 PartialRangeThrough 단항 연산자로 재해석해서 "Missing argument label 'pauseTime:'" / "Cannot convert Date to ClosedRange<Date>" / "PartialRangeThrough<Date> to Date" 캐스케이드 에러 발생. 트리거 — Live Activity / Widget / 일반 SwiftUI 에서 count-up 타이머 만들 때, `Text(timerInterval: startedAt...end)` 호출에서 위 에러 cluster 가 뜰 때, 또는 `Text(timerInterval: a \n ... \n b, countsDown: false)` 같이 줄바꿈 친 range 가 보일 때. 한 줄 fix — 헬퍼 함수로 range 추출 (`static func elapsedRange(from: Date) -> ClosedRange<Date>`) + 24h 같은 finite upper bound + 한 줄 호출.
---

# `Text(timerInterval:countsDown:)` — count-up + multi-line range 함정

## Trigger

- 같은 파일에서 갑자기 13개 에러가 한꺼번에 뜨고, 그 중에 아래 메시지가 있을 때:
  ```
  ✘ Missing argument label 'pauseTime:' in call
  ✘ Cannot convert value of type 'Date' to expected argument type 'ClosedRange<Date>'
  ✘ Expected ',' separator
  ✘ Cannot convert value of type 'PartialRangeThrough<Date>' to expected argument type 'Date'
  ✘ Generic parameter 'Expanded' could not be inferred  (downstream DynamicIsland builder 실패)
  ```
- Live Activity / Widget / 일반 SwiftUI 에서 count-up 타이머 (`countsDown: false`) 를 만들 때
- `Text(timerInterval: a \n ... \n b, countsDown: false)` 같이 줄바꿈 친 range 가 코드에 보일 때
- `Text(timerInterval: startedAt...Date.distantFuture, ...)` 패턴이 보일 때

## Steps

1. 호출지점 전부 찾기:
   ```bash
   grep -rn "Text(timerInterval:" .
   ```
2. 각 호출에서 range 가 multi-line 인지 확인. multi-line 이면 빌드가 깨진다:
   ```swift
   // 빌드 깨짐 — 13개 cascade 에러
   Text(timerInterval: state.startedAt
           ...state.startedAt.addingTimeInterval(86400),
        countsDown: false)
   ```
   한 줄로 합친다:
   ```swift
   Text(timerInterval: state.startedAt...state.startedAt.addingTimeInterval(86400),
        countsDown: false)
   ```
   한 줄에 못 넣는 경우엔 parens 로 expression 강제:
   ```swift
   Text(timerInterval: (state.startedAt
           ...state.startedAt.addingTimeInterval(86400)),
        countsDown: false)
   ```
3. count-up (`countsDown: false`) 인데 upper bound 가 `Date.distantFuture` 면 24h finite bound 로 교체:
   ```swift
   // 잘못된 패턴: distantFuture 는 overflow 위험
   Text(timerInterval: startedAt...Date.distantFuture, countsDown: false)

   // 옳은 패턴: 24h finite upper bound (display 에서 무시되지만 ClosedRange 가 finite 요구)
   Text(timerInterval: startedAt...startedAt.addingTimeInterval(86400), countsDown: false)
   ```
4. 호출지점이 2개 이상이면 헬퍼 함수로 range 추출:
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
5. 빌드 재실행.

## Expected result

- 빌드 성공 — "Missing argument label 'pauseTime:'" 포함 13개 cascade 에러 전부 소멸.
- Widget / Live Activity 에서 타이머가 reload 없이 자동 ticking 하며 lower bound 부터 경과 시간 표시.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| `Missing argument label 'pauseTime:' in call` | multi-line range — 줄바꿈 뒤 `...x` 가 `PartialRangeThrough` 단항 연산자로 재해석돼 두 번째 위치 인자 (`pauseTime:` 라벨 자리) 에 들어감 | range 한 줄로 합치기 / parens / 헬퍼 추출 (Steps 2, 4) |
| `Cannot convert value of type 'Date' to expected argument type 'ClosedRange<Date>'` | 첫 줄의 `state.startedAt` 만 `timerInterval:` 값으로 잡힘 | 동일 |
| `Cannot convert value of type 'PartialRangeThrough<Date>' to expected argument type 'Date'` | 위와 동일한 parser 재해석 | 동일 |
| `Generic parameter 'Expanded' could not be inferred` | `dynamicIsland { }` 의 DynamicIsland builder 가 return type 추론 실패 — 위 에러의 downstream cascade | root 인 range 만 고치면 같이 사라짐 |
| count-up 타이머 weird behavior | `.distantFuture` upper bound — Apple framework 내부 render-budget 계산에서 weird behavior 보고 다수 | `addingTimeInterval(86400)` — 24h 면 충분 + 안전 (Steps 3) |

## Don't

- `.distantFuture` 를 upper bound 로 쓰지 않는다 (overflow 위험).
- cascade 에러를 하나씩 따라가며 DynamicIsland / `pauseTime:` 쪽 코드를 고치지 않는다 — root 는 multi-line range 하나다.
- ClosedRange 를 가독성 명목으로 parens 없이 줄바꿈하지 않는다.

## Notes

- `Text(timerInterval:pauseTime:countsDown:showsHours:)` 는 widget extension 안에서 reload 없이 *자동 ticking* 하는 유일한 텍스트 위젯. `countsDown: false` 면 lower bound 부터 경과 시간 표시.
- Parser 가 깨지는 정확한 순서:
  1. `state.startedAt` 을 첫 번째 위치 인자 (`timerInterval:`) 의 값으로 잡고
  2. **줄바꿈 = statement 종료** 로 해석
  3. 다음 줄의 `...state.startedAt.addingTimeInterval(...)` 를 **`PartialRangeThrough` 단항 연산자** 로 재해석
  4. 그래서 `Text` 의 두 번째 위치 인자 (`pauseTime:` 라벨이 와야 함) 로 `PartialRangeThrough<Date>` 가 들어가서 라벨/타입 모두 mismatch
  5. `dynamicIsland { }` 의 DynamicIsland builder 가 return type 추론에 실패해서 cascade 에러
- 관련: `live-activity-update-budget-debounce` — Live Activity 안 self-ticking 위젯 활용. `swiftui-form-binding-closure-typecheck-timeout` — 비슷한 cascade 에러 패턴 (closure-Binding).
