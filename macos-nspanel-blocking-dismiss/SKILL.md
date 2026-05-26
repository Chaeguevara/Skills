---
name: macos-nspanel-blocking-dismiss
description: macOS NSPanel overlay 가 "사용자가 무조건 봐야 한다" 인 케이스 (phase boundary alert, break reminder, focus session 끝, emergency confirmation 등) 일 때, default NSPanel + SwiftUI Button 패턴은 사용자가 *너무 쉽게* dismiss 함 — 백드롭 어디든 클릭하면 닫히고 Return / Escape / Space 키 하나로 닫힘. 사용자가 alert 를 *보지도 않고* 무시할 수 있음. 트리거 — macOS app 의 attention-heavy modal / overlay 만들 때, 사용자가 "알림이 너무 쉽게 꺼진다" / "정확히 버튼을 눌러야 닫히게" / "키보드로 못 끄게" 같은 피드백, 페이즈 종료 / break 알림 / 강한 confirmation 이 필요한 NSPanel 패턴. 한 줄 fix (defense in depth) — (1) 백드롭 `Rectangle()` 에 `.onTapGesture` 안 붙임, (2) Button 에 `.keyboardShortcut(.return)` / `.keyboardShortcut(.escape)` 안 붙임, (3) NSPanel subclass 로 `canBecomeKey: false` + `canBecomeMain: false` (키 이벤트가 panel 에 닿지 않음), (4) `becomesKeyOnlyIfNeeded = true`. 네 layer 동시 적용 — 한 layer 만 의존하면 다른 OS 버전 / SwiftUI 업데이트로 깨질 수 있음.
---

# macOS NSPanel overlay — 강제 deliberate dismiss

## 증상 / 안티패턴

페이즈 boundary / 휴식 알림 / 강한 confirmation 용 NSPanel overlay 를 SwiftUI 로 만듦. 의도는 "사용자가 *정신차리고* 액션 버튼을 눌러야 닫힘". 하지만 default 구현:

```swift
ZStack {
    Rectangle()
        .fill(.black.opacity(0.55))
        .contentShape(Rectangle())
        .onTapGesture { onDismiss() }      // ← 함정 #1

    VStack {
        Text("Time to stand up!")
        Button("Got it", action: onDismiss)
            .keyboardShortcut(.return, modifiers: [])    // ← 함정 #2
            .keyboardShortcut(.escape, modifiers: [])    // ← 함정 #2
    }
}
```

```swift
// NSPanel 인스턴스화
let panel = NSPanel(...)
panel.becomesKeyOnlyIfNeeded = false       // ← 함정 #3
```

사용자가 dismiss 하는 방법:
- 백드롭 어디든 click → dismiss
- Return 키 → dismiss
- Escape 키 → dismiss
- Space 키 (focused button 의 default activation) → dismiss
- Cmd+W 같은 system shortcut → dismiss 가능

→ 사용자가 alert 를 *눈으로 인지하지도 않고* 손가락 반사 / 키보드 반사로 닫음. 알림의 핵심 목적 (의식적 break / 행동 변화) 무력화.

## 진짜 원인

세 layer 에 dismiss path 가 열려 있음:

1. **SwiftUI 레벨** — backdrop view 의 tap gesture + Button 의 keyboardShortcut 들이 명시적으로 dismiss 트리거.
2. **AppKit 레벨** — NSPanel 이 default 로 key window 가 됨 → 키 입력이 panel content view 에 전달 → focused Button 이 Space / Return 받음.
3. **System 레벨** — Cmd+W, Cmd+. (cancel), Cmd+Period 등 system-level shortcut 이 active window 에 dispatch.

한 layer 만 막아도 다른 layer 가 뚫림. **Defense in depth** 필요.

## 네 layer fix

### Layer 1: backdrop 에 tap gesture 안 붙임

```swift
ZStack {
    // Backdrop is *only* a dim layer. No .onTapGesture, no .contentShape.
    Rectangle()
        .fill(.black.opacity(0.55))

    VStack {
        Button("Got it", action: onDismiss) { ... }
    }
}
```

`.contentShape(Rectangle())` 도 같이 빼야 함 — `.contentShape` 만 있어도 hit-test 영역 확장하는 의도가 있어 보임. 진짜 백드롭이 dim 만 해야 한다는 의도라면 `.contentShape` 도 필요 없음.

### Layer 2: Button 에 keyboardShortcut 안 붙임

```swift
Button("Got it", action: onDismiss)
    .buttonStyle(.borderedProminent)
    .controlSize(.large)
    // Intentionally NO .keyboardShortcut — must move cursor + click.
```

`.keyboardShortcut(.return)` 와 `.keyboardShortcut(.escape)` 두 줄 다 제거. 추가로 `.keyboardShortcut(.defaultAction)` 류도 명시되어 있으면 제거.

### Layer 3: NSPanel 이 key window 가 못 되게 (가장 강력)

