---
name: sfsymbols-numeric-circle-range-50
description: SF Symbols 의 숫자 시리즈 (`N.circle.fill`, `N.circle`, `N.square.fill`, `N.square` 등) 는 N=0~50 까지만 존재. `100.circle.fill`, `51.square.fill` 같은 건 없어서 placeholder 로 fallback 되면서 console 에 "No symbol named 'X' found in system symbol set" + IconRendering framework 의 "precondition failure: unable to load binary archive for shader library" + "Connection invalidated" 노이즈 줄줄. 트리거 — achievement / milestone / counter UI 만들 때 `Image(systemName: "\(count).circle.fill")` 식으로 문자열 보간, 위 console 메시지 봤을 때, "100개 달성!" 같은 뱃지에 숫자 symbol 쓰려고 할 때. 한 줄 fix — 50 넘는 milestone 은 의미 기반 symbol (`trophy.fill`, `crown.fill`, `medal.fill`, `rosette`, `seal.fill`) 또는 SF Symbols 의 `number` / `number.square` (추상 숫자 표현). 동적 숫자가 정말 필요하면 ZStack 으로 circle + Text 직접 합성.
---

# SF Symbols 숫자 시리즈 0~50 제한

## Trigger

console 에 아래 노이즈가 한꺼번에 줄줄:
```
No symbol named '100.circle.fill' found in system symbol set
precondition failure: unable to load binary archive for shader library:
/System/Library/PrivateFrameworks/IconRendering.framework/Resources/binary.metallib,
The file ... has an invalid format.
Unable to obtain a task name port right for pid 403: (os/kern) failure (0x5)
Unable to create bundle at URL ((null)): normalized URL null
Connection invalidated
Connection invalidated
Connection invalidated
```
앱은 안 죽지만 missing-symbol placeholder (회색 네모) 가 표시되고, IconRendering / iconservicesagent 가 망가진 metallib 로딩 시도하면서 XPC connections 줄줄이 invalidate.

기타 매치 신호:
- achievement / milestone / counter UI 에서 `Image(systemName: "\(count).circle.fill")` 식 문자열 보간 코드.
- "100개 달성!" 뱃지에 숫자 symbol 쓰려는 계획.

## Steps

1. 사실 확인 — SF Symbols 숫자 시리즈는 의도적으로 **0–50 까지만** ship.
   존재: `0.circle`~`50.circle`, `0.circle.fill`~`50.circle.fill`, `0.square` / `0.square.fill`~`50.square.fill`, 그리고 `00.circle` / `00.square` (두 자리 0 — `0` 두 개 그려진 게 아니라 단일 symbol, 다른 의미).
   존재하지 않음: `51.circle`, `100.circle.fill`, `1000.square`.
   Apple SF Symbols 앱에서 검색해도 50 까지만 나옴.
2. 코드에서 문자열 보간으로 symbol name 만드는 곳 전부 찾기 (이런 곳은 거의 다 의심):
   ```bash
   grep -rE 'systemName: "\\(' --include="*.swift" .
   grep -rE 'symbolName.*\\(' --include="*.swift" .
   ```
3. 50 초과 가능한 곳을 의미 기반 symbol 로 교체:

   | 의도 | 대체 symbol |
   |---|---|
   | "100 개 달성" 같은 milestone | `trophy.fill`, `crown.fill`, `medal.fill`, `rosette` |
   | "큰 숫자 일반" | `number`, `number.square` |
   | "특정 카운트 강조" | `seal.fill` (인장), `flag.fill`, `star.circle.fill` |
   | Streak / 연속 | `flame.fill` |

   ```swift
   // Before — 콘솔 노이즈 + 회색 placeholder
   case .firstHundred: return "100.circle.fill"

   // After — trophy 가 의미적으로도 더 맞음
   case .firstHundred: return "trophy.fill"
   ```
4. 런타임 동적 숫자가 정말 필요하면 (`Image(systemName: "\(count).circle.fill")` 류) ZStack 직접 합성으로 교체:
   ```swift
   ZStack {
       Circle()
           .fill(.tint)
           .frame(width: 32, height: 32)
       Text("\(count)")
           .font(.caption.weight(.bold).monospacedDigit())
           .foregroundStyle(.white)
   }
   ```
   SF Symbols 의 visual weight / hierarchical rendering 은 잃지만 임의의 숫자 표현 가능.

## Expected result

- console 에서 "No symbol named ..." + IconRendering precondition failure + "Connection invalidated" 노이즈 사라짐.
- 회색 placeholder 네모 대신 의도한 symbol / 합성 뱃지 표시.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| 회색 네모가 떠도 "디자인 의도" 처럼 보여서 못 알아챔 | 일부 SwiftUI preview 가 missing symbol 을 적당히 회색 박스로 fallback — 잘못된 게 명확히 안 보임 | console 노이즈로 확인 (유일한 신호) |
| macOS console 의 IconRendering 에러를 앱 버그로 추적 | `/System/Library/PrivateFrameworks/IconRendering.framework/...` 는 시스템 framework — 우리가 잘못된 symbol name 요청해서 *그 framework 가* 잘못 동작 | 직접 디버그 불가. missing symbol 만 고치면 사라짐 |
| SF Symbols app 검색 결과가 비어서 "내가 잘못 찾았나" 의심 | 50 넘는 숫자 symbol 은 진짜 없음 | "진짜 없음" 으로 판단하고 step 3/4 적용 |
| `1.clockwise` 류 clock face 가 13 이상에서 실패 | clock face 시리즈는 별개 제한 — 12까지만 | 12 초과는 다른 표현 사용 |

## Don't

- `Image(systemName: "\(count).circle.fill")` 처럼 무제한 숫자를 보간하는 코드를 그대로 두지 말 것 (count > 50 에서 터짐).
- IconRendering / metallib / XPC 에러를 보고 시스템 framework 쪽을 디버그하려 하지 말 것 — 원인은 잘못된 symbol name 하나.
- `51.circle` 등이 미래 OS 에 있을 거라 가정하지 말 것 — 0–50 제한은 의도적: "100 개 달성 뱃지" / "한 자리 사이클 카운터" / "달력 날짜 1–31" 같은 흔한 case 만 커버하고, 100+ 같이 더 큰 milestone 은 *의미* 기반 symbol 쓰라는 시그널.

## Notes

- 같은 50 제한 패밀리: `.circle`, `.circle.fill`, `.square`, `.square.fill`, `.diamond`, `.diamond.fill` (diamond 는 더 적음).
- Cross-project: iOS / macOS / watchOS / visionOS 의 모든 Apple platform 앱.
- 관련 skill: 없음 — symbol 선택은 generic 한 디자인 작업이라 다른 skill 과 직접 연결 약함.
