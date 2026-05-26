---
name: swiftui-texteditor-vs-textfield-macos
description: SwiftUI `TextField(text:axis:.vertical)` 는 macOS 에서 Return 키가 **commit** 으로 동작 (= 줄바꿈 안 됨). 사용자가 Enter 눌러도 새 줄 안 생겨서 "엔터 안 먹는다" 컴플레인. iOS / iPadOS 에서는 자동 줄바꿈 / wrap 됨 (Done 버튼 dismiss). 트리거 — 노트 / 메모 / multi-line input 을 cross-platform SwiftUI 로 구현, 사용자가 "엔터 안 먹는다" / "줄바꿈 안 된다" / "한 줄로 다 들어간다" 라고 보고할 때, macOS 빌드만 다른 키 입력 동작 보일 때. 한 줄 fix — `#if os(macOS)` `TextEditor` 분기 (native AppKit NSTextView, Return = newline) + placeholder 가 없으므로 `ZStack(alignment: .topLeading) { Text(hint).allowsHitTesting(false) when empty; TextEditor }`. iOS 는 기존 TextField(axis:.vertical) + lineLimit 유지.
---

# `TextEditor` vs `TextField(axis:.vertical)` — macOS Return 함정

## 증상

iOS / iPad 에선 자연스러운 노트 input 이 macOS 에선 Return 을 눌러도 줄바꿈 없음. 사용자 보고:
- "엔터를 눌러도 줄바꿈이 안 돼요"
- "한 줄로 다 들어가요"
- "Mac 만 다르게 동작"

코드:
```swift
TextField("Note", text: $note, axis: .vertical)
    .lineLimit(3...8)
```

이 패턴은 **iOS 16+ / macOS 13+** 같은 API 지만 *동작이 다름*:
- **iOS**: 컨텐츠가 늘어나면 자동 wrap, Return 도 새 줄. (Done 버튼은 dismiss)
- **macOS**: Return = **commit** (focus 떨어짐). vertical layout 안 일정. 사용자가 명시적 줄바꿈 못 함.

## 원인

macOS 의 `TextField` 는 native NSTextField wrapping. NSTextField 는 본질적으로 single-line — Return 은 action send. SwiftUI 가 `axis: .vertical` 를 일부 흉내 내지만 multi-line input 기능은 NSTextView 가 해야 함.

## Fix

### Platform branch with TextEditor on macOS

```swift
struct SessionNotesPanel: View {
    @Binding var draft: String
    let hint: LocalizedStringKey
    @FocusState private var isFocused: Bool

    var body: some View {
        editor
    }

    @ViewBuilder
    private var editor: some View {
        #if os(macOS)
        // Native NSTextView semantics — Return = newline.
        // No built-in placeholder, so overlay hint when empty.
        ZStack(alignment: .topLeading) {
            if draft.isEmpty {
                Text(hint)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 10)
                    .allowsHitTesting(false)
            }
            TextEditor(text: $draft)
                .font(.body)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 4)
                .padding(.vertical, 6)
                .focused($isFocused)
        }
        .frame(minHeight: 140, idealHeight: 200, maxHeight: .infinity)
        .background(Color(.controlBackgroundColor))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.25))
        )
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        #else
        TextField(hint, text: $draft, axis: .vertical)
            .textFieldStyle(.roundedBorder)
            .lineLimit(3...8)
            .focused($isFocused)
            #if os(iOS)
            .toolbar {
                // axis:.vertical TextField on iOS doesn't get Return-to-submit;
                // give an explicit Done.
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        isFocused = false
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil, from: nil, for: nil)
                    }
                }
            }
            #endif
        #endif
    }
}
```

## TextEditor 함정 정리

`TextEditor` 가 native하긴 하지만 `TextField` 와 다른 점들:

1. **Placeholder 없음** → `ZStack { Text(hint).allowsHitTesting(false) when empty; TextEditor }`.
2. **자체 background 가 시스템 색** → `.scrollContentBackground(.hidden)` + `.background(Color(...))` 로 우회.
3. **`.textFieldStyle()` 안 먹음** → `.overlay { RoundedRectangle().strokeBorder(...) }` + `.clipShape(...)` 로 직접 borders.
4. **`.lineLimit` 안 먹음** (자체 스크롤) → `.frame(minHeight:idealHeight:maxHeight:)` 로 적절 사이즈.

## 결정 트리

| 요구사항 | 선택 |
|---|---|
| 한 줄 입력 (search box, name 등) | `TextField` 둘 다 OK |
| Multi-line + 사용자가 명시적 줄바꿈 원함 | macOS `TextEditor` / iOS `TextField(axis:.vertical)` |
| Multi-line + auto-wrap 만 (줄바꿈 불필요) | `TextField(axis:.vertical)` 둘 다 OK |
| Cross-platform 노트 / memo / 긴 텍스트 | 본 스킬의 분기 패턴 |

## 관련

- `swiftui-cross-platform-conditional-modifiers` — `#if os(X)` 분기 패턴 일반론
