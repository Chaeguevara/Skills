---
name: swiftui-list-selection-ios-optional
description: SwiftUI `List(items, selection: $state) { ... }` 의 single-selection 시그니처는 iOS / iPadOS 에선 `Binding<Element?>` (Optional) 만 받는다. `Binding<Element>` (non-Optional) 은 macOS-only. 트리거 — iPad / iOS `NavigationSplitView` sidebar 에 `List(_:selection:rowContent:)` 쓸 때, 빌드 에러 "init(_:selection:rowContent:) is unavailable in iOS", macOS 코드를 iPad 로 복붙했을 때, `@State var selected: Section = .timer` 패턴 보일 때. 한 줄 fix — `@State var selected: Section? = .timer` (Optional 로) 바꾸고 사용처에선 `selected ?? .timer` 폴백.
---

# iOS `List(_:selection:rowContent:)` 는 Optional binding 필수

## Trigger

- 빌드 에러 (verbatim): `error: 'init(_:selection:rowContent:)' is unavailable in iOS`
- iPad / iOS `NavigationSplitView` sidebar 에 `List(_:selection:rowContent:)` 쓸 때
- macOS 코드를 iPad 로 복붙했을 때
- `@State var selected: Section = .timer` (non-Optional) 패턴이 보일 때:

```swift
struct iPadLayout: View {
    @State private var selectedSection: Section = .timer    // ❌

    var body: some View {
        NavigationSplitView {
            List(Section.allCases, selection: $selectedSection) { section in
                Label(section.rawValue, systemImage: section.symbol)
                    .tag(section)
            }
        } detail: {
            switch selectedSection { ... }
        }
    }
}
```

## Steps

1. selection state 를 Optional 로 변경: `@State private var selectedSection: Section? = .timer`
2. 읽는 사용처마다 `?? .timer` 폴백 적용:

```swift
struct iPadLayout: View {
    // iOS 의 `List(_:selection:)` single-select 는 `Binding<Element?>` 만 받음.
    // 비-옵셔널은 macOS 전용. Optional 로 선언하고 읽을 때 fallback.
    @State private var selectedSection: Section? = .timer    // ✅

    var body: some View {
        NavigationSplitView {
            List(Section.allCases, selection: $selectedSection) { section in
                Label(section.rawValue, systemImage: section.symbol)
                    .tag(section)
            }
        } detail: {
            switch selectedSection ?? .timer {    // ✅ fallback
                ...
            }
        }
    }
}
```

3. 같은 view 를 macOS / iPad 둘 다에서 쓴다면 Optional 로 통일 (macOS 도 Optional 받음). 분기 코드는 만들지 않는다.

## Expected result

- iOS / iPadOS 빌드 통과 — `'init(_:selection:rowContent:)' is unavailable in iOS` 에러 소멸
- macOS 빌드도 같은 코드로 통과 (Optional 시그니처는 양쪽 다 지원)

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| `'init(_:selection:rowContent:)' is unavailable in iOS` | iOS / iPadOS / visionOS 의 single-select 는 `Binding<Element?>` 만 (또는 multi-select 용 `Binding<Set<Element>>`) — non-Optional 은 macOS-only | step 1~2 |
| iOS / iPad 에서 selection 이 갑자기 nil | `NavigationSplitView(columnVisibility:sidebar:detail:)` 는 iOS / iPad 에서 sidebar 가 자동으로 숨겨질 수 있어 selection 이 nil 이 되는 순간이 있음 | Optional 로 두고 `nil` 케이스 명시적으로 처리 (`?? .timer` 폴백) 하는 게 정직 |

## Don't

- ❌ `List { ForEach(...) { ... } }` 로 통째로 풀어쓰기 — selection 자체가 없어짐
- ❌ `#if os(iOS)` 로 두 버전 분기 — Optional 로 통일하는 게 깔끔
- ❌ `@State private var selectedSection: Section! = .timer` — 강제 unwrap 으로 crash 위험. Optional + fallback 가 정직.
- ❌ `selectedSection = newValue ?? .timer` 식 setter intercept — Optional 의미 자체를 부정

## Notes

- 시그니처 표:

| 플랫폼 | 사용 가능한 시그니처 |
|---|---|
| macOS | `Binding<Element?>` 또는 `Binding<Element>` 둘 다 |
| iOS / iPadOS / visionOS | `Binding<Element?>` 만 (또는 multi-select 용 `Binding<Set<Element>>`) |

- 이유: macOS 의 List sidebar 는 전통적으로 "1개 항상 선택" 패턴이라 non-Optional 도 지원. iOS 는 "선택 해제 가능" 이 기본이라 Optional 만 지원.
- 관련 skill: `[[swiftui-window-vs-windowgroup-menubarextra]]` — macOS / iPad 같은 sidebar 패턴을 다른 scene type 으로 다룰 때 발생하는 별개 이슈
