---
name: macos-nspanel-screensaver-overlay
description: macOS 에서 모든 앱 위에 떠 모든 Space (다른 데스크탑, full-screen 앱 포함) 에서 보이는 일시적 alert/overlay 윈도우. UNUserNotification 으로는 부족해서 "지금 당장 사용자가 봐야 한다" 인 케이스. 트리거 — 사용자가 macOS 에서 "알림이 약해서 자꾸 놓친다", "화면 전체 덮는 alert 같은 게 필요하다", 페이즈 boundary / 세션 종료 / break 시간 등 강한 attention 필요할 때. 핵심 패턴 — `NSPanel(styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView])` + `level = .screenSaver` + `collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]` + 모든 NSScreen union frame 으로 set, `orderFrontRegardless()` 로 띄움.
---

# 모든 앱 위에 떠 모든 Space 에서 보이는 macOS overlay

## 언제

- 페이즈 boundary / break 시간 등 사용자가 *지금* 봐야 하는 알림
- 메뉴바 아이콘 / Notification Center 가 너무 조용해서 사용자가 자꾸 놓치는 경우
- 사용자 본인 표현 — "정신차리고 세션을 끝내던 하지"

UNUserNotificationCenter alert 는 시스템 알림 권한 + 알림 배너만 — full-screen 안 됨. modal NSAlert 는 self-app 윈도우 안에서만. **NSPanel @ .screenSaver** 가 정답.

## 핵심 패턴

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

        // 모든 화면 union — multi-monitor 환경에서도 전체 덮음
        let unionFrame = NSScreen.screens.reduce(NSScreen.main?.frame ?? .zero) { acc, s in
            acc.union(s.frame)
        }

        let panel = NSPanel(
            contentRect: unionFrame,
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
        panel.setFrame(unionFrame, display: true)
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

SwiftUI content 는 dim background + 가운데 박스로:

```swift
ZStack {
    Rectangle()
        .fill(.black.opacity(0.55))
        .ignoresSafeArea()

    VStack(spacing: 24) {
        Image(systemName: "figure.walk")
            .font(.system(size: 96))
        Text("Time to move")
            .font(.system(size: 52, weight: .bold, design: .rounded))
        Button("Got it", action: onDismiss)
            .keyboardShortcut(.return, modifiers: [])
            .keyboardShortcut(.escape, modifiers: [])
    }
    .padding(48)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 32))
}
.contentShape(Rectangle())
.onTapGesture { onDismiss() }
```

## 핵심 옵션 의미

| 옵션 | 의미 |
|---|---|
| `styleMask: .nonactivatingPanel` | 패널이 떠도 앱이 frontmost 안 됨 — 사용자가 다른 앱 작업 중이면 그 앱 그대로 |
| `styleMask: .borderless` + `.fullSizeContentView` | 타이틀바/테두리 없는 깨끗한 사각형 |
| `level = .screenSaver` | 메뉴바/Dock/full-screen 앱 위에 떠 — 최상위 |
| `.canJoinAllSpaces` | Mission Control 의 모든 Space 에 동시 표시 |
| `.stationary` | Space 전환 시에도 자기 위치 유지 |
| `.fullScreenAuxiliary` | 다른 앱이 full-screen 일 때도 함께 |
| `orderFrontRegardless()` | "내 앱이 frontmost 가 아니어도 띄워라" |

## 회피해야 할 잘못된 fix

- ❌ `NSAlert.beginSheetModal(for: window)` — sheet 는 본인 윈도우 안에서만 + 본인 앱이 frontmost 일 때만 보임. 사용자가 다른 앱 보고 있으면 묻힘.
- ❌ `UNUserNotificationCenter` 의 `interruptionLevel = .critical` — critical 알림은 entitlement 필요 (`com.apple.developer.usernotifications.critical-alerts`), 음 ON + 화면 wake 시키지만 *full-screen 덮지 않음*. 의료/응급 앱용.
- ❌ `NSWindow.level = .floating` — 본인 앱 안에서만 floating. 다른 앱 위로 안 감.
- ❌ `screencapture` 후 그 위에 그리기 — 가능하지만 매번 capture + 새 윈도우 띄우는 비용. Just use `.screenSaver` level.
- ❌ Accessibility 우회로 menubar 가리기 — 시스템 정책 위반, 다음 macOS 에서 깨질 가능성.

## 사용자 경험 권장사항

- **Auto-dismiss timeout** (10-15초) — 사용자가 자리 비웠다 돌아왔을 때 trap 방지
- **dismiss 방법 3개** — tap, ESC, Enter (`.keyboardShortcut(.return, modifiers: [])` 등)
- **dim 배경** — `.black.opacity(0.55)` 정도. 1.0 까지 가지 말기 (사용자 disorient)
- **Accessibility** — `.accessibilityAddTraits(.isModal)` + descriptive label

## 관련 skill

- `[[swiftui-window-vs-windowgroup-menubarextra]]` — 일반 윈도우 띄우는 별개 패턴 (NSPanel 은 특수용)
- `[[swiftui-cross-platform-conditional-modifiers]]` — 이 패턴은 macOS only 라 `#if os(macOS)` 안에 두기
