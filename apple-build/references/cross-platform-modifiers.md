# 한 줄 modifier 만 platform-conditional — 파일 전체는 공유 유지

SwiftUI 의 많은 modifier 가 특정 플랫폼에서 unavailable — 같은 view 파일을 iOS + macOS + watchOS 에서 공유 컴파일하면 한쪽이 깨진다. 핵심 패턴 — 한 modifier 한 줄을 `#if os(iOS)` / `#if !os(watchOS)` 로 인라인 감싸기. 더 복잡한 경우 `ViewModifier` 로 추출해 platform-conditional 적용.

## Trigger

- `App/Shared/Views/*.swift` 같은 multi-platform 공유 SwiftUI 파일 작성/수정 시
- 빌드 에러: `error: 'X' is unavailable in watchOS` / `is unavailable in macOS`
- 빌드 에러: `no member 'textInputAutocapitalization'`
- `popover` / `roundedBorder` / `navigationBarTitleDisplayMode` / `keyboardShortcut(Optional)` 관련 빌드 에러

## Steps

1. 깨진 modifier 를 아래 표에서 찾아 패턴 결정:

| Modifier | 사용 가능한 플랫폼 | 패턴 |
|---|---|---|
| `.textInputAutocapitalization(.words)` | iOS only | `#if os(iOS)` |
| `.textFieldStyle(.roundedBorder)` | iOS / macOS only (not watchOS) | `#if !os(watchOS)` |
| `.navigationBarTitleDisplayMode(.inline)` | iOS only | `#if os(iOS)` |
| `.popover(item:...)` | iOS / macOS / iPadOS (not watchOS) | `#if !os(watchOS)` |
| `.menuBarExtraStyle(.window)` | macOS only | `#if os(macOS)` |
| `.windowResizability(...)` | macOS only | `#if os(macOS)` |
| `.defaultSize(width:height:)` | macOS / visionOS only | `#if os(macOS)` |
| `.keyboardShortcut(_:modifiers:)` (need non-Optional KeyEquivalent) | all platforms | ViewModifier wrap (step 3) |
| `UIColor` / `NSColor` 사용처 | iOS / macOS 분기 | `PlatformColorShim` 패턴 (step 4) |

2. **패턴 1 — 한 줄 inline conditional.** modifier 가 표의 단순 `#if` 케이스면 *해당 한 줄만* 감싼다. 파일 전체 분기 금지. modifier 가 view chain 의 중간이어도 OK — `#if/#endif` 가 modifier 위치에 들어감. 가장 흔하고 가장 단순.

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

3. **패턴 2 — `ViewModifier` 추출.** 조건: modifier 가 non-Optional 인자를 요구하거나 (예: `keyboardShortcut(_:modifiers:)` 가 non-Optional `KeyEquivalent` 를 요구해서 `Optional<KeyEquivalent>` 를 못 넘기는 케이스), 같은 conditional 을 2곳 이상에서 재사용할 때.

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

4. **패턴 3 — platform-specific 색/타입 shim.** `UIColor` / `NSColor` 같은 framework 차이는 한 파일에서 흡수:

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

5. 세 플랫폼 모두 빌드해서 unavailable 에러를 한 번에 모은다:

```bash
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

## Expected result

- step 5 의 grep 출력이 세 플랫폼 모두 빈 줄 (unavailable / no member / cannot find 에러 0건)
- 파일은 여전히 모든 타겟에서 공유 컴파일됨 — 타겟별 exclude 없음

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| `'X' is unavailable in watchOS/macOS` | modifier 가 해당 플랫폼에 없음 | step 1 표대로 한 줄 `#if` 감싸기 |
| `no member 'textInputAutocapitalization'` | iOS-only modifier 를 다른 플랫폼에서 컴파일 | `#if os(iOS)` 감싸기 |
| 다른 플랫폼에서 missing type 에러 cascade | 파일 전체를 `#if os(iOS)` 로 감싸서 view 자체가 사라짐 | 파일 분기 풀고 한 줄만 감싸기 |
| `keyboardShortcut` 에 Optional 못 넘김 | non-Optional `KeyEquivalent` 요구 | step 3 ViewModifier wrap |
| `UIColor` / `NSColor` cannot find | UIKit/AppKit framework 차이 | step 4 PlatformShims |
| watchOS 에서 modifier 에러가 *cluster* (단발 아님), 그 view 를 watch 가 기능적으로 안 씀 | per-line 가드는 두더지 잡기 | target-level exclude (`[[watchos-exclude-views.md]]`) |

## Don't

- ❌ 파일 전체를 `#if os(iOS)` 로 감싸기 — 컴파일은 통과해도 다른 플랫폼에서 view 자체가 사라져 missing type 에러 cascade
- ❌ `if #available(iOS 17.0, *)` 로 분기 — availability check 는 *런타임* OS 버전이지, 컴파일 타겟 플랫폼 (iOS vs macOS) 분기가 아님. 둘은 다른 차원.
- ❌ macOS / watchOS 용 별도 view 파일을 따로 만들기 — code duplication. 90% 동일한 view 를 두 번 유지하면 drift.
- ❌ Project.yml 에서 파일을 특정 타겟에서 exclude — exclude path 가 fragile, xcodegen regen 시 깨짐 위험. (단, watchOS 가 그 view 를 *기능적으로 안 쓰는* cluster 라면 exclude 가 정답 — `[[watchos-exclude-views.md]]`.)

## Notes

관련 skill:
- `[[../swiftui-text-input/references/list-selection-optional.md]]` — iOS `List(selection:)` 가 Optional binding 만 받는 별개 케이스
- `[[../swiftui-macos-window/references/defaultsize.md]]` — `.defaultSize` 가 macOS-only 인 케이스
- `[[../swiftui-macos-window/references/menubarextra-timelineview.md]]` — macOS-only `MenuBarExtra` 의 특수 케이스
- `[[watchos-exclude-views.md]]` — 같은 에러가 cluster 로 나고 view 가 watchOS 에서 안 쓰일 때의 대안 (target-level exclude)
