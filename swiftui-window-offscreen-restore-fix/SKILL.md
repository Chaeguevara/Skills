---
name: swiftui-window-offscreen-restore-fix
description: SwiftUI macOS 앱이 윈도우 frame 을 plist 에 저장하는데, 외부 모니터에 떠 있던 frame 이 그 외부 모니터를 분리/꺼버린 뒤에도 복원돼서 윈도우가 화면 밖에 떠 있는 (= 사용자한테 안 보이는) 상태. 트리거 — "앱 실행은 되는데 화면이 안 떠", "윈도우가 어디 있는지 모르겠다", macOS 앱이 외부 모니터 있던 시기에 쓰던 위치 그대로 복원될 때, NSScreen.screens 에 외부 모니터가 잡혀있지만 사용자가 그쪽을 안 보고 있을 때. 한 줄 fix — `NSViewRepresentable` + `Timer.scheduledTimer` 폴링으로 NSWindow 잡고 `NSScreen.main.visibleFrame.intersects(window.frame)` 가 false 면 `setFrameOrigin` 으로 main screen 가운데로 재배치.
---

# 외부 모니터에 갇혀 안 보이는 윈도우

## Trigger

다음 매치 시 적용:

- 사용자 phrase: "앱 실행은 되는데 화면이 안 떠" / "윈도우가 어디 있는지 모르겠다"
- 앱 프로세스는 살아있음 (Dock 에 표시, Activity Monitor 에 PID 있음) + 메뉴바는 활성 (앱 메뉴가 메뉴바에 나타남) + 메인 윈도우만 안 보임
- 외부 모니터 있던 시기에 쓰던 위치 그대로 복원됨
- `~/Library/.../Preferences/<bundleId>.plist` 의 `NSWindow Frame main` 값이 음수 X 좌표 (예: `-1410 213 900 592 -1920 -134 1920 1050`)
- `NSScreen.screens` 에 외부 모니터가 잡혀있지만 사용자가 그쪽을 안 보고 있을 때

## Steps

1. 윈도우 (예: Cadence) 가 어느 디스플레이에 있는지 확인:
   ```bash
   swift -e '
   import CoreGraphics
   import Foundation
   let infos = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as! [[String: Any]]
   for w in infos where (w["kCGWindowOwnerName"] as? String ?? "").contains("Cadence") {
       print(w["kCGWindowName"] ?? "", w["kCGWindowBounds"] ?? "")
   }
   '
   ```
2. 현재 NSScreen 목록 (사용자 환경) 확인:
   ```bash
   swift -e '
   import AppKit
   for s in NSScreen.screens { print("frame=\(s.frame) visibleFrame=\(s.visibleFrame)") }
   print("main=\(NSScreen.main?.frame ?? .zero)")
   '
   ```
3. 외부 디스플레이 캡쳐로 거기 떠 있는지 확인:
   ```bash
   screencapture -x -D 2 -t png /tmp/display2.png
   ```
4. Step 1 bounds 가 Step 2 의 main visibleFrame 과 교차 안 하면 이 케이스. 아래 코드 추가:
   ```swift
   import SwiftUI
   import AppKit

   /// 윈도우가 *사용자가 보고 있는* 화면 (NSScreen.main) 위에 있는지 확인.
   /// 없으면 main 화면 가운데로 옮긴다. 사이즈는 안 건드림.
   struct WindowVisibilityFixer: NSViewRepresentable {
       func makeNSView(context: Context) -> NSView {
           let v = NSView()
           context.coordinator.start(for: v)
           return v
       }
       func updateNSView(_ nsView: NSView, context: Context) {}
       func makeCoordinator() -> Coordinator { Coordinator() }

       final class Coordinator {
           private var timer: Timer?
           private var didFix = false

           // SwiftUI 가 makeNSView 호출 시점엔 view 가 아직 NSWindow 에 attach 안 됨.
           // updateNSView 도 무조건 호출되는 보장 없음. 폴링이 가장 안전.
           func start(for view: NSView) {
               timer?.invalidate()
               timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self, weak view] t in
                   guard let self else { t.invalidate(); return }
                   if let window = view?.window {
                       self.fix(window)
                       self.didFix = true
                       t.invalidate()
                   } else if self.didFix {
                       t.invalidate()
                   }
               }
           }

           private func fix(_ window: NSWindow) {
               guard let main = NSScreen.main else { return }
               // NSScreen.screens 가 아니라 NSScreen.main 으로 비교 — "사용자가 보는 화면" 기준.
               if !main.visibleFrame.intersects(window.frame) {
                   let f = main.visibleFrame
                   let s = window.frame.size
                   window.setFrameOrigin(NSPoint(
                       x: f.midX - s.width / 2,
                       y: f.midY - s.height / 2
                   ))
               }
           }
       }
   }
   ```
