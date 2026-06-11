---
name: macos-nspanel-screensaver-overlay
description: macOS 에서 모든 앱 위에 떠 모든 Space (다른 데스크탑, full-screen 앱 포함) 에서 보이는 일시적 alert/overlay 윈도우. UNUserNotification 으로는 부족해서 "지금 당장 사용자가 봐야 한다" 인 케이스. 트리거 — 사용자가 macOS 에서 "알림이 약해서 자꾸 놓친다", "화면 전체 덮는 alert 같은 게 필요하다", 페이즈 boundary / 세션 종료 / break 시간 등 강한 attention 필요할 때. 핵심 패턴 — `NSPanel(styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView])` + `level = .screenSaver` + `collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]` + 모든 NSScreen union frame 으로 set, `orderFrontRegardless()` 로 띄움.
---

# 모든 앱 위에 떠 모든 Space 에서 보이는 macOS overlay

## Trigger

- 사용자 발화 (그대로 매칭): "알림이 약해서 자꾸 놓친다", "화면 전체 덮는 alert 같은 게 필요하다", 사용자 본인 표현 — "정신차리고 세션을 끝내던 하지"
- 페이즈 boundary / break 시간 / 세션 종료 등 사용자가 *지금* 봐야 하는 알림
- 메뉴바 아이콘 / Notification Center 가 너무 조용해서 사용자가 자꾸 놓치는 경우

UNUserNotificationCenter alert 는 시스템 알림 권한 + 알림 배너만 — full-screen 안 됨. modal NSAlert 는 self-app 윈도우 안에서만. **NSPanel @ .screenSaver** 가 정답.

## Steps

1. 대상 화면 결정. 기본값은 *한 화면* 고정 (사용자 시선 = 메인 윈도우가 있는 화면). 모든 화면을 dim 하라는 명시 요구가 없으면 이 방식 사용 — 좌표 산수 없음:

```swift
// 사용자 시선 = 메인 윈도우가 있는 화면. 폴백 체인 깊게.
let screen = NSApp.keyWindow?.screen
    ?? NSApp.mainWindow?.screen
    ?? NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain })?.screen
    ?? NSScreen.main
    ?? NSScreen.screens.first
guard let screen else { return }
let frame = screen.frame
```

2. Controller 작성 — panel 생성 + 옵션 + auto-dismiss:

```swift
import AppKit
import SwiftUI

@MainActor
final class FullScreenAlertController {
    static let shared = FullScreenAlertController()
    private var panel: NSPanel?
    private var dismissTask: Task<Void, Never>?

    func present(@ViewBuilder content: () -> some View) {
        dismiss()    // 이전 alert 정리

        let hosting = NSHostingController(rootView: content())
        // frame = step 1 의 screen.frame

        let panel = NSPanel(
            contentRect: frame,
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.level = .screenSaver                  // 모든 앱/Dock/메뉴바 위
        panel.collectionBehavior = [
            .canJoinAllSpaces,                       // 모든 Space 에서 보임
            .stationary,                             // Mission Control 안 따라감
            .fullScreenAuxiliary                     // full-screen 앱 위에도 나타남
        ]
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = false
        panel.isMovable = false
        panel.backgroundColor = .clear              // SwiftUI content 가 dim 처리
        panel.hasShadow = false
        panel.contentViewController = hosting
        panel.setFrame(frame, display: true)
        panel.orderFrontRegardless()                // 다른 앱이 frontmost 여도 띄움

        self.panel = panel

        // Auto-dismiss — 사용자가 자리 비웠을 때 trap 방지
        dismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(12))
            self.dismiss()
        }
    }

    func dismiss() {
        dismissTask?.cancel()
        dismissTask = nil
        panel?.orderOut(nil)
        panel = nil
    }
}
```

3. SwiftUI content — dim background + 가운데 박스. ZStack default `.center` alignment 가 자연스럽게 그 화면 가운데에 카드 놓음:

```swift
ZStack {                              // default .center
    Rectangle()
        .fill(.black.opacity(0.55))
        .contentShape(Rectangle())
        .onTapGesture { onDismiss() }

    VStack(spacing: 24) {
        Image(systemName: "figure.walk")
            .font(.system(size: 96))
        Text("Time to move")
            .font(.system(size: 52, weight: .bold, design: .rounded))
        Button("Got it", action: onDismiss)
            .keyboardShortcut(.return, modifiers: [])
            .keyboardShortcut(.escape, modifiers: [])
    }
    .frame(maxWidth: 640)
    .padding(48)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 32))
}
.ignoresSafeArea()                    // 메뉴바/dock inset 무시 — 카드도 panel 도 같이
```

4. 확인 (single-monitor 에서 multi-monitor simulate): step 1 의 `screen` 을 강제로 `NSScreen.screens.last` 로 바꿔서 다른 화면에 떠도 가운데 잘 잡는지 확인.

## Expected result

