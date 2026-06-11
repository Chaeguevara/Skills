---
name: swiftui-fileexporter-native-save
description: SwiftUI `.fileExporter` + 얇은 `FileDocument` 래퍼로 macOS 네이티브 `NSSavePanel` / iOS Files 피커를 한 코드 패스로 띄우는 패턴. 트리거 — 사용자가 "맥에 내보내기 다이얼로그 뜨게 해줘" / "save dialog 뜨게" / "저장됐다 메시지 말고 native sheet" 라고 할 때, 또는 `FileManager.default.urls(for: .documentDirectory, ...)` 로 export 를 조용히 dump 하려는 유혹이 들 때, "Saved to ~/Documents/..." 같은 메시지만 띄우고 끝내는 비-네이티브 UX 가 보일 때. 핵심 패턴 — 이미 인코딩된 `Data` 만 담는 generic `FileDocument` 래퍼 + `Binding(get:set:)` 으로 isPresented 토글 + `NSUserCancelledError` 조용히 무시.
---

# `.fileExporter` + 얇은 FileDocument — macOS/iOS 한 코드 패스

## Trigger

- 사용자: "맥에 내보내기 다이얼로그 뜨게 해줘" / "save dialog 뜨게" / "native save sheet" / "저장됐다 메시지 말고 native sheet" / "그냥 저장됐다 말고 어디 저장할지 선택"
- `FileManager.default.urls(for: .documentDirectory, ...)` 로 ~/Documents 에 조용히 dump 하고 toast 띄우려는 코드를 쓰려는 순간 — 사용자가 그 경로 모름 + macOS UX 답지 않음
- "Saved to ~/Documents/..." 메시지만 띄우고 끝내는 비-네이티브 UX 가 보일 때
- iOS 와 macOS export 코드를 한 패스로 유지하고 싶을 때

## Steps

1. **경로 결정** — 다음 둘 중 하나로 분기:
   - Save 만 필요 (목적지 = 파일 하나) → step 2~6 의 `FileDocument` + `.fileExporter` 한 코드 패스. `UIActivityViewController` / `NSSharingService` 를 따로 분기하는 것보다, `.fileExporter` 하나가 양쪽 OS 다 처리해서 깔끔.
   - 사용자가 "에어드랍 / 메시지 / Save to Files 같이 여러 destination 노출" 원함 → step 7 의 `#if os(macOS)` 분기 (NSSavePanel / ShareLink).

2. **Generic FileDocument 래퍼 추가** — 이미 인코딩된 `Data` 만 담는다. 스키마는 호출처에서 알아서. `.json` 대신 `.commaSeparatedText` / `.plainText` / 커스텀 UTType 도 같은 패턴 — UTType 만 갈아끼우면 됨.

```swift
import SwiftUI
import UniformTypeIdentifiers

struct JSONExportDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]

    let data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        // 쓰기 전용으로 쓸 거지만 protocol 이 init 강제 — 의미 있게 안 씀.
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
```

3. **호출처 작성** — `isPresented` 는 `Binding(get:set:)` 으로 doc state 하나에서 파생 (단일 source of truth). `@State var showingExporter: Bool = false` 패턴이 SwiftUI 튜토리얼엔 많은데, sheet dismiss 시 `exportDoc` 를 nil 로 되돌리는 별도 로직이 필요해서 두 state 가 어긋날 위험.
   ⚠️ 단, 같은 Form 에 `.fileExporter` 를 **2개 이상 stack** 할 거면 closure-Binding 금지 — plain `@State Bool` flag + sentinel non-Optional doc 으로 (`[[swiftui-form-binding-closure-typecheck-timeout]]` 의 패턴).

