---
name: swiftui-form-binding-closure-typecheck-timeout
description: SwiftUI `Form` 안에 `.fileExporter` / `.alert` 등의 modifier 를 chained 로 여러 개 걸고 그 isPresented 에 `Binding(get:set:)` closure 를 직접 넘기면 Swift type-checker 가 timeout 으로 bail out — "The compiler is unable to type-check this expression in reasonable time" 에러 + *전혀 무관한* "Cannot find type 'X'" 에러가 같은 파일 곳곳에 도미노로 뜬다. SourceKit 가 type 해결을 포기하면서 import 된 type 들까지 못 찾는다고 거짓말. 트리거 — Form / VStack body 안에서 `Binding(get: { state != nil }, set: { ... })` closure 패턴 + `.fileExporter` / `.sheet(item:)` 여러 개 stack 했을 때, "compiler is unable to type-check this expression in reasonable time" 에러 + 같은 파일 안 `@State` 선언이 갑자기 "Cannot find type" 으로 빨갛게 뜰 때, 한 타겟이 아니라 Cadence-iOS / Cadence-macOS / Cadence-watchOS 셋 다 동시에 같은 에러 났을 때. 한 줄 fix — closure-Binding 버리고 plain `@State Bool` flag + non-Optional document state 로. 또는 body 를 `@ViewBuilder` 로 section 마다 쪼개기.
---

# SwiftUI Form + closure-Binding type-check timeout

## Trigger

빌드 에러 (verbatim):

```
✘ The compiler is unable to type-check this expression in reasonable time;
  try breaking up the expression into distinct sub-expressions
✘ Cannot find type 'JSONExportDocument' in scope
✘ Cannot find 'JSONExportDocument' in scope
```

- 같은 파일에 그 type 이 명시적으로 import 되어 있고 다른 파일에서 잘 쓰이는데도 "Cannot find type" 라고 우김
- 한 타겟이 아니라 iOS / macOS / watchOS 빌드 셋 다 같은 줄 번호에서 동시에 터짐
- Form / VStack body 안에 `Binding(get: { state != nil }, set: { ... })` closure 패턴 + `.fileExporter` / `.sheet(item:)` 여러 개 stack

## Steps

1. **원인 확인** — 에러 목록에서 "unable to type-check this expression in reasonable time" 이 있는지 본다. 있으면 "Cannot find type" 은 전부 *증상*. 진짜 빨간 줄은 첫 줄의 "unable to type-check". 그 type 의 import / 정의는 건드리지 않는다.

2. **closure-Binding 제거** — `Binding(get:set:)` 를 plain `@State Bool` flag + sentinel non-Optional doc 으로 교체:

**Before (터짐):**
```swift
@State private var historyExportDoc: JSONExportDocument?
@State private var crazyExportDoc: JSONExportDocument?

// body
.fileExporter(
    isPresented: Binding(
        get: { historyExportDoc != nil },
        set: { if !$0 { historyExportDoc = nil } }
    ),
    document: historyExportDoc,
    ...
)
.fileExporter(
    isPresented: Binding(
        get: { crazyExportDoc != nil },
        set: { if !$0 { crazyExportDoc = nil } }
    ),
    document: crazyExportDoc,
    ...
)
```

**After (통과):**
```swift
@State private var historyExportPresented: Bool = false
@State private var crazyExportPresented: Bool = false
@State private var historyExportDoc = JSONExportDocument(data: Data())   // sentinel
@State private var crazyExportDoc = JSONExportDocument(data: Data())

// body
.fileExporter(
    isPresented: $historyExportPresented,
    document: historyExportDoc,    // ← plain non-Optional
    ...
)
.fileExporter(
    isPresented: $crazyExportPresented,
    document: crazyExportDoc,
    ...
)

// trigger
private func prepareHistoryExport() {
    historyExportDoc = JSONExportDocument(data: try! encode())
    historyExportPresented = true
}
```

3. **세 타겟 모두 재빌드** — "unable to type-check" 가 사라지면 "Cannot find type" 도미노도 같이 사라지는지 확인.

4. **재발 방지 (modifier chain 이 더 길어지면 step 2 후에도 또 터질 수 있음)** — Form body 를 section 마다 `@ViewBuilder` computed property 로 쪼갠다. SwiftUI type-checker 가 section 별로 독립적으로 풀이 → expression complexity 안 폭발:

