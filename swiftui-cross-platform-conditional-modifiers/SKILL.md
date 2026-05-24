---
name: swiftui-cross-platform-conditional-modifiers
description: SwiftUI 의 많은 modifier 가 특정 플랫폼에서 unavailable — 같은 view 파일을 iOS + macOS + watchOS 에서 공유 컴파일하면 한쪽이 깨진다. 트리거 — `App/Shared/Views/*.swift` 같은 multi-platform 공유 SwiftUI 파일 작성/수정 시, 빌드 에러 "X is unavailable in watchOS/macOS", "no member 'textInputAutocapitalization'", `popover` / `roundedBorder` / `navigationBarTitleDisplayMode` / `keyboardShortcut(Optional)` 관련 빌드 에러. 핵심 패턴 — 한 modifier 한 줄을 `#if os(iOS)` / `#if !os(watchOS)` 로 인라인 감싸기. 더 복잡한 경우 `ViewModifier` 로 추출해 platform-conditional 적용.
---

# 한 줄 modifier 만 platform-conditional — 파일 전체는 공유 유지

`App/Shared/Views/Foo.swift` 같은 multi-platform 공유 파일에서 한쪽 플랫폼에만 없는 modifier 가 빌드를 깨뜨리는 경우. 파일 전체를 분기하지 말고 *해당 한 줄만* conditional 로 감싼다.

## 자주 깨지는 modifier 별 패턴

| Modifier | 사용 가능한 플랫폼 | 패턴 |
|---|---|---|
| `.textInputAutocapitalization(.words)` | iOS only | `#if os(iOS)` |
| `.textFieldStyle(.roundedBorder)` | iOS / macOS only (not watchOS) | `#if !os(watchOS)` |
| `.navigationBarTitleDisplayMode(.inline)` | iOS only | `#if os(iOS)` |
| `.popover(item:...)` | iOS / macOS / iPadOS (not watchOS) | `#if !os(watchOS)` |
| `.menuBarExtraStyle(.window)` | macOS only | `#if os(macOS)` |
| `.windowResizability(...)` | macOS only | `#if os(macOS)` |
| `.defaultSize(width:height:)` | macOS / visionOS only | `#if os(macOS)` |
| `.keyboardShortcut(_:modifiers:)` (need non-Optional KeyEquivalent) | all platforms | ViewModifier wrap (아래) |
| `UIColor` / `NSColor` 사용처 | iOS / macOS 분기 | `PlatformColorShim` 패턴 |

## 패턴 1 — 한 줄 inline conditional

```swift
TextField("e.g. Work…", text: $label)
    #if os(iOS)
    .textInputAutocapitalization(.words)
    #endif

TextField("Note…", text: $noteDraft)
    #if !os(watchOS)
    .textFieldStyle(.roundedBorder)
    #endif
```

특징:
- modifier 가 view chain 의 중간이어도 OK — `#if/#endif` 가 modifier 위치에 들어감
- 가장 흔하고 가장 단순

## 패턴 2 — `ViewModifier` 추출 (조건이 더 복잡하거나 재사용)

`keyboardShortcut(_:modifiers:)` 가 non-Optional `KeyEquivalent` 를 요구해서 `Optional<KeyEquivalent>` 를 못 넘기는 케이스:

```swift
#if os(macOS)
private struct IndexedCommandShortcut: ViewModifier {
    let index: Int
    func body(content: Content) -> some View {
        if (0..<9).contains(index) {
            content.keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command)
        } else {
            content
        }
    }
}
#endif

// 사용
ForEach(tasks.enumerated().map(...)) { index, task in
    TileView(task)
        #if os(macOS)
        .modifier(IndexedCommandShortcut(index: index))
        #endif
}
```

## 패턴 3 — platform-specific 색/타입 변환 (별도 shim)

`UIColor` / `NSColor` 같은 framework 차이는 한 곳에서 흡수:

```swift
// PlatformShims.swift
#if os(iOS)
import UIKit
extension Color {
    init(_ ref: ColorRef) {
        switch ref {
        case .platformBackground: self = Color(UIColor.systemBackground)
        }
    }
}
#elseif os(macOS)
import AppKit
extension Color {
    init(_ ref: ColorRef) {
        switch ref {
        case .platformBackground: self = Color(NSColor.windowBackgroundColor)
        }
    }
}
#endif

enum ColorRef { case platformBackground }
```

view 코드에선 `Color(.platformBackground)` 만 쓰면 끝.

## 자주 깨지는 진단

```bash
# 한 번에 다 보기 — 각 플랫폼 빌드해서 unavailable 에러 모으기
for platform in macOS "iOS Simulator" "watchOS Simulator"; do
    echo "=== $platform ==="
    DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
        -project MyApp.xcodeproj \
        -scheme "MyApp-$(echo $platform | tr ' ' '-')" \
        -configuration Debug \
        -destination "generic/platform=$platform" \
        CODE_SIGNING_ALLOWED=NO build 2>&1 \
        | grep -E "error:.*unavailable|no member|cannot find"
done
```

## 회피해야 할 잘못된 fix

- ❌ 파일 전체를 `#if os(iOS)` 로 감싸기 — 컴파일은 통과해도 다른 플랫폼에서 view 자체가 사라져 missing type 에러 cascade
- ❌ `if #available(iOS 17.0, *)` 로 분기 — availability check 는 *런타임* OS 버전이지, 컴파일 타겟 플랫폼 (iOS vs macOS) 분기가 아님. 둘은 다른 차원.
- ❌ macOS / watchOS 용 별도 view 파일을 따로 만들기 — code duplication. 90% 동일한 view 를 두 번 유지하면 drift.
- ❌ Project.yml 에서 파일을 특정 타겟에서 exclude — exclude path 가 fragile, xcodegen regen 시 깨짐 위험

## 관련 skill

- `[[swiftui-list-selection-ios-optional]]` — iOS `List(selection:)` 가 Optional binding 만 받는 별개 케이스
- `[[swiftui-window-defaultsize]]` — `.defaultSize` 가 macOS-only 인 케이스
- `[[swiftui-menubarextra-no-timelineview]]` — macOS-only `MenuBarExtra` 의 특수 케이스
