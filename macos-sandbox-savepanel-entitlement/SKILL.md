---
name: macos-sandbox-savepanel-entitlement
description: macOS sandboxed 앱에서 `NSSavePanel.begin(...)` 또는 SwiftUI `.fileExporter` 를 띄우려 하면 console 에 "your app has the User Selected File Read entitlement but it needs User Selected File Read/Write to display save panels" 메시지가 뜨면서 panel 이 *아예 표시 안 됨*. 사용자 입장에선 "Export 버튼 눌러도 아무 반응 없음" 처럼 보이는 silent failure. 트리거 — macOS sandboxed app 에 export / save-to-file 기능 추가하면서 NSSavePanel 또는 `.fileExporter` 호출, 위 console 메시지 봤을 때, 사용자가 "버튼 눌러도 아무것도 안 뜬다" 보고할 때. 한 줄 fix — `.entitlements` 의 `com.apple.security.files.user-selected.read-only` 를 `...read-write` 로 변경. read-write 켰다고 전체 disk 접근 아님 — sandbox 가 여전히 사용자가 명시적으로 고른 경로만 허용.
---

# macOS sandbox + NSSavePanel — read-write entitlement

## Trigger

console 메시지 (verbatim):
```
Unable to display save panel: your app has the User Selected File Read
entitlement but it needs User Selected File Read/Write to display save panels.
Please ensure that your app's target capabilities include the proper entitlements.
```

기타 매치 신호:
- 사용자 보고: "Export 버튼 눌렀는데 아무 다이얼로그가 안 떠요." (silent fail — UI 변화 0)
- NSOpenPanel 은 잘 뜨는데 NSSavePanel 만 안 뜨는 패턴 — 같은 원인.
- SwiftUI `.fileExporter` sheet 가 안 뜨거나 즉시 cancel 처리됨.
- macOS sandboxed app 에 export / save-to-file 기능 추가 중 NSSavePanel 또는 `.fileExporter` 호출.

## Steps

1. 진단 — 빌드된 .app 의 현재 entitlement 확인:
   ```bash
   codesign -d --entitlements - /path/to/Your.app
   ```
   `com.apple.security.files.user-selected.read-only` 가 있고 `...read-write` 가 없으면 위 메시지 나옴.
2. `.entitlements` 파일에서 read-only key 를 삭제하고 read-write key 추가.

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
3. 빌드. 추가 작업 없음 — Xcode Signing & Capabilities 에서 capability 추가 안 필요, provisioning profile 재발급 안 필요, Personal team 으로도 그대로 빌드.

## Expected result

- 빌드 후 바로 NSSavePanel / `.fileExporter` sheet 정상 표시.
- step 1 의 `codesign` 출력에 `com.apple.security.files.user-selected.read-write` 가 보임.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| save panel 안 뜸 + 위 console 메시지 | `user-selected.read-only` 만 있음 — macOS App Sandbox 의 user-selected files 권한은 두 레벨: read-only 는 NSOpenPanel + 사용자가 고른 파일 *읽기* OK / NSSavePanel **불가**; read-write 는 위 + NSSavePanel + 사용자가 고른 경로 *쓰기* OK | step 2 |
| `.fileExporter` 가 안 뜨거나 즉시 cancel | `.fileExporter(isPresented:document:contentType:)` 는 내부적으로 NSSavePanel 을 띄우는 wrapper — 같은 entitlement 필요 | step 2 |
| `downloads.read-write` / `documents.read-write` / `desktop.read-write` 를 추가했는데 여전히 실패 | 그건 *그 폴더 전체* 접근 권한 — 필요한 건 `user-selected.read-write` (사용자가 panel 에서 고른 *특정 path*) | step 2 의 정확한 key 사용 |
| Xcode capability UI 에서 해당 key 가 안 보임 | Xcode 의 "App Sandbox" capability UI 는 "User Selected File: None / Read Only / Read/Write" dropdown 으로 노출 | dropdown 을 Read/Write 로, 또는 plist 직접 수정 (같은 결과) |
| third-party share extension 사용 시 추가 실패 | Hardened Runtime 도 같이 켜져 있으면 `com.apple.security.cs.disable-library-validation` 같은 거 추가 필요할 수 있음 | 해당 key 추가. NSSavePanel 만 띄우는 건 별도 entitlement 안 필요 |

## Don't

- "read-write 켜면 전체 disk 접근이라 보안 위험" 이라고 거부하지 말 것 — 이름이 "user-selected" 인 게 핵심: 사용자가 panel 에서 명시적으로 고른 path 만 권한 들어옴. read-write 켰다고 sandbox 가 풀리는 게 아님. **여전히 모든 disk 접근은 사용자 동의가 게이트**.
- save panel 대신 `ShareLink` 로 우회해서 "저장" 을 해결하려 하지 말 것 — `ShareLink(item:)` 은 NSSavePanel 안 거치고 NSSharingService 통해 OS share popover 띄우므로 read-only entitlement 만 있어도 뜨지만, macOS 버전은 Mail / Messages / AirDrop / Notes 만 노출 — "Save to file" destination 없음. 사용자가 진짜 파일로 저장하려면 NSSavePanel 필요 → `[[swiftui-fileexporter-native-save]]`.
- 폴더 단위 entitlement (`downloads.read-write` 등) 로 대체하지 말 것 (Failure table 3행).
- silent fail 을 앱 로직 버그로 디버그하지 말 것 — console 메시지 먼저 확인.

## Notes

- read-only 가 기본인 이유: 보안 보수적 선택 — 대부분 앱이 읽기만 하니까. 그러나 export / save-as 기능 들어가는 순간 read-write 필요.
- Cross-project: App Sandbox 켠 어느 macOS 앱이든 동일. App Store 출시 앱은 sandbox 강제이므로 export 기능 있으면 거의 항상 read-write 필요.
- 관련 skill: `[[swiftui-fileexporter-native-save]]` — fileExporter / Transferable 패턴 선택. `[[swiftui-form-binding-closure-typecheck-timeout]]` — fileExporter chain 으로 인한 type-check 폭발.
