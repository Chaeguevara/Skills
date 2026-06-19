---
name: swiftui-text-input
description: SwiftUI 의 text-input / form-binding 함정 네 가지를 증상별로 진단하고 맞는 fix shard 로 라우팅한다 — text-input & form-binding bugs. (1) macOS multi-line input 에서 Return 이 newline 대신 **commit** 으로 동작 ("엔터 안 먹는다" / "한 줄로 다 들어간다" / Return inserts no newline) → `TextField(axis:.vertical)` 대신 `#if os(macOS)` `TextEditor` 분기 (native NSTextView, Return = newline) + ZStack placeholder. (2) 짧은 단일 값 (vision / 한 줄 라벨 / 짧은 메모) 캡처 — sheet/popover vs inline TextField 의 UX/architecture 결정 ("창 띄우지 말고 거기다 써" / inline vs a sheet) → inline `TextField` + `@FocusState` capsule 패턴 (`.onTapGesture` focus forward + `.submitLabel(.done)` + `.onSubmit`). (3) Swift type-checker timeout — "The compiler is unable to type-check this expression in reasonable time" + 무관한 "Cannot find type 'X' in scope" 도미노가 closure-`Binding(get:set:)` 를 `.fileExporter`/`.sheet`/Form modifier chain 안에 직접 넘겨서 발생 → closure-Binding 버리고 plain `@State` Bool flag + non-Optional document state 로 hoist. (4) `List(selection:)` 가 iOS 에서 아무 동작 안 함 / `'init(_:selection:rowContent:)' is unavailable in iOS` → iOS single-select 는 `Binding<Element?>` (Optional) 필수, `@State var sel: T? = .x` + `sel ?? .x` 폴백. 트리거 — TextField, TextEditor, FocusState, `Binding(get:set:)`, "Cannot find type", List(selection:), "엔터 안 먹는다", "줄바꿈 안 된다", "창 띄우지 말고", "unable to type-check this expression", "unavailable in iOS".
argument-hint: [symptom or .swift file]
allowed-tools: Read, Glob, Grep, Bash, Edit
---

# swiftui-text-input — text-input & form-binding bugs

SwiftUI 의 텍스트 입력 / 폼 바인딩에서 자주 터지는 네 가지 증상 (macOS Return-commit, inline-vs-sheet 결정, Form closure-Binding type-check timeout, iOS List Optional selection) 을 구분해 맞는 fix shard 로 라우팅한다. **추측 전에 `assets/text_input_lint.sh <path>` 로 Swift 소스에서 네 함정의 흔적부터 grep 한다.**

## Trigger

다음 중 하나라도 매치하면 적용 (EN + KO):

- macOS multi-line input 에서 Return 이 줄바꿈 대신 commit. "엔터를 눌러도 줄바꿈이 안 돼요" / "한 줄로 다 들어가요" / "Mac 만 다르게 동작" / Return inserts no newline. 코드에 `TextField(_:text:axis:.vertical)`.
- 짧은 단일 값 (vision statement / 한 줄 라벨 / 짧은 이름 / 한 줄 메모) 캡처에 sheet/popover 띄울지 inline TextField 로 끝낼지 결정. "창 띄우지 말고 그냥 거기다 써" / "그 위에 쓰면 될 거 같은데" / "한 surface 에서 끝내자" / inline TextField vs a sheet. `@FocusState` capsule 패턴.
- "The compiler is unable to type-check this expression in reasonable time" + 같은 파일 곳곳에 무관한 "Cannot find type 'X' in scope" 도미노. `Binding(get: { x != nil }, set: { ... })` closure 를 `.fileExporter` / `.sheet(item:)` / `.alert` / Form modifier chain 에 직접 넘김. iOS / macOS / watchOS 세 타겟 동시에 같은 줄.
- `List(selection: $something)` 이 iOS 에서 아무 동작 안 함. 빌드 에러 `'init(_:selection:rowContent:)' is unavailable in iOS`. `NavigationSplitView` sidebar. macOS 코드를 iPad 로 복붙. `@State var selected: Section = .x` (non-Optional).

## Diagnose first

