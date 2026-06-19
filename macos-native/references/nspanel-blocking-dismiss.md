# NSPanel overlay impossible to dismiss accidentally — forced deliberate dismiss

macOS NSPanel overlay 가 "사용자가 무조건 봐야 한다" 인 케이스 (phase boundary alert, break reminder, focus session 끝, emergency confirmation 등) 일 때, default NSPanel + SwiftUI Button 패턴은 사용자가 *너무 쉽게* dismiss 함 — 백드롭 어디든 클릭하면 닫히고 Return / Escape / Space 키 하나로 닫힘. 사용자가 alert 를 *보지도 않고* 무시할 수 있음.

한 줄 fix (defense in depth) — (1) 백드롭 `Rectangle()` 에 `.onTapGesture` 안 붙임, (2) Button 에 `.keyboardShortcut(.return)` / `.keyboardShortcut(.escape)` 안 붙임, (3) NSPanel subclass 로 `canBecomeKey: false` + `canBecomeMain: false`, (4) `becomesKeyOnlyIfNeeded = true`. 네 layer 동시 적용.

> 이 shard 는 base overlay (NSPanel @ `.screenSaver` + all-Spaces collectionBehavior + union/single-screen frame) 위에 *dismiss 강도* 만 얹는다. base controller 가 아직 없으면 먼저 `references/nspanel-screensaver-overlay.md` 의 controller 패턴을 만들고, 여기서 그 panel 을 `HardenedPanel` 로 바꾸고 backdrop/button 을 아래처럼 수정한다.

## Trigger

- macOS app 의 attention-heavy modal / overlay 만들 때 (페이즈 boundary / 휴식 알림 / 강한 confirmation 용 NSPanel).
- 사용자 피드백 (그대로 매칭): "알림이 너무 쉽게 꺼진다", "정확히 버튼을 눌러야 닫히게", "키보드로 못 끄게".
- 코드에서 다음 안티패턴이 보일 때 — 의도는 "사용자가 *정신차리고* 액션 버튼을 눌러야 닫힘" 인데 default 구현:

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

이 구현에서 사용자가 dismiss 하는 방법: 백드롭 어디든 click → dismiss / Return 키 → dismiss / Escape 키 → dismiss / Space 키 (focused button 의 default activation) → dismiss / Cmd+W 같은 system shortcut → dismiss 가능. → 사용자가 alert 를 *눈으로 인지하지도 않고* 손가락 반사 / 키보드 반사로 닫음. 알림의 핵심 목적 (의식적 break / 행동 변화) 무력화.

## Steps

네 layer 를 **모두** 적용한다 (defense in depth — 한 layer 만 의존하면 다른 OS 버전 / SwiftUI 업데이트로 깨질 수 있음).

1. **Layer 1 — backdrop 에 tap gesture 안 붙임.** `.onTapGesture` 와 `.contentShape(Rectangle())` 둘 다 제거 (`.contentShape` 만 있어도 hit-test 영역 확장하는 의도가 있어 보임. 진짜 백드롭이 dim 만 해야 한다는 의도라면 `.contentShape` 도 필요 없음):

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

2. **Layer 2 — Button 에 keyboardShortcut 안 붙임.** `.keyboardShortcut(.return)` 와 `.keyboardShortcut(.escape)` 두 줄 다 제거. 추가로 `.keyboardShortcut(.defaultAction)` 류도 명시되어 있으면 제거:

```swift
Button("Got it", action: onDismiss)
    .buttonStyle(.borderedProminent)
    .controlSize(.large)
    // Intentionally NO .keyboardShortcut — must move cursor + click.
```

3. **Layer 3 — NSPanel 이 key window 가 못 되게 (가장 강력).** subclass 로 차단:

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

4. **Layer 4 — `panel.becomesKeyOnlyIfNeeded = true` 설정.** `canBecomeKey: false` 에 가려져 무의미해질 수 있지만, 두 가지 이유로 같이 설정: (a) Defense in depth — `canBecomeKey` override 가 다른 곳에서 실수로 풀려도 이 플래그가 마지막 방어선. (b) 의도 명시 — 코드 읽는 사람한테 "이 panel 은 key 가 되면 안 된다" 신호. 기본값은 `false` 인 경우가 흔함 (혹은 명시 안 함). 명시적 `true` 로 의도 보임.