5. 메인 view 의 background 에 끼워넣기:
   ```swift
   struct MainView: View {
       var body: some View {
           SomeContent()
               .background(WindowVisibilityFixer())   // ← background 에 끼워넣기
       }
   }
   ```
6. 빌드 + 실행 후 Step 1 재실행.

## Expected result

- 실행 시 윈도우가 `NSScreen.main` (사용자가 보고 있는 화면) 의 visibleFrame 가운데에 나타남
- 윈도우 사이즈는 저장된 값 그대로 유지 (origin 만 이동)
- 윈도우가 이미 main 화면 위에 있으면 아무 변화 없음 (사용자가 일부러 옮긴 위치 보존)

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| 외부 모니터 켜져 있는데도 윈도우를 못 봄 | 케이블만 연결 + 모니터 꺼짐 OR 뒤돌아 있음 — `NSScreen.screens` 엔 잡혀 "기술적으로 화면 위", macOS 자동 reposition 미발동 | Step 4 코드 그대로 (`NSScreen.main` 기준 비교) |
| fixer 가 윈도우를 못 잡음 | `makeNSView` 시점엔 view 가 NSWindow 에 미attach, `updateNSView` 호출 보장 없음 | Timer 0.05s 폴링 유지 (코드에 포함) |
| 윈도우 자체 미출현 (off-screen 아님) | `Window` + `MenuBarExtra` restoration 이슈 | `[[swiftui-window-vs-windowgroup-menubarextra]]` 적용 |
| 윈도우 0×0 + CPU 100% | MenuBarExtra label 의 TimelineView 폭주 | `[[swiftui-menubarextra-no-timelineview]]` 적용 |

## Don't

- ❌ `NSScreen.screens.contains { $0.visibleFrame.intersects(window.frame) }` 만 확인 — 외부 모니터가 켜져 있지만 안 보는 경우 못 잡음
- ❌ launch 마다 plist 의 `NSWindow Frame` 키 지우기 — 사용자의 일부러 옮긴 위치도 매번 리셋
- ❌ `setFrame(...)` 으로 사이즈까지 강제 — 사용자가 리사이즈한 게 매번 되돌아감
- ❌ `applicationDidFinishLaunching` 에서 한 번만 체크 — SwiftUI 가 NSWindow 만들기 *전* 에 실행되면 못 잡음

## Notes

- 원인: macOS 의 NSWindow 자동 frame 저장이 sandboxed/non-sandboxed 둘 다 동작.
  - sandboxed: `~/Library/Containers/<bundleId>/Data/Library/Preferences/<bundleId>.plist`
  - non-sandboxed: `~/Library/Preferences/<bundleId>.plist`
  - 저장 형식: `NSWindow Frame <sceneId>` 키에 `"originX originY width height screenOriginX screenOriginY screenWidth screenHeight"`.
- 문제 상황 두 종류:
  1. **외부 모니터 제거** — 외부에서 작업하다 분리하면 frame 은 음수 X 좌표 그대로 복원됨. `NSScreen.screens` 에 그 디스플레이가 없으니 윈도우가 진짜 화면 밖.
  2. **외부 모니터 켜져 있지만 안 보는 중** — `NSScreen.screens` 에는 잡혀서 macOS 자동 reposition 미발동. 사용자 입장에선 사라진 거.
- 관련 skill: `[[swiftui-menubarextra-no-timelineview]]` (같이 발생하는 100% CPU 폭주), `[[swiftui-window-vs-windowgroup-menubarextra]]` (같이 발생하는 윈도우 자체 미출현)