```swift
struct SettingsView: View {
    @State private var exportDoc: JSONExportDocument?
    @State private var exportMessage: String = ""

    var body: some View {
        Form {
            Button("Export as JSON") {
                prepareExport()
            }
            if !exportMessage.isEmpty {
                Text(exportMessage).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .fileExporter(
            isPresented: Binding(
                get: { exportDoc != nil },
                set: { if !$0 { exportDoc = nil } }
            ),
            document: exportDoc,
            contentType: .json,
            defaultFilename: defaultExportFilename()
        ) { result in
            handleExportResult(result)
            exportDoc = nil
        }
    }

    private func prepareExport() {
        do {
            let data = try MyExporter.encode(model.allLogs())
            exportDoc = JSONExportDocument(data: data)   // ← 이게 nil → non-nil 되면서 sheet 뜸
            exportMessage = ""
        } catch {
            exportMessage = "Couldn't prepare export: \(error.localizedDescription)"
        }
    }

    private func handleExportResult(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            exportMessage = "Saved to \(url.lastPathComponent)"
        case .failure(let error):
            // 사용자가 Cancel 누른 건 normal `Error` 로 옴 — 조용히 처리.
            let nsErr = error as NSError
            if nsErr.domain == NSCocoaErrorDomain && nsErr.code == NSUserCancelledError {
                exportMessage = ""
            } else {
                exportMessage = "Export failed: \(error.localizedDescription)"
            }
        }
    }

    private func defaultExportFilename() -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return "myapp-export-\(df.string(from: Date()))"   // 확장자는 contentType 가 붙임
    }
}
```

4. **`defaultFilename` 에 확장자 붙이지 않기** — `contentType: .json` 이 알아서 확장자 붙인다.

```swift
defaultFilename: "cadence-history-2026-05-24"     // ✅ 확장자 없음
defaultFilename: "cadence-history-2026-05-24.json" // ❌ ".json.json" 으로 보임
```

5. **Cancel 은 에러 아님** — save sheet 에서 Cancel 누르면 `result` 는 `.failure(NSError)` 로 옴. 도메인 `NSCocoaErrorDomain` + 코드 `NSUserCancelledError (3072)` 면 "사용자가 취소" — UI 에 에러 메시지 띄우면 이상함. 조용히 무시:

```swift
let nsErr = error as NSError
if nsErr.domain == NSCocoaErrorDomain && nsErr.code == NSUserCancelledError {
    return   // 조용히
}
```

6. **macOS sandbox 권한 확인** — `.fileExporter` 가 macOS 에서 NSSavePanel 띄우려면 `.entitlements` 에 `com.apple.security.files.user-selected.read-write` 필수 (read-only 면 silent fail). → `[[macos-sandbox-savepanel-entitlement]]`

7. **Share destination 노출이 필요한 경우 — `#if` 분기.** `.fileExporter` 가 "macOS / iOS 한 코드 패스" 인 건 맞는데:
   - **iOS ShareLink**: AirDrop / Messages / Mail / Notes / **Save to Files** 다 한 share sheet 에. 완벽.
   - **macOS ShareLink**: share popover 에 Mail / Messages / AirDrop / Notes 만. **"Save to file" destination 없음**. 사용자가 진짜 파일로 저장 불가.

   macOS 에선 NSSavePanel 가 native 방식. iOS 에선 ShareLink 가 native 방식. **둘이 다른 native 답** 이라 한 컴포넌트로 못 합침:

```swift
#if os(macOS)
import AppKit

Button {
    saveOnMac(kind: "history", data: try? MyExporter.encode(...))
} label: {
    Label("Export as JSON", systemImage: "square.and.arrow.down")
}

private func saveOnMac(kind: String, data: Data?) {
    guard let data else { return }
    let panel = NSSavePanel()
    panel.allowedContentTypes = [.json]
    panel.nameFieldStringValue = "myapp-\(kind)-\(date).json"
    panel.begin { response in
        guard response == .OK, let url = panel.url else { return }
        try? data.write(to: url)
    }
}
#else
struct MyExport: Transferable {
    let data: Data
    let filename: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }
            .suggestedFileName { $0.filename }
    }
}

ShareLink(
    item: MyExport(data: try! encode(), filename: "myapp-history.json"),
    preview: SharePreview("My app history", image: Image(systemName: "doc"))
) {
    Label("Export as JSON", systemImage: "square.and.arrow.up")
}
#endif
```

   NSSavePanel 이 type-check 함정도 자동 회피 — Button 한 줄 + sync AppKit 호출이라 SwiftUI expression complexity 가 0.