5. 전체 패턴으로 조립:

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

## Expected result

전부 수동으로 확인:
- 백드롭 다양한 위치 click → 닫히지 않아야 함
- Return 키, Escape 키, Space 키 → 닫히지 않아야 함
- Cmd+W → 닫히지 않아야 함
- 진짜 버튼 click → 닫혀야 함

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| 백드롭 클릭으로 닫힘 | backdrop 에 `.onTapGesture` / `.contentShape(Rectangle())` 잔존 | Layer 1 — 둘 다 제거 |
| Return / Escape 로 닫힘 | Button 에 `.keyboardShortcut(.return)` / `.keyboardShortcut(.escape)` / `.defaultAction` 잔존 | Layer 2 — 전부 제거 |
| Space 로 닫힘 | NSPanel 이 key window → focused Button 이 Space / Return 받음 | Layer 3 — `canBecomeKey: false` + `canBecomeMain: false` subclass |
| Cmd+W / Cmd+. (cancel) / Cmd+Period 로 닫힘 | system-level shortcut 이 active window 에 dispatch | Layer 3 으로 key window 차단 |
| 한 layer 만 막았는데 여전히 뚫림 | dismiss path 가 세 layer 에 열려 있음: (1) SwiftUI 레벨 — backdrop tap gesture + Button keyboardShortcut, (2) AppKit 레벨 — NSPanel 이 default 로 key window 가 됨 → 키 입력이 panel content view 에 전달, (3) System 레벨 — Cmd+W 등 | 네 layer 동시 적용 |
| 다른 OS 버전 / SwiftUI 업데이트 후 다시 뚫림 | 단일 layer 의존 | Layer 4 포함 defense in depth 유지 |
| VoiceOver / 키보드 only 사용자가 dismiss 불가 | `.keyboardShortcut` 제거 + key window 차단의 의도된 trade-off | Notes 의 접근성 옵션 중 택 1 |

## Don't

- ❌ 일반 정보성 toast 에 이 패턴 적용 — `.thinMaterial` HUD 로 충분 (사용자 frustration)
- ❌ 흔히 뜨는 dialog 에 적용 — 표준 NSAlert 또는 SwiftUI .alert 사용
- ❌ 사용자가 *명시적으로 띄운* sheet / popover 에 적용 — 표준 dismiss 가능해야 함
- ❌ Layer 하나만 적용하고 끝내기 — 한 layer 만 의존하면 다른 OS 버전 / SwiftUI 업데이트로 깨질 수 있음
- ❌ `canBecomeKey: false` 있으니 Layer 4 생략 — override 가 실수로 풀릴 때의 마지막 방어선 + 의도 명시 역할

## Notes

- 적용 대상 — 이 패턴은 *사용자가 무조건 봐야 한다* 인 케이스 한정: 휴식 / break 알림 (사용자의 자기관리), 페이즈 종료 / 세션 끝 (의식적 stop), 위험한 액션 confirmation (delete-all, force-quit), 보안 prompt.
- 접근성 고려 — `.keyboardShortcut` 빼고 NSPanel 이 key 못 되면 **VoiceOver / 키보드 only 사용자가 dismiss 불가**. 진짜 a11y 가 필요한 앱이면: (1) 일반 키 입력은 차단하되 VoiceOver 만 통과시키는 별도 path (어렵고 모호), (2) 또는 a11y 사용자만을 위한 "Use Auto-dismiss" 옵션 — Settings 에 노출, (3) 또는 접근성 모드 감지해서 (`NSWorkspace.shared.isVoiceOverEnabled` 같은) keyboard 차단 완화. 이 트레이드오프 의식적으로 결정 — attention 우선 vs a11y 우선.
- 관련 shard: `references/nspanel-screensaver-overlay.md` — NSPanel screen-saver level 자체 만들기. 이 shard 는 그 위에 *dismiss 강도 조절* 만 다룸. / `[[swiftui-stroke-only-shape-hittest]]` — 반대 함정 — hit-test 영역이 *너무 좁아서* 클릭이 안 잡힘.
