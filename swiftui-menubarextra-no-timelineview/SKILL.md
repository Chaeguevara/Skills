---
name: swiftui-menubarextra-no-timelineview
description: SwiftUI `MenuBarExtra` label 안에 `TimelineView(.periodic(...))` 를 쓰면 macOS 26 (Tahoe) 에서 `MenuBarExtraController.updateButton` 무한 invalidation 루프로 100% CPU 발열 + 메인 윈도우가 0×0 로 멈추는 부작용. 트리거 — macOS 앱에 `MenuBarExtra` 추가/수정 시, 메뉴바 라벨이 매초 카운트다운/시계 표시 필요할 때, 실행 후 활기 없이 100% CPU 가 잡힐 때, `sample <pid>` 로 `MenuBarExtraController.updateButton` 가 hot path 일 때, 윈도우가 안 뜨거나 0×0 으로 생성될 때. 한 줄 fix — `TimelineView` 빼고 `@Observable` 모델의 `tickDate` 프로퍼티를 라벨 body 안에서 *조건부로만* 읽기.
---

# MenuBarExtra label 안에서 TimelineView 금지

## Trigger

다음 중 하나라도 보이면 적용:

- macOS 26 (Tahoe / 25.x kernel) 앱에 `MenuBarExtra` 추가/수정 중이고, 메뉴바 라벨에 매초 카운트다운/시계 표시가 필요
- 앱 프로세스는 살아있지만 CPU 100% 고정
- 메인 윈도우가 만들어지긴 하나 `CGWindowList` 에서 bounds = 0×0, 또는 윈도우가 안 뜸
- 메뉴바 아이콘은 보이지만 hover/click 응답 느림 또는 무응답
- `sample <pid>` stack trace 에 `MenuBarExtraController.updateButton` 이 hot path
- 코드에 이 패턴 존재:

```swift
MenuBarExtra {
    MenuBarContent(model: appModel)
} label: {
    MenuBarLabel(model: appModel)   // ← 여기 안에 TimelineView 가 있으면 문제
}

struct MenuBarLabel: View {
    @Bindable var model: CadenceAppModel
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in    // ← 폭주 원인
            ...
        }
    }
}
```

## Steps

1. CPU 100% 확인:
   ```bash
   ps -p $(pgrep -f "MyApp" | head -1) -o pid,state,%cpu,etime
   ```
2. 무한 루프 위치 확인 (2초간 sample):
   ```bash
   sample $(pgrep -f "MyApp" | head -1) 2 -mayDie | head -60
   ```
   아래 경로가 샘플 전부 (실측 1476 / 1476 샘플) 를 점유하면 이 skill 의 케이스:
   ```
   Update.dispatchActions
    → MenuBarExtraHost.requestUpdate
     → MenuBarExtraController.updateButton
      → NSStatusBarButton setImage:
       → CUI symbol lookup (반복)
   ```
3. 윈도우가 0×0 인지 확인 (Swift 1-liner):
   ```bash
   swift -e '
   import CoreGraphics
   import Foundation
   let infos = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as! [[String: Any]]
   for w in infos where (w["kCGWindowOwnerName"] as? String ?? "").contains("MyApp") {
       print(w["kCGWindowBounds"] as Any)
   }
   '
   ```