- 다른 앱이 frontmost 인 상태에서도 panel 이 즉시 표시 (메뉴바/Dock/full-screen 앱 위, 모든 Space 에서 보임).
- 패널이 떠도 내 앱이 frontmost 가 안 됨 — 사용자가 다른 앱 작업 중이면 그 앱 그대로.
- 카드가 사용자가 보고 있는 화면 가운데에 정확히 위치.
- tap / ESC / Enter 로 dismiss 가능, 12초 후 auto-dismiss.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| multi-monitor (side-by-side) 사용자: "alert 가 두 모니터 사이 빈 공간에 떠 있다" / "반쪽씩 잘려서 나온다" / "왼쪽 아래로 치우쳐서 뜬다" (본인은 single-monitor 라 못 본 버그) | 원인 1: panel frame 을 union 으로 깔고 content 를 `VStack { ... }.frame(maxWidth: 640)` 만 쓰면 hosting view 의 *기하학적 가운데* 정렬 — union frame 의 midpoint = 두 모니터 가운데 = **모니터 사이 갭** = 사용자 시야 밖 | union 포기, step 1 처럼 한 화면 고정 |
| `.position(x:y:)` 좌표 변환으로 카드 위치 잡으려 했는데 (union 유지 + `NSScreen.main` 가운데, AppKit↔SwiftUI Y-flip 까지 정확히 계산) 실기기에서 왼쪽 아래로 드리프트 | 원인 2 (더 깊이): SwiftUI hosting view 안의 ZStack 은 macOS *safe area* (menu bar 24pt + dock zone) 만큼 inset 됨. `.position` 좌표계가 ZStack 의 *축소된* 로컬 frame 기준이라 계산한 (x, y) 가 실제 픽셀 위치와 어긋남. `alignment: .topLeading` + 자식 `.ignoresSafeArea()` 도 못 잡음 — `.position` 은 부모 frame 기준이라 부모가 inset 되면 같이 밀림 | 좌표 산수 포기, 한 화면 고정 + default center alignment |
| 다른 앱이 frontmost 일 때 panel 안 뜸 | `orderFront` 류만 호출 | `orderFrontRegardless()` |
| full-screen 앱 위에서 안 보임 | `.fullScreenAuxiliary` 누락 | collectionBehavior 에 추가 |
| 다른 Space 에서 안 보임 / Space 전환 시 사라짐 | `.canJoinAllSpaces` / `.stationary` 누락 | collectionBehavior 에 추가 |
| panel 뜨면서 내 앱이 frontmost 로 활성화 | `.nonactivatingPanel` 누락 | styleMask 에 추가 |
| 사용자가 자리 비웠다 돌아오니 alert 에 갇힘 | auto-dismiss 없음 | 10–15초 timeout Task |

## Don't

- ❌ `NSAlert.beginSheetModal(for: window)` — sheet 는 본인 윈도우 안에서만 + 본인 앱이 frontmost 일 때만 보임. 사용자가 다른 앱 보고 있으면 묻힘.
- ❌ `UNUserNotificationCenter` 의 `interruptionLevel = .critical` — critical 알림은 entitlement 필요 (`com.apple.developer.usernotifications.critical-alerts`), 음 ON + 화면 wake 시키지만 *full-screen 덮지 않음*. 의료/응급 앱용.
- ❌ `NSWindow.level = .floating` — 본인 앱 안에서만 floating. 다른 앱 위로 안 감.
- ❌ `screencapture` 후 그 위에 그리기 — 가능하지만 매번 capture + 새 윈도우 띄우는 비용. Just use `.screenSaver` level.
- ❌ Accessibility 우회로 menubar 가리기 — 시스템 정책 위반, 다음 macOS 에서 깨질 가능성.
- ❌ dim 을 1.0 까지 — `.black.opacity(0.55)` 정도까지만 (사용자 disorient).
- ❌ union frame + `.position(x:y:)` 좌표 산수 — Failure table 의 드리프트 케이스.

## Notes

핵심 옵션 의미:

| 옵션 | 의미 |
|---|---|
| `styleMask: .nonactivatingPanel` | 패널이 떠도 앱이 frontmost 안 됨 — 사용자가 다른 앱 작업 중이면 그 앱 그대로 |
| `styleMask: .borderless` + `.fullSizeContentView` | 타이틀바/테두리 없는 깨끗한 사각형 |
| `level = .screenSaver` | 메뉴바/Dock/full-screen 앱 위에 떠 — 최상위 |
| `.canJoinAllSpaces` | Mission Control 의 모든 Space 에 동시 표시 |
| `.stationary` | Space 전환 시에도 자기 위치 유지 |
| `.fullScreenAuxiliary` | 다른 앱이 full-screen 일 때도 함께 |
| `orderFrontRegardless()` | "내 앱이 frontmost 가 아니어도 띄워라" |

사용자 경험 권장사항:
- **Auto-dismiss timeout** (10–15초) — 사용자가 자리 비웠다 돌아왔을 때 trap 방지
- **dismiss 방법 3개** — tap, ESC, Enter (`.keyboardShortcut(.return, modifiers: [])` 등)
- **dim 배경** — `.black.opacity(0.55)` 정도
- **Accessibility** — `.accessibilityAddTraits(.isModal)` + descriptive label

Union 변형 (multi-monitor 환경 전체를 한 panel 로 덮고 싶을 때만):

```swift
// 모든 화면 union — multi-monitor 환경에서도 전체 덮음
let unionFrame = NSScreen.screens.reduce(NSScreen.main?.frame ?? .zero) { acc, s in
    acc.union(s.frame)
}
// panel contentRect / setFrame 에 unionFrame 사용
```

단, Failure table 의 "모니터 사이 갭" 함정 그대로 적용됨. 한 화면 고정의 trade-off: 다른 화면은 dim 안 됨. 보통 ok — 사용자 시선이 메인 화면에 있어서. 정말 모든 화면을 dim 해야 하면, 화면당 panel 1개씩 띄우는 게 좌표 산수보다 안전.

관련 skill:
- `[[swiftui-window-vs-windowgroup-menubarextra]]` — 일반 윈도우 띄우는 별개 패턴 (NSPanel 은 특수용)
- `[[swiftui-cross-platform-conditional-modifiers]]` — 이 패턴은 macOS only 라 `#if os(macOS)` 안에 두기