## Expected result

- **macOS**: 네이티브 `NSSavePanel` 이 뜸 — 폴더 트리 + 파일명 편집 + 확장자 자동.
- **iOS**: Files 앱 피커 — On My iPhone / iCloud Drive / 3rd-party providers 위치 선택.
- 코드는 완전 동일 (`FileDocument` 패스). `.fileExporter` 가 알아서 분기.
- 저장 성공 시 "Saved to <파일명>" 메시지, Cancel 시 아무 메시지 없음, 파일명에 확장자 한 번만.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| macOS 에서 Export 버튼 눌러도 panel 안 뜸 (silent fail) | sandbox entitlement 가 `user-selected.read-only` | `com.apple.security.files.user-selected.read-write` 로 변경 → `[[macos-sandbox-savepanel-entitlement]]` |
| 파일명이 `.json.json` 으로 보임 | `defaultFilename` 에 확장자 포함 | 확장자 제거 — contentType 가 붙임 (step 4) |
| Cancel 했는데 에러 메시지 뜸 | `.failure` 를 전부 에러 취급 | `NSCocoaErrorDomain` + `NSUserCancelledError (3072)` 조용히 무시 (step 5) |
| `Cannot find type 'JSONExportDocument' in scope` 가 import 멀쩡한 줄에 빨갛게 뜸, iOS / macOS / watchOS 빌드 셋 다 동시에 | `.fileExporter` 2개 (history + Crazy 같은) 를 한 Form 에 chain + `Binding(get: { doc != nil }, set: {...})` closure → Swift type-checker expression complexity budget 초과, "Cannot find type" 도미노 | closure-Binding 버리고 plain `@State Bool` flag + sentinel non-Optional doc → `[[swiftui-form-binding-closure-typecheck-timeout]]` |
| macOS 에서 ShareLink 로 파일 저장 불가 | macOS share popover 엔 "Save to file" destination 없음 | step 7 의 `#if os(macOS)` NSSavePanel 분기 |

## Don't

- ❌ `FileManager.default.urls(for: .documentDirectory, ...).appendingPathComponent("export.json")` 으로 그냥 저장 — macOS sandbox 에선 사용자가 못 찾는 곳에 떨궈짐. "어디 저장됐는지 모르겠다" 컴플레인.
- ❌ `UIActivityViewController` / `NSSharingServicePicker` 직접 wrap — iOS/macOS 분기 + URL 임시파일 만들기 + cleanup 모두 직접. `.fileExporter` 가 다 해줌.
- ❌ `defaultFilename` 에 `.json` 붙이기 — ".json.json" 함정.
- ❌ `@State var showingExporter = false` + `@State var data: Data?` 두 개 — state drift 위험.
- ❌ Cancel 에 alert 띄움 — 사용자가 "왜 또 떠?" 함.
- ❌ `URL(string: "file://...")` 로 직접 URL 만들어 `Data.write(to:)` — sandbox + provisioning + permission 다 직접 처리해야 함. FileDocument 패턴이 다 추상화.

## Notes

- "한 코드 패스" 패턴 (`FileDocument` + `.fileExporter`) 은 *Save 만 필요할 때* 적합. Share 옵션도 노출하려면 step 7 분기 패턴.
- 관련 skill:
  - `[[macos-sandbox-savepanel-entitlement]]` — macOS sandbox 의 user-selected.read-write 권한
  - `[[swiftui-form-binding-closure-typecheck-timeout]]` — closure-Binding 패턴 type-check 폭발
  - `[[swiftdata-add-field-migration]]` — export 한 JSON 이 schema 진화 후에도 import 되도록 `decodeIfPresent` 폴백
  - `[[swiftui-cross-platform-conditional-modifiers]]` — 진짜 iOS-only / macOS-only modifier 필요할 때