4. `MenuBarExtra` 라벨 view 에서 `TimelineView(.periodic(...))` 를 삭제.
5. `@Observable` 모델에 자체 ticker (1Hz~2Hz) 를 두고, 라벨 body 는 그 `tickDate` 를 *조건부로만* 읽도록 교체:
   ```swift
   @MainActor
   @Observable
   final class CadenceAppModel {
       var tickDate: Date = Date()      // 500ms 마다 갱신되는 ticker
       private var tickerTask: Task<Void, Never>?
       // ... startTicker() 가 0.5초마다 self.tickDate = Date()
   }

   struct MenuBarLabel: View {
       @Bindable var model: CadenceAppModel
       var body: some View {
           let phase = model.engine.currentPhase ?? .sit
           let workMode = model.engine.configuration.workMode
           HStack(spacing: 4) {
               Image(systemName: phase.symbolName(for: workMode))
                   .foregroundStyle(phase.tint)
               if model.engine.state != .idle {
                   // ✅ tickDate 는 카운트다운 표시할 때만 읽음
                   Text(format(model.engine.remaining(at: model.tickDate)))
                       .monospacedDigit()
                       .foregroundStyle(phase.tint)
               }
               // idle 일 땐 tickDate 안 읽음 → 불필요한 재렌더 0
           }
       }
   }
   ```
6. 빌드 + 실행 후 Step 1~3 명령 재실행.

## Expected result

- Step 1: `%cpu` 가 100% 가 아니라 idle 수준으로 떨어짐
- Step 2: `MenuBarExtraController.updateButton` 이 hot path 에서 사라짐
- Step 3: 윈도우 bounds 가 0×0 이 아닌 정상 크기
- 카운트다운 중에는 라벨이 정확한 빈도 (ticker 주기) 로 갱신, idle 일 땐 재렌더 0

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| fix 후에도 idle 상태에서 500ms 마다 재렌더 | 라벨 body 가 `tickDate` 를 무조건 읽음 | `if model.engine.state != .idle` 안에서만 읽기 — idle 일 땐 dependency 로 안 잡힘 |
| 빈도 줄였는데 (`by: 60`) 여전히 폭주 | 폭주 원인은 빈도가 아니라 TimelineView × MenuBarExtra 라벨 조합 자체 | `TimelineView` 완전 제거 (Step 4~5) |
| 무한 루프 풀린 뒤에도 윈도우 미출현 | 별개의 window restoration 이슈 | `[[swiftui-window-vs-windowgroup-menubarextra]]` 적용 |
| 무한 루프 풀린 뒤 윈도우가 화면 밖 | 외부 모니터 frame 복원 | `[[swiftui-window-offscreen-restore-fix]]` 적용 |

## Don't

- ❌ `TimelineView(.periodic(by: 1))` → `TimelineView(.periodic(by: 60))` — 빈도만 줄임. 폭주 원인 자체는 동일.
- ❌ `Task.sleep(for: .seconds(1))` 으로 모델에서 매초 invalidation 강제 — 같은 폭주 재현.
- ❌ `MenuBarExtra` 자체 제거 — 기능 손실. 메뉴바 앱 컨셉 자체가 깨짐.
- ❌ `.menuBarExtraStyle(.menu)` 로 변경만 — 라벨 폭주는 그대로.

## Notes

- 원인: `TimelineView(.periodic(by: 1))` 은 자체적으로 매초 body 를 재평가한다. `MenuBarExtra` 의 라벨 binding 은 *모든 body 재평가마다* `NSStatusBarButton.setImage:` 를 호출. macOS 26 의 `MenuBarExtraController` 가 setImage 가 끝나기 전에 또 invalidation 을 쌓아 무한 루프가 만들어진다 (SwiftUI 런타임 회귀로 보임).
- 추가 부작용: 무한 invalidation 으로 main runloop 점유 → SwiftUI 의 윈도우 layout 단계가 끝나지 않음 → `Window` / `WindowGroup` 의 메인 윈도우가 0×0 으로 stuck.
- fix 원리: SwiftUI Observation 시스템이 라벨 body 가 실제로 읽은 프로퍼티만 dependency 로 추적 → 조건부 읽기로 정확한 빈도의 invalidation 만 발생.
- 관련 skill: `[[swiftui-window-vs-windowgroup-menubarextra]]` (같은 조합의 윈도우 미출현), `[[swiftui-window-offscreen-restore-fix]]` (무한 루프 풀린 뒤 발견되는 off-screen 이슈)
