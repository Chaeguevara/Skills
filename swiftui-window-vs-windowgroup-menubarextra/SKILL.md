---
name: swiftui-window-vs-windowgroup-menubarextra
description: SwiftUI `Window("...", id: "main")` scene 과 `MenuBarExtra` 를 같이 쓰면 state restoration 이 "윈도우 닫힘" 으로 복원돼서 재실행 시 메인 윈도우가 아예 안 뜬다. 트리거 — macOS 앱이 메뉴바 아이콘 + 메인 윈도우 둘 다 가질 때, 첫 실행엔 윈도우가 떴는데 빌드/재실행 후 윈도우가 안 뜰 때, "앱은 깔리는데 화면이 안 뜬다" 증상. 한 줄 fix — `Window(_, id:)` → `WindowGroup(_, id:)` 로 바꾸고 `CommandGroup(replacing: .newItem) {}` 로 File > New 차단. Cross-project — `MenuBarExtra` 포함 macOS SwiftUI 앱이면 어디서나.
---

# Window + MenuBarExtra 조합은 window restoration 때문에 깨진다

## 증상

```swift
@main
struct MyApp: App {
    var body: some Scene {
        Window("Main", id: "main") { ContentView() }   // ← 문제
        MenuBarExtra { ... } label: { ... }
    }
}
```

- 첫 실행에는 메인 윈도우가 정상적으로 뜸
- 윈도우 닫기 (⌘W) 또는 앱 종료
- 재실행 → 메인 윈도우 안 뜸, 메뉴바 아이콘만 보임
- `open -n /path/to/App.app` 으로 새 인스턴스를 띄워도 동일

## 원인

`Window` scene 은 *단일 instance singleton*. macOS 의 NSWindow state restoration 이 "최근에 닫힌 상태" 를 복원한다. `MenuBarExtra` 가 있으면 시스템은 "이미 UI surface (메뉴바) 가 있다" 고 판단 → `Window` scene 의 자동 open 을 억제 → 윈도우 미출현.

state restoration 데이터:
- sandboxed: `~/Library/Containers/<bundleId>/Data/Library/Preferences/<bundleId>.plist`
- non-sandboxed: `~/Library/Preferences/<bundleId>.plist`
- 키: `NSWindow Frame <sceneId>` + `NSSplitView Subview Frames ...`

## Fix

`Window` → `WindowGroup`. `WindowGroup` 은 launch 마다 항상 1개 윈도우를 자동으로 연다.

```swift
@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup("Main", id: "main") { ContentView() }   // ✅ 자동으로 launch 시 열림
            .defaultSize(width: 440, height: 640)
            .windowResizability(.contentMinSize)
            .commands {
                // WindowGroup 의 부작용 — File > New 메뉴가 자동으로 생긴다.
                // 단일 윈도우 컨셉이면 비활성화.
                CommandGroup(replacing: .newItem) {}
            }

        MenuBarExtra { ... } label: { ... }
    }
}
```

## 보조 — Dock 아이콘 재클릭 시 윈도우 다시 열기

`WindowGroup` 만으론 *런치 시* 윈도우가 열리지만, 사용자가 윈도우를 닫고 Dock 아이콘을 다시 클릭했을 때 (앱은 살아있는 상태) 처리 못함. `NSApplicationDelegate` 의 `applicationShouldHandleReopen` 으로 보강.

```swift
@main
struct MyApp: App {
    @NSApplicationDelegateAdaptor(MyAppDelegate.self) private var appDelegate
    // ...
}

@MainActor
final class MyAppDelegate: NSObject, NSApplicationDelegate {
    var openMainWindow: (() -> Void)?    // MacRootView.onAppear 에서 set

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            // 윈도우가 안 보이면 다시 열기
            if let window = NSApp.windows.first(where: { $0.canBecomeMain }) {
                window.makeKeyAndOrderFront(nil)
                NSApp.activate(ignoringOtherApps: true)
            } else {
                openMainWindow?()
            }
        }
        return true
    }
}

// MacRootView 안에서
struct MacRootView: View {
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        SomeContent()
            .onAppear {
                if let delegate = NSApp.delegate as? MyAppDelegate {
                    delegate.openMainWindow = { openWindow(id: "main") }
                }
            }
    }
}
```

## 후속 함정 — Open 버튼이 *중복* 윈도우 생성

`WindowGroup` 으로 옮긴 다음, MenuBarExtra 또는 다른 곳에서 "Open" 버튼을 만들 때 흔히 이렇게 씀:

```swift
Button("Open") {
    openWindow(id: "main")
    NSApp.activate(ignoringOtherApps: true)
}
```

증상: 메인 윈도우가 이미 떠 있는 상태에서 메뉴바 "Open" 누르면 *기존 창 옆에 똑같은 창이 하나 더* 뜸. 사용자 입장: "duplicate window 가 같은 위치에 겹쳐서 떴다."

원인: `Window(id:)` 는 single instance scene 이라 `openWindow` 가 기존 창 raise. `WindowGroup(id:)` 은 multiple-instance scene 이라 `openWindow` 가 *매번 새 인스턴스* 생성. 위에서 `Window` → `WindowGroup` 으로 옮긴 부작용.

### Fix — find-or-create 로직 재사용

AppDelegate 에 *이미* find-or-create 가 있다 (위 `applicationShouldHandleReopen` 코드). `private` 만 풀어서 menu bar 버튼에서 재사용:

```swift
@MainActor
final class MyAppDelegate: NSObject, NSApplicationDelegate {
    // `private` 안 붙임 — menu bar 버튼이 호출.
    func ensureMainWindowVisible() {
        if let window = NSApp.windows.first(where: { $0.canBecomeMain }) {
            if window.isMiniaturized { window.deminiaturize(nil) }
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        } else {
            openMainWindow?()    // SwiftUI 한테 새로 만들라고
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}

// menu bar 버튼
Button("Open") {
    if let delegate = NSApp.delegate as? MyAppDelegate {
        delegate.ensureMainWindowVisible()
    } else {
        openWindow(id: "main")   // fallback
        NSApp.activate(ignoringOtherApps: true)
    }
}
```

핵심:
- `openWindow(id:)` 호출 *전에* `NSApp.windows` 에서 main window 찾기.
- 있으면 `makeKeyAndOrderFront(nil)` — 그게 raise.
- 없을 때만 `openWindow` 호출.
- `isMiniaturized` 도 챙겨야 함 — Dock 에 minimize 된 상태면 `deminiaturize` 도 필요.

## 회피해야 할 잘못된 fix

- ❌ `Window` 유지하고 `applicationDidFinishLaunching` 에서 `openWindow(id: "main")` 호출 — `openWindow` 는 SwiftUI 환경에서만 동작. AppDelegate 시점엔 환경 미준비.
- ❌ `Window` 유지하고 `handlesExternalEvents(matching:)` 사용 — URL 스킴 등록까지 필요해서 over-engineering.
- ❌ Preferences plist 에서 `NSWindow Frame` 키 매번 지우는 launch script — 사용자의 윈도우 위치 설정도 매번 날아감.
- ❌ macOS 15+ 의 `.defaultLaunchBehavior(.presented)` 모디파이어 — macOS 14 deployment target 에선 못 씀.

## 관련 skill

- `[[swiftui-menubarextra-no-timelineview]]` — 같은 조합에서 발생하는 100% CPU 폭주
- `[[swiftui-window-offscreen-restore-fix]]` — 윈도우가 뜨긴 하는데 화면 밖에 있는 케이스
- `[[swiftui-window-defaultsize]]` — `WindowGroup` 이 0×0 으로 열리는 케이스
