---
name: macos-sandbox-savepanel-entitlement
description: macOS sandboxed 앱에서 `NSSavePanel.begin(...)` 또는 SwiftUI `.fileExporter` 를 띄우려 하면 console 에 "your app has the User Selected File Read entitlement but it needs User Selected File Read/Write to display save panels" 메시지가 뜨면서 panel 이 *아예 표시 안 됨*. 사용자 입장에선 "Export 버튼 눌러도 아무 반응 없음" 처럼 보이는 silent failure. 트리거 — macOS sandboxed app 에 export / save-to-file 기능 추가하면서 NSSavePanel 또는 `.fileExporter` 호출, 위 console 메시지 봤을 때, 사용자가 "버튼 눌러도 아무것도 안 뜬다" 보고할 때. 한 줄 fix — `.entitlements` 의 `com.apple.security.files.user-selected.read-only` 를 `...read-write` 로 변경. read-write 켰다고 전체 disk 접근 아님 — sandbox 가 여전히 사용자가 명시적으로 고른 경로만 허용.
---

# macOS sandbox + NSSavePanel — read-write entitlement

## 증상

```
Unable to display save panel: your app has the User Selected File Read
entitlement but it needs User Selected File Read/Write to display save panels.
Please ensure that your app's target capabilities include the proper entitlements.
```

사용자 입장: "Export 버튼 눌렀는데 아무 다이얼로그가 안 떠요." (silent fail — UI 변화 0)

NSOpenPanel 은 잘 뜨는데 NSSavePanel 만 안 뜨는 패턴도 같은 원인.

## 왜

macOS App Sandbox 의 user-selected files 권한이 두 레벨:

| Entitlement | 효과 |
|---|---|
| `com.apple.security.files.user-selected.read-only` | NSOpenPanel + 사용자가 고른 파일 *읽기* OK. NSSavePanel **불가**. |
| `com.apple.security.files.user-selected.read-write` | 위 + NSSavePanel + 사용자가 고른 경로에 *쓰기* OK. |

이름이 "user-selected" 인 게 핵심 — 사용자가 panel 에서 명시적으로 고른 path 만 권한 들어옴. read-write 켰다고 sandbox 가 풀리는 게 아님. **여전히 모든 disk 접근은 사용자 동의가 게이트**.

read-only 기본은 보안 보수적 선택 — 대부분 앱이 읽기만 하니까. 그러나 export / save-as 기능 들어가는 순간 read-write 필요.

## 한 줄 fix

`.entitlements` 파일에서 read-only key 를 삭제하고 read-write key 추가:

**Before:**
```xml
<key>com.apple.security.files.user-selected.read-only</key>
<true/>
```

**After:**
```xml
<key>com.apple.security.files.user-selected.read-write</key>
<true/>
```

추가 작업 없음 — Xcode Signing & Capabilities 에서 capability 추가 안 필요, provisioning profile 재발급 안 필요, Personal team 으로도 그대로 빌드. 빌드 후 바로 NSSavePanel 정상 표시.

## SwiftUI `.fileExporter` 도 동일

SwiftUI 의 `.fileExporter(isPresented:document:contentType:)` 는 내부적으로 NSSavePanel 을 띄우는 wrapper. 같은 entitlement 필요. read-only 면 sheet 가 안 뜨거나 즉시 cancel 처리됨.

## ShareLink 는 entitlement 필요 없음

`ShareLink(item:)` 은 NSSavePanel 안 거치고 NSSharingService 통해서 OS share popover 띄움. 그래서 read-only entitlement 만 있어도 떠. **단** ShareLink 의 macOS 버전은 Mail / Messages / AirDrop / Notes 만 노출 — "Save to file" destination 없음. 사용자가 진짜 파일로 저장하려면 NSSavePanel 가 필요. → `[[swiftui-fileexporter-native-save]]`

## 진단 명령어

빌드된 .app 의 현재 entitlement 확인:
```bash
codesign -d --entitlements - /path/to/Your.app
```

`com.apple.security.files.user-selected.read-only` 가 있고 `...read-write` 가 없으면 위 메시지 나옴.

## 흔한 함정

- **다른 디렉토리 권한이랑 헷갈리기 쉬움**: `downloads.read-write`, `documents.read-write`, `desktop.read-write` — 이건 *그 폴더 전체* 접근 권한. 우리가 필요한 건 `user-selected.read-write` (사용자가 고른 *특정 path*).
- **Hardened Runtime 도 같이 켜져 있으면** `com.apple.security.cs.disable-library-validation` 같은 거 추가 필요할 수 있음 (third-party share extension 쓸 때). NSSavePanel 만 띄우는 건 별도 entitlement 안 필요.
- **Xcode capability UI 에서 안 보이는 경우** — Xcode 의 "App Sandbox" capability UI 는 "User Selected File: None / Read Only / Read/Write" 같은 dropdown 으로 노출. plist 직접 수정해도 같은 결과.

## Cross-project

App Sandbox 켠 어느 macOS 앱이든 동일. App Store 출시 앱은 sandbox 강제이므로 export 기능 있으면 거의 항상 read-write 필요.

## 관련 skill

- `[[swiftui-fileexporter-native-save]]` — fileExporter / Transferable 패턴 선택
- `[[swiftui-form-binding-closure-typecheck-timeout]]` — fileExporter chain 으로 인한 type-check 폭발
