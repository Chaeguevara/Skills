---
name: live-activity-update-budget-debounce
description: iOS Live Activity (ActivityKit) 의 `Activity.update(_:)` 는 시스템 throttling 대상 — 매 SwiftUI tick / 매 키 입력마다 호출하면 iOS 가 조용히 drop 하거나 widget extension 가 죽는다. 트리거 — Lock Screen / Dynamic Island Activity 가 자주 변하는 값(노트 / counter / progress) 을 표시하고 ContentState 를 빠르게 push 하려는 코드, "live activity 가 멈춘다" / "lock screen 이 stale" 보고, 매 0.5s ticker 안에서 `await activity.update(...)` 패턴이 보일 때. 한 줄 fix — manager 안에 `lastPushAt: Date` + ~5초 debounce, deferred Task 로 catch-up push, 그리고 widget 표시는 가능하면 `Text(timerInterval:countsDown:)` 처럼 *self-ticking* SwiftUI 위젯에 위임해서 push 자체를 안 함.
---

# Apple Live Activity update budget — debounce 패턴

## Trigger

하나라도 보이면 적용.
- Lock Screen Live Activity 가 "최근 값" 으로 갱신 안 됨.
- 시뮬레이터에선 됐는데 실기기에서 stale.
- `os_log` 에 "Activity update rejected" / "exceeded budget" 류 메시지.
- Dynamic Island 가 reload 후에야 새 값 표시.
- 한참 후에 (~수 분) 다시 살아남.
- 배터리 통계에 widget extension 가 비정상적 CPU.
- 매 0.5s ticker / SwiftUI tick / 키 입력마다 `await activity.update(...)` 패턴.

원인 (고정 사실): ActivityKit 은 `Activity<T>.update(_:)` 에 **시스템 throttle** 을 건다 (정확한 budget 은 Apple 비공개). 0.5s 마다 호출 → 1분에 120번 → iOS 가 drop 시작 → 최악엔 process kill. Push 가 throttle 되어도 위젯 내부의 *self-ticking* widget (`Text(timerInterval:)`, `ProgressView(timerInterval:)`) 은 *별도로* 자동 갱신됨 — 시간 ticking 은 무료, 사용자 입력 동기화만 budget 소비.

## Steps

1. `Activity.update` 호출 경로 전부를 manager 하나로 모으고 debounce (5초 고정):
   ```swift
   @MainActor
   final class CrazyLiveActivityManager {
       private var current: Activity<CrazyActivityAttributes>?
       private var lastPushAt: Date = .distantPast
       private static let pushDebounce: TimeInterval = 5

       // Cached fields — used by deferred push to rebuild full state.
       private var cachedNote = ""
       private var cachedLabel = ""
       // ... other cached fields

       /// Debounced. Caller can spam this safely.
       func pushNoteIfNeeded(_ note: String) {
           guard current != nil else { return }
           if note == cachedNote { return }
           cachedNote = note

           let now = Date()
           if now.timeIntervalSince(lastPushAt) < Self.pushDebounce {
               // Schedule a catch-up push for when the window opens.
               let delay = Self.pushDebounce - now.timeIntervalSince(lastPushAt)
               Task { @MainActor in
                   try? await Task.sleep(for: .seconds(delay))
                   // Re-check — note may have been overtaken by another edit,
                   // and an immediate push since then may have already covered it.
                   guard current != nil,
                         cachedNote == note ||
                         Date().timeIntervalSince(lastPushAt) >= Self.pushDebounce
                   else { return }
                   await pushNow()
               }
               return
           }
           Task { await pushNow() }
       }

       private func pushNow() async {
           guard let activity = current else { return }
           let state = CrazyActivityAttributes.ContentState(
               taskLabel: cachedLabel,
               noteSnapshot: cachedNote,
               // ...
           )
           await activity.update(ActivityContent(state: state, staleDate: …))
           lastPushAt = Date()
       }
   }
   ```
2. 시간 / elapsed 표시는 push 갱신 금지 — self-ticking 위젯에 위임:
   ```swift
   // 잘못된 패턴: 매 tick 마다 elapsed 계산해서 push
   Task {
       while running {
           try await Task.sleep(for: .seconds(1))
           await activity.update(ActivityContent(state: .init(elapsed: now.timeIntervalSince(startedAt)), …))
       }
   }

   // 옳은 패턴: startedAt 만 1회 push, widget 이 자동 ticking
   struct WidgetView: View {
       let state: ContentState
       var body: some View {
           // 위젯 프로세스 안에서 SwiftUI 가 자체 갱신. push 필요 없음.
           Text(timerInterval: state.startedAt...state.startedAt.addingTimeInterval(86400),
                countsDown: false)
       }
   }
   ```
3. `staleDate` 를 충분히 길게 (몇 시간) 설정.
4. 체크리스트:
   - [ ] `Activity.update` 호출하는 모든 경로에 debounce manager 통과?
   - [ ] 시간 / count-up 표시는 `Text(timerInterval:)` / `Text(state:)` 등 self-tick 위젯?
   - [ ] `staleDate` 충분히 길게 (몇 시간)?
   - [ ] 사용자 입력 (note / counter) 변화만 manager 로 push?

## Expected result

- 실기기 Lock Screen / Dynamic Island 가 최신 값 표시 (입력 후 최대 5초 내).
- `os_log` 에 rejected / budget 메시지 없음.
- 시간 표시는 push 없이 매초 ticking. widget extension CPU 정상.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| update 조용히 drop / stale | 고빈도 push 가 budget 초과 | step 1 |
| widget extension 죽음 / 비정상 CPU | 같은 원인, 최악엔 process kill | step 1 + 2 |
| Activity 일찍 dim | `staleDate` 너무 짧음 | step 3 |
| 마지막 입력이 영영 반영 안 됨 | catch-up 없는 단순 rate-limit | step 1 의 deferred Task 포함 |
| 시뮬레이터 OK / 실기기 stale | throttle 이 실기기에서만 체감 | 실기기 기준으로 step 1-2 |

## Don't

- 매 tick / 키 입력 / 0.5s ticker 안에서 `await activity.update(...)` 호출.
- elapsed 를 주기 push 로 갱신 — `startedAt` 1회 push 후 self-ticking.
- catch-up 없는 drop-only throttle — 마지막 입력 유실.
- 정확한 budget 숫자 가정 — Apple 비공개, ~5초 debounce 로 안전 마진.

## Notes

- Trade-off: 최대 5초 stale — lock 직후 마지막 입력이 5초간 안 보일 수 있음. 보통 OK. "정확히 0.5s 마다" UI 가 변해야 한다면 self-ticking 위젯 가능한지 먼저 확인 — 거의 항상 가능.
- 관련: `swiftui-text-timerinterval-pitfalls` — self-ticking 위젯 사용법. Apple WWDC 2023 "Bring widgets to life" — Live Activity 모범 사례.