```swift
private final class HardenedPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

let panel = HardenedPanel(
    contentRect: frame,
    styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
    ...
)
```

`canBecomeKey: false` 의 의미:
- panel 이 key window 가 될 수 없음 → 키 이벤트가 panel 에 전달 안 됨.
- 키 이벤트는 그 뒤의 main app window 로 감 → 사용자가 키 눌러도 alert 는 무반응.
- **mouse hit-test 는 key 상태와 무관** → 백드롭 / 버튼 click 은 그대로 동작.

이게 진짜 방어선. SwiftUI 의 `.keyboardShortcut` 을 SwiftUI 측에서 빼더라도 NSPanel 이 key 면 어떤 식으로든 키 이벤트 누출 가능성. NSPanel 레벨 차단이 *가장 확실*.

### Layer 4: becomesKeyOnlyIfNeeded = true

```swift
panel.becomesKeyOnlyIfNeeded = true
```

`canBecomeKey: false` 에 가려져 무의미해질 수 있지만, 두 가지 이유로 같이 설정:
- Defense in depth — `canBecomeKey` override 가 다른 곳에서 실수로 풀려도 이 플래그가 마지막 방어선.
- 의도 명시 — 코드 읽는 사람한테 "이 panel 은 key 가 되면 안 된다" 신호.

기본값은 `false` 인 경우가 흔함 (혹은 명시 안 함). 명시적 `true` 로 의도 보임.

## 전체 패턴

```swift
@MainActor
final class HardenedAlertController {
    static let shared = HardenedAlertController()
    private var panel: NSPanel?

    func present(onConfirm: @escaping () -> Void) {
        dismiss()

        let view = AlertView(onConfirm: { [weak self] in
            onConfirm()
            self?.dismiss()
        })

        let panel = HardenedPanel(
            contentRect: targetScreen.frame,
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.level = .screenSaver
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true   // ← Layer 4
        panel.isMovable = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.contentViewController = NSHostingController(rootView: view)
        panel.setFrame(targetScreen.frame, display: true)
        panel.orderFrontRegardless()

        self.panel = panel
    }

    func dismiss() {
        panel?.orderOut(nil)
        panel = nil
    }
}

// ← Layer 3: subclass
private final class HardenedPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

private struct AlertView: View {
    let onConfirm: () -> Void

    var body: some View {
        ZStack {
            // ← Layer 1: backdrop only dims, no tap
            Rectangle()
                .fill(.black.opacity(0.55))

            VStack(spacing: 28) {
                Text("Take a break!")
                    .font(.system(size: 52, weight: .bold))
                    .foregroundStyle(.white)

                // ← Layer 2: button has no .keyboardShortcut
                Button("Got it", action: onConfirm)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            }
            .padding(48)
            .background {
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(.regularMaterial)
            }
        }
        .ignoresSafeArea()
    }
}
```

## 언제 이게 *과도한가*

이 패턴은 *사용자가 무조건 봐야 한다* 인 케이스 한정:

- 휴식 / break 알림 (사용자의 자기관리)
- 페이즈 종료 / 세션 끝 (의식적 stop)
- 위험한 액션 confirmation (delete-all, force-quit)
- 보안 prompt

다음에는 *적용하지 말 것* (사용자 frustration):
- 일반 정보성 toast → `.thinMaterial` HUD 로 충분
- 흔히 뜨는 dialog → 표준 NSAlert 또는 SwiftUI .alert
- 사용자가 *명시적으로 띄운* sheet / popover → 표준 dismiss 가능해야 함

## 접근성 고려

`.keyboardShortcut` 빼고 NSPanel 이 key 못 되면 **VoiceOver / 키보드 only 사용자가 dismiss 불가**. 진짜 a11y 가 필요한 앱이면:

- 일반 키 입력은 차단하되 VoiceOver 만 통과시키는 별도 path (어렵고 모호)
- 또는 a11y 사용자만을 위한 "Use Auto-dismiss" 옵션 — Settings 에 노출
- 또는 접근성 모드 감지해서 (`NSWorkspace.shared.isVoiceOverEnabled` 같은) keyboard 차단 완화

이 트레이드오프 의식적으로 결정. attention 우선 vs a11y 우선.

## Verification

- 백드롭 다양한 위치 click → 닫히지 않아야 함
- Return 키, Escape 키, Space 키 → 닫히지 않아야 함
- Cmd+W → 닫히지 않아야 함
- 진짜 버튼 click → 닫혀야 함

## 관련 스킬

- `[[macos-nspanel-screensaver-overlay]]` — NSPanel screen-saver level 자체 만들기. 이 스킬은 그 위에 *dismiss 강도 조절* 만 다룸.
- `[[swiftui-stroke-only-shape-hittest]]` — 반대 함정 — hit-test 영역이 *너무 좁아서* 클릭이 안 잡힘.
