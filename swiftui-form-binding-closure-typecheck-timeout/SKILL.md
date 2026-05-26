---
name: swiftui-form-binding-closure-typecheck-timeout
description: SwiftUI `Form` 안에 `.fileExporter` / `.alert` 등의 modifier 를 chained 로 여러 개 걸고 그 isPresented 에 `Binding(get:set:)` closure 를 직접 넘기면 Swift type-checker 가 timeout 으로 bail out — "The compiler is unable to type-check this expression in reasonable time" 에러 + *전혀 무관한* "Cannot find type 'X'" 에러가 같은 파일 곳곳에 도미노로 뜬다. SourceKit 가 type 해결을 포기하면서 import 된 type 들까지 못 찾는다고 거짓말. 트리거 — Form / VStack body 안에서 `Binding(get: { state != nil }, set: { ... })` closure 패턴 + `.fileExporter` / `.sheet(item:)` 여러 개 stack 했을 때, "compiler is unable to type-check this expression in reasonable time" 에러 + 같은 파일 안 `@State` 선언이 갑자기 "Cannot find type" 으로 빨갛게 뜰 때, 한 타겟이 아니라 Cadence-iOS / Cadence-macOS / Cadence-watchOS 셋 다 동시에 같은 에러 났을 때. 한 줄 fix — closure-Binding 버리고 plain `@State Bool` flag + non-Optional document state 로. 또는 body 를 `@ViewBuilder` 로 section 마다 쪼개기.
---

# SwiftUI Form + closure-Binding type-check timeout

## 증상

```
✘ The compiler is unable to type-check this expression in reasonable time;
  try breaking up the expression into distinct sub-expressions
✘ Cannot find type 'JSONExportDocument' in scope
✘ Cannot find 'JSONExportDocument' in scope
```

같은 파일에 `JSONExportDocument` 가 명시적으로 import 되어 있고 다른 파일에서 잘 쓰이는데도 "Cannot find type" 라고 우김. iOS / macOS / watchOS 빌드 셋 다 같은 줄 번호에서 동시에 터짐.

## 진짜 원인

SourceKit / Swift type-checker 가 *expression 단위* 로 타입 추론을 굴리는데, generic-heavy SwiftUI modifier chain 안에 `Binding(get: {...}, set: {...})` closure 형태를 쓰면 closure 의 type 추론이 generic 환경에 묶여서 폭발적으로 가지가 늘어남.

```swift
.fileExporter(
    isPresented: Binding(
        get: { historyExportDoc != nil },           // ← 여기 closure 가 type-checker 한테
        set: { if !$0 { historyExportDoc = nil } }   //    "이 Bool 의 generic context" 풀이 시킴
    ),
    document: historyExportDoc,                      // ← Optional<MyDoc> 의 generic 까지 같이
    contentType: .json,
    defaultFilename: defaultExportFilename(...)
) { result in
    handleExportResult(result)
}
```

이게 한 개만 있으면 OK. **두 개 stack** (history + Crazy export 처럼) 되면 expression 복잡도가 budget 초과. Type-checker 가 포기하고 *나머지 file 의 type 해결* 도 같이 던져버려서 무관한 type 들까지 못 찾는다고 reporting 함.

핵심: "Cannot find type" 에러는 *증상* 일 뿐, **원인은 expression complexity timeout**. 진짜 빨간 줄은 첫 줄의 "unable to type-check".

## 한 줄 fix

`Binding(get:set:)` closure 없애고 plain `@State Bool` flag 로:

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

## 더 깊은 fix (timeout 재발 방지)

위 fix 도 modifier chain 이 더 길어지면 또 터질 수 있음. **Form body 를 section 마다 `@ViewBuilder` computed property 로 쪼개기:**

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

이러면 SwiftUI type-checker 가 section 별로 독립적으로 풀이 → expression complexity 안 폭발.

## 가장 강력한 fix — 아예 ShareLink + Transferable 로

`.fileExporter` 자체가 `FileDocument` generic 이 복잡. `ShareLink(item: SomeTransferable)` + `Transferable` payload 가 훨씬 가벼움:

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

## 흔한 함정

- "Cannot find type" 에러 보고 그 type 의 import / 정의를 의심하면 시간 낭비. **첫 번째 에러 ("unable to type-check") 를 먼저 풀어야** 나머지 에러가 사라짐.
- `xcodegen generate` 도 정답이 아님. 이건 pbxproj 의 file membership 이 아니라 *Swift type-checker* 의 timeout 문제.
- 에러 line 번호가 modifier chain 의 첫 줄 (`@State` 선언이 있는 줄) 로 잡혀서 더 헷갈림 — 실제 원인은 body 안 modifier chain.
- IDE 가 "Optional" 처리 하기 싫어서 force-unwrap 하면 일시적으로 풀린 것처럼 보이지만 같은 timeout 재발.

## Cross-project

SwiftUI 의 어느 프로젝트든 — `Form` 만 아니라 `VStack` / `NavigationStack` body 안에서도 modifier chain 충분히 무거우면 발생. `Binding(get:set:)` closure 는 *항상* 의심.

## 관련 skill

- `[[swiftui-fileexporter-native-save]]` — Transferable / FileDocument 패턴 선택
- `[[macos-sandbox-savepanel-entitlement]]` — NSSavePanel 띄울 때 빠뜨리기 쉬운 sandbox 권한
