---
name: live-activity-update-budget-debounce
description: iOS Live Activity (ActivityKit) 의 `Activity.update(_:)` 는 시스템 throttling 대상 — 매 SwiftUI tick / 매 키 입력마다 호출하면 iOS 가 조용히 drop 하거나 widget extension 가 죽는다. 트리거 — Lock Screen / Dynamic Island Activity 가 자주 변하는 값(노트 / counter / progress) 을 표시하고 ContentState 를 빠르게 push 하려는 코드, "live activity 가 멈춘다" / "lock screen 이 stale" 보고, 매 0.5s ticker 안에서 `await activity.update(...)` 패턴이 보일 때. 한 줄 fix — manager 안에 `lastPushAt: Date` + ~5초 debounce, deferred Task 로 catch-up push, 그리고 widget 표시는 가능하면 `Text(timerInterval:countsDown:)` 처럼 *self-ticking* SwiftUI 위젯에 위임해서 push 자체를 안 함.
---

# Apple Live Activity update budget — debounce 패턴

## 증상

- Lock Screen Live Activity 가 "최근 값" 으로 갱신 안 됨.
- 시뮬레이터에선 됐는데 실기기에서 stale.
- `os_log` 에 "Activity update rejected" / "exceeded budget" 류 메시지.
- Dynamic Island 가 reload 후에야 새 값 표시.
- 한참 후에 (~수 분) 다시 살아남.
- 배터리 통계에 widget extension 가 비정상적 CPU.

## 원인

ActivityKit 은 `Activity<T>.update(_:)` 호출에 **시스템 throttle** 을 건다 (정확한 budget 은 Apple 비공개). 0.5s 마다 호출 → 1분에 120번 → iOS 가 drop 시작 → 최악엔 process kill.

Push 가 throttle 되어도 SwiftUI 위젯 내부의 *self-ticking* widget (`Text(timerInterval:)`, `ProgressView(timerInterval:)`) 은 *별도로* 자동 갱신됨. 즉 시간 ticking 은 무료, 사용자 입력 동기화만 budget 소비.

## 해결

### 1. Manager 에 debounce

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

### 2. 시간 표시는 SwiftUI self-ticking 위젯에 위임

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

## Trade-off

- 최대 5초 stale: 사용자가 lock 한 직후 마지막 입력 5초간 안 보임. 보통 OK.
- "정확히 0.5s 마다" UI 가 변해야 한다면 self-ticking 위젯 쓸 수 있는지 먼저 확인 — 거의 항상 가능.

## 적용 체크리스트

- [ ] `Activity.update` 호출하는 모든 경로에 debounce manager 통과?
- [ ] 시간 / count-up 표시는 `Text(timerInterval:)` / `Text(state:)` 등 self-tick 위젯?
- [ ] `staleDate` 충분히 길게 (몇 시간) 잡았는지 — 짧으면 시스템이 일찍 dim.
- [ ] 사용자 입력 (note / counter) 변화만 manager 로 push?

## 관련

- `swiftui-text-timerinterval-pitfalls` — self-ticking 위젯 사용법
- Apple WWDC 2023 "Bring widgets to life" — Live Activity 모범 사례
