---
name: swiftui-macos-window
description: macOS SwiftUI 의 window / menubar 가시성 & 사이징 버그를 진단하고 고친다 — window/menubar visibility & sizing bugs. 네 가지 sub-symptom 을 discriminator 로 구분한다. (1) 윈도우가 0×0 / 너무 작게 열림 + CPU 정상 → `.frame` (컨텐트) vs scene `.defaultSize` 혼동 (the defaultsize fix). (2) 윈도우 0×0 + CPU 100% + `MenuBarExtra` label 안에 `TimelineView` → TimelineView 제거하고 @Observable ticker 로 교체. (3) 윈도우가 정상 크기로 열리지만 화면 밖 / 분리된 외부 모니터 위에 뜸 ("앱 실행은 되는데 화면이 안 떠", `NSWindow Frame` 의 음수 origin) → off-screen restore fix. (4) 재실행 (state restoration) 후 윈도우가 아예 안 뜸 / Dock 재클릭 무반응 ("앱은 깔리는데 화면이 안 뜬다") → Window-vs-WindowGroup + applicationShouldHandleReopen. 트리거 — `CGWindowList` bounds (0,0,0,0), `MenuBarExtra`, `NSWindow Frame`, `sample <pid>` 에 `MenuBarExtraController.updateButton`, "윈도우가 0×0", "화면이 안 떠", "윈도우가 어디 있는지 모르겠다".
argument-hint: [symptom or .swift file]
allowed-tools: Read, Glob, Grep, Bash, Edit
---

# swiftui-macos-window — window / menubar visibility & sizing bugs

macOS SwiftUI 앱의 메인 윈도우가 안 보이거나 (0×0 / off-screen / 미출현) MenuBarExtra 가 CPU 를 태우는 네 가지 증상을 실측으로 구분해 맞는 fix shard 로 라우팅한다. **추측 전에 `assets/window_doctor.sh` 로 윈도우의 실제 bounds + 저장된 frame 부터 본다.**

## Trigger

다음 중 하나라도 매치하면 적용 (EN + KO):

- 윈도우가 0×0 으로 / 너무 작게 열림. `CGWindowList` bounds `(0, 0, 0, 0)`. "윈도우가 0×0", "윈도우가 너무 작게 떠".
- 앱 프로세스는 살아있지만 CPU 100% 고정 + 메뉴바 아이콘 무응답. `sample <pid>` 에 `MenuBarExtraController.updateButton` hot path. `MenuBarExtra` label 안에 `TimelineView`.
- "앱 실행은 되는데 화면이 안 떠", "윈도우가 어디 있는지 모르겠다". 윈도우는 정상 크기인데 화면 밖 / 분리한 외부 모니터 위. `NSWindow Frame` 에 음수 origin (예: `-1410 213 900 592`).
- "앱은 깔리는데 화면이 안 뜬다". 첫 실행엔 윈도우가 떴는데 재실행 후 안 뜸, 메뉴바 아이콘만 보임. Dock 아이콘 재클릭 무반응. `Window(_, id:)` + `MenuBarExtra` 패턴.

## Diagnose first

고치기 전에 **추측하지 말고 실측**한다. 윈도우의 실제 on-screen bounds + 저장된 frame 을 한 번에 본다:

```bash
assets/window_doctor.sh <AppName> [bundleId]
# 예: assets/window_doctor.sh Cadence com.example.Cadence
```

스크립트가 출력하는 것:

1. **on-screen window bounds** — `CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], ...)` 로 owner 이름이 `<AppName>` 을 포함하는 윈도우의 x/y/width/height. `width==0 || height==0` 이면 **`FLAG: 0x0 window`**, origin 이 음수/거대값이면 **`FLAG: off-screen origin`** 을 붙여준다.
2. **persisted `NSWindow Frame ...`** — `bundleId` 를 주면 sandboxed (`~/Library/Containers/<bundleId>/Data/Library/Preferences/<bundleId>.plist`) + non-sandboxed (`~/Library/Preferences/<bundleId>.plist`) 양쪽에서 `defaults read` / `PlistBuddy` 로 저장된 frame 줄을 읽는다. 음수 originX 면 외부 모니터에 마지막으로 놓였던 것.

판정:
- bounds 가 **0×0 인데 CPU 는 정상** → defaultsize. **0×0 인데 CPU 100%** (`ps -p <pid> -o %cpu`) → menubarextra-timelineview.
- bounds 가 **정상 크기인데 화면 밖 / persisted frame 의 음수 origin** → offscreen-restore.
- **on-screen 윈도우가 아예 없음** (스크립트가 "no on-screen window found") + 재실행 후 발생 → window-vs-windowgroup.

## Route

| Symptom (discriminator) | Fix | Shard |
|---|---|---|
| 윈도우 0×0 / 너무 작게 열림, **CPU 정상**. `.frame` 을 컨텐트에 걸었는데 안 먹음 | scene 에 `.defaultSize(width:height:)` + `.windowResizability(.contentMinSize)` (컨텐트엔 `.frame(minWidth:minHeight:)` 만) | `references/defaultsize.md` |
| 윈도우 0×0 **+ CPU 100%** + `MenuBarExtra` label 안에 `TimelineView`. `sample` 에 `MenuBarExtraController.updateButton` | `TimelineView` 제거 → `@Observable` 모델의 `tickDate` 를 라벨 body 안에서 *조건부로만* 읽기 | `references/menubarextra-timelineview.md` |
| 윈도우 정상 크기로 열리지만 **화면 밖 / 분리된 외부 모니터** 위. `NSWindow Frame` 음수 origin | `NSViewRepresentable` + `Timer` 폴링으로 NSWindow 잡고 `NSScreen.main.visibleFrame.intersects` false 면 `setFrameOrigin` 으로 main 가운데 재배치 | `references/offscreen-restore.md` |
| 재실행 (state restoration) 후 **윈도우 아예 미출현** / Dock 재클릭 무반응. `Window(_, id:)` + `MenuBarExtra` | `Window` → `WindowGroup` + `CommandGroup(replacing: .newItem) {}` + `applicationShouldHandleReopen` 로 Dock-reopen / find-or-create | `references/window-vs-windowgroup.md` |

## Notes

- 네 증상은 자주 **연쇄**한다: TimelineView 폭주 (`menubarextra-timelineview`) 를 풀면 0×0 이 풀려도 윈도우가 안 뜨거나 (`window-vs-windowgroup`) 화면 밖 (`offscreen-restore`) 일 수 있다. 각 shard 의 Failure table 끝줄이 다음 shard 로 넘긴다. 하나 고치고 다시 `assets/window_doctor.sh` 로 재측정한다.
- 0×0 의 두 원인을 가르는 핵심은 **CPU**: defaultsize 는 layout 결정 실패 (CPU idle), menubarextra-timelineview 는 무한 invalidation 으로 layout 이 *끝나지 않음* (CPU 100%).
- persisted frame / state restoration 데이터는 sandboxed 면 `~/Library/Containers/<bundleId>/...`, 아니면 `~/Library/Preferences/<bundleId>.plist`. 키는 `NSWindow Frame <sceneId>`. `assets/window_doctor.sh` 가 경로와 값을 출력한다. plist 키를 직접 지우는 건 사용자 위치 설정까지 날리므로 최후 수단.
- 4 shards: `references/defaultsize.md`, `references/menubarextra-timelineview.md`, `references/offscreen-restore.md`, `references/window-vs-windowgroup.md`. 각 shard 는 self-contained — 해당 fix 의 steps + code + failure table + notes 전체를 담는다.