```swift
var body: some View {
    Form {
        setupSection
        presetSection
        durationSection
        cycleFlowSection      // ← 각 section 이 자기 type-check 단위
        notificationSection
        dataSection
        aboutSection
    }
    .formStyle(.grouped)
    .onAppear { load() }
    // ... 다른 modifiers
}

@ViewBuilder private var dataSection: some View {
    Section("Your Data") { ... }
}
```

5. **가장 강력한 fix (선택)** — `.fileExporter` 자체가 `FileDocument` generic 이 복잡. `ShareLink(item: SomeTransferable)` + `Transferable` payload 가 훨씬 가벼움:

```swift
struct MyExport: Transferable {
    let data: Data
    let filename: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }
            .suggestedFileName { $0.filename }
    }
}

// body
ShareLink(
    item: MyExport(data: encode(), filename: "thing.json"),
    preview: SharePreview("Title", image: Image(systemName: "doc"))
) { Label("Export", systemImage: "square.and.arrow.up") }
```

단 — **macOS 에선 ShareLink 가 native Save 다이얼로그 안 띄움**. `#if os(macOS)` 에선 NSSavePanel 로 split. → `[[swiftui-fileexporter-native-save]]` 참고.

## Expected result

- iOS / macOS / watchOS 세 타겟 모두 빌드 통과
- "unable to type-check" 에러 0건, 같은 파일의 "Cannot find type" 에러도 전부 함께 소멸 (별도 수정 없이)

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| import 멀쩡한 type 이 "Cannot find type" | type-checker 가 expression timeout 후 *나머지 file 의 type 해결* 도 던져버리고 거짓 reporting | 첫 번째 에러 ("unable to type-check") 를 먼저 풀기 — import / 정의 의심은 시간 낭비 |
| 에러 line 번호가 `@State` 선언 줄을 가리킴 | 에러가 modifier chain 의 첫 줄로 잡혀서 헷갈림 | 실제 원인은 body 안 modifier chain — 거기서 closure-Binding 찾기 |
| force-unwrap 으로 일시적으로 풀린 듯 보이다 재발 | IDE 가 Optional 처리 피하려 force-unwrap 제안 — 같은 timeout 재발 | step 2 의 `@State Bool` + sentinel 패턴 |
| `xcodegen generate` 해도 그대로 | pbxproj file membership 문제가 아니라 *Swift type-checker* 의 timeout 문제 | step 2 / step 4 |
| step 2 후에도 chain 길어지자 재발 | expression complexity 가 다시 budget 초과 | step 4 `@ViewBuilder` section 분리, 또는 step 5 ShareLink |
| macOS 에서 ShareLink 가 Save 다이얼로그 안 띄움 | macOS ShareLink 한계 | `#if os(macOS)` NSSavePanel split → `[[swiftui-fileexporter-native-save]]` |

## Don't

- ❌ "Cannot find type" 에러 보고 그 type 의 import / 정의를 의심 — 시간 낭비. 첫 에러부터.
- ❌ `xcodegen generate` 재실행 — file membership 문제 아님.
- ❌ force-unwrap 으로 Optional 회피 — 일시적으로 풀린 것처럼 보이지만 같은 timeout 재발.

## Notes

- **진짜 원인**: SourceKit / Swift type-checker 가 *expression 단위* 로 타입 추론을 굴리는데, generic-heavy SwiftUI modifier chain 안에 `Binding(get: {...}, set: {...})` closure 를 쓰면 closure 의 type 추론이 generic 환경에 묶여서 폭발적으로 가지가 늘어남. closure 가 type-checker 한테 "이 Bool 의 generic context" 풀이를 시키고, `document: historyExportDoc` 의 `Optional<MyDoc>` generic 까지 같이 묶임. 한 개만 있으면 OK — **두 개 stack** (history + Crazy export 처럼) 되면 expression 복잡도가 budget 초과.
- **Cross-project**: SwiftUI 의 어느 프로젝트든 — `Form` 만 아니라 `VStack` / `NavigationStack` body 안에서도 modifier chain 충분히 무거우면 발생. `Binding(get:set:)` closure 는 *항상* 의심.
- 관련 skill:
  - `[[swiftui-fileexporter-native-save]]` — Transferable / FileDocument 패턴 선택
  - `[[macos-sandbox-savepanel-entitlement]]` — NSSavePanel 띄울 때 빠뜨리기 쉬운 sandbox 권한
