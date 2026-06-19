# `@Observable` 아닌 store 의 변경을 SwiftUI 에 알리기

## Trigger

- 사용자 보고 (verbatim): "Add tile 눌러도 바로 안 생기고, 다른 화면 갔다 와야 생긴다."
- mutation 후 list 가 바로 안 갱신되고 다른 view interaction (sheet dismiss, 탭 전환, `@State` toggle, timer tick) 후에야 새 row 가 보일 때
- 코드가 이 구조일 때:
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

## Steps

1. 먼저 이 패턴 *대신* 다른 길이 가능한지 확인한다 (가능하면 그쪽이 우선):
   - Store 를 `@Observable` 로 만들 수 있다 → 가장 깔끔. 단 SwiftData `@Model` 은 자체 observation 이 있어서 직접 `@Observable` 안 됨; protocol abstraction 통할 땐 어차피 외부에서 못 봄.
   - List 가 단순한 SwiftData `@Model` 이고 view 가 직접 `@Query` 가능 → `@Query` 가 자동 react. 추상화 안 해도 되면 이게 idiomatic.
   - CoreData → `NSFetchedResultsController` + `@FetchRequest` (SwiftData 의 옛 패턴, 동일 자동 react).
   - 추상화 layer 가 필요한 경우 (테스트용 InMemory + 실 SwiftData 둘 다 지원, multiple stores 합쳐서 보여줄 때 등) → version counter 가 best. Step 2 로.
