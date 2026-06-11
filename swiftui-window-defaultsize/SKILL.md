---
name: swiftui-window-defaultsize
description: SwiftUI `Window` / `WindowGroup` 의 메인 윈도우가 `.frame(idealWidth:idealHeight:)` 를 컨텐트 뷰에 걸어도 0×0 으로 열린다. `frame` 은 *컨텐트* 사이즈 힌트일 뿐, 윈도우 자체 사이즈는 scene-level `.defaultSize(width:height:)` 로 지정해야 한다. 트리거 — macOS SwiftUI 윈도우가 0×0 으로 열림, `CGWindowList` 에서 Cadence titled window 의 bounds 가 `(0, 0, 0, 0)`, `.frame(minWidth:idealWidth:minHeight:idealHeight:)` 로 사이즈 줬는데도 안 먹음, `MenuBarExtra` 같이 있을 때 더 잘 발생. 한 줄 fix — `WindowGroup { ContentView() }.defaultSize(width: 440, height: 640).windowResizability(.contentMinSize)`.
---

# `.frame()` ≠ Scene `.defaultSize()`

## Trigger

- macOS SwiftUI 윈도우가 0×0 으로 열림 (또는 매우 작게) — 사용자 입장에선 안 보임, 메뉴바 / Dock 에만 표시
- `CGWindowList` 로 확인하면 bounds `{X: 0, Y: 0, Width: 0, Height: 0}`
- `.frame(minWidth:idealWidth:minHeight:idealHeight:)` 로 사이즈 줬는데도 안 먹을 때:
  ```swift
  WindowGroup("Main", id: "main") {
      ContentView()
          .frame(minWidth: 360, idealWidth: 440, minHeight: 560, idealHeight: 640)
  }
  ```
- `MenuBarExtra` 같이 있을 때 빈도 증가

## Steps

1. App 의 `WindowGroup` / `Window` scene 에 scene-level `.defaultSize` + `.windowResizability` 를 추가하고, 컨텐트 `.frame` 은 minimum 만 남긴다:
   ```swift
   WindowGroup("Main", id: "main") {
       ContentView()
           // 컨텐트의 minimum은 frame 으로 유지해도 OK (양보는 못 함의 의미)
           .frame(minWidth: 360, minHeight: 560)
   }
   .defaultSize(width: 440, height: 640)        // ✅ 윈도우의 초기 사이즈
   .windowResizability(.contentMinSize)         // ✅ resize 한계는 컨텐트 minimum 기준
   ```
2. 빌드 + 실행해서 윈도우가 440×640 으로 열리는지 확인한다.

## Expected result

- 윈도우가 launch 시 440×640 (지정값) 으로 열림.
- `CGWindowList` bounds 가 더 이상 `(0, 0, 0, 0)` 아님.
- 사용자가 컨텐트 minimum (360×560) 아래로는 resize 못 함.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| `.frame(idealWidth:idealHeight:)` 줬는데 윈도우 0×0 | `.frame(...)` 은 **View 모디파이어** — 컨텐트 뷰에 사이즈 *힌트* 만 줌. 윈도우 frame 사이즈는 *scene 모디파이어* 가 결정. `.defaultSize()` 없으면 macOS `Window`/`WindowGroup` 이 컨텐트 ideal 을 무시하고 0 으로 결정할 수 있음 — 특히 `MenuBarExtra` 같이 다른 scene 이 있는 경우 | scene 에 `.defaultSize(width:height:)` (Steps 1) |
| `Scene` 에 `.frame()` 붙였는데 효과 없음 | Scene 엔 `.frame` 모디파이어 없음 — 컴파일은 통과하지만 View 모디파이어로 해석돼 무의미 | `.defaultSize` 사용 |
| iOS 에서 `.defaultSize` 무시됨 | iOS 는 윈도우 모드가 없어서 무시됨 (정상) | macOS 13+ 전용으로 이해 |

## Don't

- ❌ `.frame(width: 440, height: 640)` (min/ideal 없이 hard-set) — 윈도우 resize 자체가 망가짐.
- ❌ `GeometryReader` 로 외부 사이즈 받아서 컨텐트 강제 expand — 윈도우 사이즈 계산이 chicken-egg.
- ❌ `NSWindow.setFrame` 으로 AppKit 측에서 강제 — SwiftUI 의 layout 사이클과 충돌.
- ❌ `Window` scene 의 `.frame()` 만 추가 — Scene 엔 `.frame` 모디파이어 없음.

## Notes

- `.defaultSize` 는 macOS 13+ 부터 사용 가능. iOS 에선 무시됨 (윈도우 모드가 없어서).
- 관련 scene 모디파이어:
  - `.defaultSize(width:height:)` — launch 시 윈도우 크기
  - `.defaultPosition(_:)` — launch 시 윈도우 위치 (e.g. `.topTrailing`)
  - `.windowResizability(.contentMinSize)` — resize 한계가 컨텐트의 min 으로 제한
  - `.windowResizability(.contentSize)` — 컨텐트 ideal 에 따라 resize 자체 차단
  - `.windowStyle(.hiddenTitleBar)` — 타이틀바 숨김
  - `.windowToolbarStyle(.unified)` — 툴바 + 타이틀바 통합
- 관련 skill: `[[swiftui-menubarextra-no-timelineview]]` — 비슷한 증상 (0×0) 이지만 원인이 다름 — CPU 폭주로 layout 자체가 끝나지 않는 경우. `[[swiftui-window-vs-windowgroup-menubarextra]]` — 윈도우가 아예 안 뜨는 케이스.
