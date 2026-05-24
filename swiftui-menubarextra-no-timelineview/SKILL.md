---
name: swiftui-menubarextra-no-timelineview
description: SwiftUI `MenuBarExtra` label 안에 `TimelineView(.periodic(...))` 를 쓰면 macOS 26 (Tahoe) 에서 `MenuBarExtraController.updateButton` 무한 invalidation 루프로 100% CPU 발열 + 메인 윈도우가 0×0 로 멈추는 부작용. 트리거 — macOS 앱에 `MenuBarExtra` 추가/수정 시, 메뉴바 라벨이 매초 카운트다운/시계 표시 필요할 때, 실행 후 활기 없이 100% CPU 가 잡힐 때, `sample <pid>` 로 `MenuBarExtraController.updateButton` 가 hot path 일 때, 윈도우가 안 뜨거나 0×0 으로 생성될 때. 한 줄 fix — `TimelineView` 빼고 `@Observable` 모델의 `tickDate` 프로퍼티를 라벨 body 안에서 *조건부로만* 읽기.
---

# MenuBarExtra label 안에서 TimelineView 금지

SwiftUI 의 `MenuBarExtra` 가 다음과 같이 구성된 라벨을 가지면 macOS 26 (Tahoe / 25.x kernel) 의 SwiftUI 런타임이 `MenuBarExtraController.updateButton` 을 무한히 invalidation 큐에 쌓는다.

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

## 증상

- 앱 프로세스는 살아있지만 CPU 100% 고정
- 메인 윈도우가 만들어지긴 하나 `CGWindowList` 에서 bounds = 0×0
- `sample <pid> 2` 로 stack trace 뜨면 다음 경로가 1476 / 1476 샘플 점유:
  ```
  Update.dispatchActions
   → MenuBarExtraHost.requestUpdate
    → MenuBarExtraController.updateButton
     → NSStatusBarButton setImage:
      → CUI symbol lookup (반복)
  ```
- 메뉴바 아이콘은 보이지만 hover/click 응답 느림 또는 무응답

## 원인

`TimelineView(.periodic(by: 1))` 은 자체적으로 매초 body 를 재평가한다. `MenuBarExtra` 의 라벨 binding 은 *모든 body 재평가마다* `NSStatusBarButton.setImage:` 를 호출. macOS 26 의 `MenuBarExtraController` 가 setImage 가 끝나기 전에 또 invalidation 을 쌓아 무한 루프가 만들어진다 (SwiftUI 런타임 회귀로 보임).

추가 부작용 — 무한 invalidation 으로 main runloop 점유 → SwiftUI 의 윈도우 layout 단계가 끝나지 않음 → `Window` / `WindowGroup` 의 메인 윈도우가 0×0 으로 stuck.

## Fix

`@Observable` 모델에 자체 ticker (1Hz~2Hz) 가 이미 있다면, 그 모델의 `tickDate` 프로퍼티를 라벨 body 안에서 *조건부로* 읽기. SwiftUI 의 Observation 시스템이 자동으로 정확한 빈도로 invalidation 발생.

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

조건부 읽기가 핵심 — idle 일 땐 `tickDate` 가 dependency 로 안 잡혀서 500ms 마다 재렌더 안 일어난다.

## 진단 명령

```bash
# 100% CPU 인지 빠르게 확인
ps -p $(pgrep -f "MyApp" | head -1) -o pid,state,%cpu,etime

# 무한 루프 위치 확인 (2초간 sample)
sample $(pgrep -f "MyApp" | head -1) 2 -mayDie | head -60

# 윈도우가 0×0 인지 확인 (Swift 1-liner)
swift -e '
import CoreGraphics
import Foundation
let infos = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as! [[String: Any]]
for w in infos where (w["kCGWindowOwnerName"] as? String ?? "").contains("MyApp") {
    print(w["kCGWindowBounds"] as Any)
}
'
```

## 회피해야 할 잘못된 fix

- ❌ `TimelineView(.periodic(by: 1))` → `TimelineView(.periodic(by: 60))` — 빈도만 줄임. 폭주 원인 자체는 동일.
- ❌ `Task.sleep(for: .seconds(1))` 으로 모델에서 매초 invalidation 강제 — 같은 폭주 재현.
- ❌ `MenuBarExtra` 자체 제거 — 기능 손실. 메뉴바 앱 컨셉 자체가 깨짐.
- ❌ `.menuBarExtraStyle(.menu)` 로 변경만 — 라벨 폭주는 그대로.

## 관련 skill

- `[[swiftui-window-vs-windowgroup-menubarextra]]` — 같은 조합에서 발생하는 윈도우 미출현 이슈
- `[[swiftui-window-offscreen-restore-fix]]` — 무한 루프 풀린 뒤에 발견되는 윈도우 off-screen 이슈