2. `@Observable` AppModel 에 monotonic counter + mutation wrapper 를 추가한다:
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
   ```
3. View body 첫 줄에 counter 를 read 해서 dependency 등록한다:
   ```swift
   struct CrazyHomeView: View {
       @Bindable var model: AppModel
       var body: some View {
           // ← body 첫 줄에 read. Observation runtime 이 dependency 등록.
           let _ = model.crazyTaskListVersion
           let tasks = model.crazyStore.allTasks()
           ForEach(tasks) { ... }
       }
   }
   ```
4. 모든 mutation 호출지점을 wrapper 로 바꾼다 — `model.crazyStore.upsertTask(x)` 직접 호출 금지:
   ```swift
   model.upsertCrazyTask(newTask)   // → counter bump → view invalidate → 즉시 갱신
   ```

## app↔widget 으로 확장 (별도 프로세스)

같은 프로세스 안에선 위 version counter 가 view 를 invalidate 한다. 그런데 **widget extension 은 메인 앱과 메모리를 공유하지 않는 별도 프로세스**라, 같은 `AppModel` 인스턴스도, 같은 `var version` 도 못 본다. app 에서 데이터를 바꿔도 widget 은 옛 값을 보여준다. bridge 는 두 단계:

1. 공유 store 를 App Group `UserDefaults(suiteName:)` 로 둔다 (앱·위젯 둘 다 같은 suite 를 읽음). version/counter 도 거기에 같이 쓴다:
   ```swift
   // 앱과 위젯 양쪽 타겟이 같은 App Group 으로 접근.
   let shared = UserDefaults(suiteName: "group.com.example.crazy")!

   // 앱: mutation wrapper 안에서 값 + version 을 공유 store 에 기록
   func upsertCrazyTask(_ task: CrazyTask) {
       crazyStore.upsertTask(task)
       crazyTaskListVersion &+= 1
       shared.set(crazyTaskListVersion, forKey: "crazyTaskListVersion")
       // ... 위젯이 보여줄 값도 shared 에 기록
       WidgetCenter.shared.reloadAllTimelines()   // ← 위젯 타임라인 강제 reload
   }
   ```
2. widget 의 `TimelineProvider` 는 그 App Group store 에서 값을 읽는다:
   ```swift
   let shared = UserDefaults(suiteName: "group.com.example.crazy")!
   let version = shared.integer(forKey: "crazyTaskListVersion")
   // ... shared 에서 위젯 표시값 read 해서 entry 구성
   ```
   `WidgetCenter.shared.reloadAllTimelines()` (또는 `reloadTimelines(ofKind:)`) 가 위젯에게 "타임라인 다시 만들라" 고 알린다 — App Group store 의 새 값이 곧 반영된다.

## Expected result

- mutation 직후 (다른 interaction 없이) list 에 새/변경 row 가 즉시 나타남.
- "Add tile 눌러도 바로 안 생긴다" 증상 소멸.
- app 에서 값 변경 시 widget 도 (App Group store + `reloadAllTimelines()` 경유) 곧 새 값 표시.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| mutation 후 여전히 지연 갱신 | 어떤 호출지점이 wrapper 대신 `model.crazyStore.upsertTask(...)` 직접 호출 — counter bump 누락 | 모든 mutation 을 wrapper (`upsertCrazyTask` / `deleteCrazyTask`) 로 통일 |
| counter bump 했는데 view 안 갱신 | body 에서 `model.crazyTaskListVersion` 을 read 안 함 — Observation dependency 미등록 | body 첫 줄에 `let _ = model.crazyTaskListVersion` |
| 새 mutation 종류 추가 후 그 mutation 만 안 갱신 | 새 wrapper 에 `&+= 1` 빠짐 | wrapper 안에서 store 호출 직후 `crazyTaskListVersion &+= 1` |
| store property 변경인데 Observation 이 아예 안 잡음 | `crazyStore` 는 `let` (reference 자체는 안 바뀜), `allTasks()` 는 함수 호출 — Observation runtime 이 추적할 published property 가 없음 | version counter 패턴 (Steps 2–4) |
| 앱은 갱신되는데 widget 만 stale | widget 은 별도 프로세스 — 같은 메모리/version 못 봄 | App Group `UserDefaults(suiteName:)` 공유 + `WidgetCenter.shared.reloadAllTimelines()` (app↔widget 섹션) |

## Don't

- ❌ View 에서 `model.tickDate` (timer) 만 dependency 로 read — mutation 후 최대 1초 지연, 즉각 보장 없음.
- ❌ `.id(UUID())` 로 ForEach 매번 re-render 강제 — 매 body 마다 모든 child view 재생성, performance 폭주.
- ❌ `NotificationCenter.default.post` 로 broadcast 후 view 에서 `.onReceive` — 두 곳 다 관리해야 함, 더 복잡.
- ❌ `@State var tasks: [Task] = []` 로 view-local cache + manual refresh — model 과 view 가 truth 두 군데 보유, 동기화 코드 폭발.
- ❌ View 에서 `model.crazyStore.upsertTask(x); model.crazyTaskListVersion += 1` 두 줄 직접 호출 — 동작은 하지만 다음 작업자가 한 줄만 호출하고 carriage forgetting → bug. "어떤 mutation 이 counter 를 bump 해야 하나" 가 호출 site 마다 분산됨. Wrapper 로 한 곳에 invariant 모음.
- ❌ widget 표시값을 standard `UserDefaults.standard` 에 쓰기 — widget extension 은 못 봄. 반드시 App Group `UserDefaults(suiteName:)`.

## Notes

- 원인 정리: `@Observable` 매크로는 클래스의 stored property 변경을 자동 감지. View body 에서 그 property 를 read 하면 dependency 등록 → 변경 시 invalidate. 함수 호출 결과는 추적 불가. 다른 view interaction 이 body 재호출 → 그제서야 `allTasks()` 가 새 결과 반환 → ForEach diff → 새 row 보임 = *지연* 갱신.
- `&+=` 는 wrap-around-safe addition (Int overflow 안 일어남, 65535 정도 mutation 마다 0 으로 wrap — 무해).
- app↔widget 은 메모리 공유가 없으므로 version counter 만으론 부족 — App Group store 로 *값 자체* 를 넘기고 `WidgetCenter` 로 reload 를 trigger 해야 한다. 같은 메커니즘 (version 으로 stale 감지) 의 cross-process 버전.
- 관련: `../apple-build/references/cross-platform-modifiers.md` — 또 다른 자주 만나는 SwiftUI gotcha. `../swift6-concurrency/references/sending-non-sendable.md` — Swift 6 strict concurrency 와 별개 카테고리지만 같이 자주 만남 (ActivityKit `Activity<T>` 를 actor boundary 너머로 보낼 때).