고치기 전에 **추측하지 말고 grep** 한다. Swift 소스에서 네 함정의 likely instance 를 한 번에 본다:

```bash
assets/text_input_lint.sh <path-to-swift-file-or-dir>
# 예: assets/text_input_lint.sh App/Shared/Views
```

heuristic linter (false positive OK) — 출력하는 것:

1. **multi-line `TextField(... axis:` / `TextEditor`** → macOS Return-commit 위험 (`texteditor-vs-textfield`).
2. **closure-`Binding(get:set:)` 가 `.sheet` / `.alert` / `.fileExporter` / Form modifier 근처** → type-check timeout 위험 (`form-binding-typecheck`).
3. **`List(selection: $x)` 에서 `x` 가 non-Optional 선언** → iOS selection 위험 (`list-selection-optional`).
4. **`.sheet` / `.popover` 의 컨텐츠가 single `TextField` 뿐** → inline 패턴 권장 (`inline-vs-sheet`).

## Route

| Symptom (discriminator) | Fix | Shard |
|---|---|---|
| macOS multi-line input 에서 Return = commit (줄바꿈 안 됨). iOS 는 정상. `TextField(_:text:axis:.vertical)` | `#if os(macOS)` → `TextEditor` (native NSTextView, Return = newline) + `ZStack` placeholder + `.overlay` border; iOS 는 `TextField(axis:.vertical)` + `lineLimit` 유지 | `references/texteditor-vs-textfield.md` |
| 짧은 단일 값을 sheet/popover vs 그 자리 inline 으로 캡처할지 결정. "창 띄우지 말고 거기다 써" | inline `TextField` + `@FocusState` capsule (`.contentShape` + `.onTapGesture { focused = true }` + `.submitLabel(.done)` + `.onSubmit { focused = false }` + focus 따라 border opacity 변화) | `references/inline-vs-sheet.md` |
| "unable to type-check this expression in reasonable time" + 무관한 "Cannot find type" 도미노. closure-`Binding(get:set:)` 를 `.fileExporter`/`.sheet`/Form chain 에 직접 | closure-Binding 버리고 plain `@State Bool` flag + non-Optional (sentinel) document state 로 hoist; 더 길면 body 를 `@ViewBuilder` section 으로 분리, 또는 `ShareLink`+`Transferable` | `references/form-binding-typecheck.md` |
| `List(selection:)` 이 iOS 에서 무동작 / `'init(_:selection:rowContent:)' is unavailable in iOS` | selection state 를 `@State var sel: T? = .x` (Optional) 로 + 읽는 곳마다 `sel ?? .x` 폴백; macOS/iPad 공유 view 도 Optional 로 통일 (분기 안 함) | `references/list-selection-optional.md` |

## Notes

- 증상들은 자주 **연쇄**한다: inline `axis:.vertical` (`inline-vs-sheet`) 을 쓰면 macOS Return-commit (`texteditor-vs-textfield`) 으로 넘어가고, `.fileExporter` 두 개 stack (`form-binding-typecheck`) 은 export UI 를 다듬다 나온다. 한 fix 적용 후 `assets/text_input_lint.sh` 로 재측정한다.
- 핵심 구분: (1)=macOS multi-line Return 동작, (2)=UX/architecture 결정 (sheet 여부), (3)=*컴파일 에러* (type-checker timeout + "Cannot find type" 도미노 — 첫 에러부터 풀기), (4)=*빌드 에러* (iOS List selection 시그니처). (3) 의 "Cannot find type" 은 증상이지 원인 아님 — import 의심은 시간 낭비.
- 4 shards: `references/texteditor-vs-textfield.md`, `references/inline-vs-sheet.md`, `references/form-binding-typecheck.md`, `references/list-selection-optional.md`. 각 shard 는 self-contained — 해당 fix 의 steps + code + failure table + notes 전체를 담는다.
- `inline-vs-sheet` 의 sheet-가-맞는-케이스 (multi-line note / 여러 필드 form / 모달 결정 / reference content) 판단 기준: "값 하나 적고 끝나나?" Yes → inline, No → sheet.
