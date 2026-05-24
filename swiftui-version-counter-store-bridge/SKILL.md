---
name: swiftui-version-counter-store-bridge
description: SwiftUI 뷰가 plain (non-`@Observable`) protocol-backed store 의 mutation 을 react 못 한다 — view body 에서 `store.allItems()` 호출하지만 store mutation 후 list 가 immediate refresh 안 됨, 다른 trigger (timer/state toggle) 가 있어야 비로소 보임. 트리거 — SwiftUI 뷰가 `protocol XYZStore` 같은 추상화된 store 의 변경을 read 후 보여주는데, mutation 후 새 데이터가 바로 안 나타나고 다른 view interaction (탭 전환/sheet dismiss/timer tick) 후에야 나타날 때. 패턴 — `@Observable` AppModel 에 `version: Int` counter 추가 + mutation wrapper 메서드 (`upsertX` / `deleteX`) 가 `version &+= 1`, view 는 body 첫 줄에 `let _ = model.itemListVersion` 로 dependency 등록.
---

# `@Observable` 아닌 store 의 변경을 SwiftUI 에 알리기

## 증상

```swift
protocol CrazyStore: AnyObject {
    func allTasks() -> [CrazyTask]
    func upsertTask(_ task: CrazyTask)
}

@MainActor
@Observable
final class AppModel {
    let crazyStore: CrazyStore   // ← @Observable 아님
}

struct CrazyHomeView: View {
    @Bindable var model: AppModel
    var body: some View {
        let tasks = model.crazyStore.allTasks()   // 매 body 호출마다 fresh
        ForEach(tasks) { ... }
    }
}

// 어딘가에서
model.crazyStore.upsertTask(newTask)   // 추가됨
// → view 는 바로 안 갱신. 다음 view re-render trigger (sheet dismiss, timer tick) 까지 옛 list.
```

사용자가 본 증상: "Add tile 눌러도 바로 안 생기고, 다른 화면 갔다 와야 생긴다."

## 원인

`@Observable` 매크로는 클래스의 stored property 변경을 자동 감지. View body 에서 그 property 를 read 하면 dependency 등록 → 변경 시 invalidate.

문제: `crazyStore` 는 `let` (reference 자체는 안 바뀜). `crazyStore.allTasks()` 는 함수 호출 — Observation runtime 이 추적할 published property 가 없음. Mutation 후 SwiftUI 가 "뭔가 바뀌었다" 고 알 길이 없음.

다른 view interaction (sheet dismiss, `@State` toggle, `tickDate` 변경 등) 이 body 재호출 → 그제서야 `allTasks()` 가 새 결과 반환 → ForEach diff → 새 row 보임. *지연* 갱신.

## Fix — Version counter 패턴

`@Observable` AppModel 에 monotonic counter 두고 mutation 마다 bump. View 는 그 counter 를 dependency 로 read.

```swift
@MainActor
@Observable
final class AppModel {
    let crazyStore: CrazyStore

    /// Bumped on every Crazy task list mutation. View reads this so
    /// SwiftUI knows when to re-fetch allTasks().
    var crazyTaskListVersion: Int = 0

    // Mutation wrappers — view should call these, NOT store directly.
    func upsertCrazyTask(_ task: CrazyTask) {
        crazyStore.upsertTask(task)
        crazyTaskListVersion &+= 1   // wrap-around safe
    }

    func deleteCrazyTask(id: UUID) {
        crazyStore.deleteTask(id: id)
        crazyTaskListVersion &+= 1
    }
}

struct CrazyHomeView: View {
    @Bindable var model: AppModel
    var body: some View {
        // ← body 첫 줄에 read. Observation runtime 이 dependency 등록.
        let _ = model.crazyTaskListVersion
        let tasks = model.crazyStore.allTasks()
        ForEach(tasks) { ... }
    }
}

// 사용:
model.upsertCrazyTask(newTask)   // → counter bump → view invalidate → 즉시 갱신
```

`&+=` 는 wrap-around-safe addition (Int overflow 안 일어남, 65535 정도 mutation 마다 0 으로 wrap — 무해).

## 왜 wrapper 메서드를 따로 만드나

View 가 `model.crazyStore.upsertTask(x); model.crazyTaskListVersion += 1` 식으로 직접 두 줄 호출해도 동작은 함. 하지만:
- 다음 작업자가 한 줄만 호출하고 carriage forgetting → bug
- "어떤 mutation 이 counter 를 bump 해야 하나" 가 호출 site 마다 분산

Wrapper 로 한 곳에 invariant 모음.

## 언제 이 패턴 *대신* 다른 길로

- **Store 를 `@Observable` 로 만들 수 있다** — 가장 깔끔. 단 SwiftData `@Model` 은 자체 observation 이 있어서 직접 `@Observable` 안 됨; protocol abstraction 통할 땐 어차피 외부에서 못 봄.
- **List 가 단순한 SwiftData @Model 이고 view 가 직접 `@Query`** — `@Query` 가 자동 react. 추상화 안 해도 되면 이게 idiomatic.
- **CoreData NSFetchedResultsController + `@FetchRequest`** — SwiftData 의 옛 패턴, 동일 자동 react.

추상화 layer 가 필요한 경우 (테스트용 InMemory + 실 SwiftData 둘 다 지원, multiple stores 합쳐서 보여줄 때 등) 에 version counter 가 best.

## 회피해야 할 잘못된 fix

- ❌ View 에서 `model.tickDate` (timer) 만 dependency 로 read — mutation 후 최대 1초 지연. 즉각 보장 없음
- ❌ `.id(UUID())` 로 ForEach 매번 re-render 강제 — 매 body 마다 모든 child view 재생성, performance 폭주
- ❌ `NotificationCenter.default.post` 로 broadcast 후 view 에서 `.onReceive` — 두 곳 다 관리해야 함, 더 복잡
- ❌ `@State var tasks: [Task] = []` 로 view-local cache + manual refresh — model 과 view 가 truth 두 군데 보유, 동기화 코드 폭발

## 관련 skill

- `[[swiftui-cross-platform-conditional-modifiers]]` — 또 다른 자주 만나는 SwiftUI gotcha
- `[[swift6-sending-non-sendable-apple-types]]` — Swift 6 strict concurrency 와 별개 카테고리지만 같이 자주 만남
