---
name: macos-native
description: 네이티브 macOS + Apple 런타임/데이터 (AppKit / SwiftUI / sandbox / filesystem / SwiftData / xcstrings) 의 일곱 가지 함정을 증상별로 진단하고 맞는 fix shard 로 라우팅한다 — native macOS + Apple runtime/data gotchas. (1) NSPanel overlay 가 사용자가 *실수로 못 닫게* 해야 함 (phase boundary / break / forced confirmation) — 백드롭 클릭 / Return / Escape 로 너무 쉽게 닫힘 ("알림이 너무 쉽게 꺼진다" / "정확히 버튼을 눌러야 닫히게" / "키보드로 못 끄게") → blocking-dismiss (`canBecomeKey=false` + `canBecomeMain=false` subclass, no backdrop `.onTapGesture`, no Return/Escape `.keyboardShortcut`, `becomesKeyOnlyIfNeeded=true` — 네 layer defense in depth). (2) 일시적 alert/overlay 가 *모든 앱 & 모든 Space (full-screen 포함)* 위에 떠야 함 ("알림이 약해서 자꾸 놓친다" / "화면 전체 덮는 alert 같은 게 필요하다") → screensaver-overlay (NSPanel `level = .screenSaver` + `collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]` + 모든 NSScreen union frame, `orderFrontRegardless()`). (3) "빌드는 되는데 화면이 안 뜬다" / "프로세스는 살아있는데 보이지 않는다" / "100% CPU 만 잡힌다" / "앱이 안 뜬다" / "구동 안 됨" → app-launch-diagnosis (`ps -p $PID -o pid,state,%cpu`, `sample $PID 2`, `CGWindowList` bounds, `screencapture -D N` 외부 디스플레이). (4) sandboxed Save/Export panel 이 silent 하게 아무것도 안 함 ("Export 눌러도 반응 없음", console 메시지 "your app has the User Selected File Read entitlement but it needs User Selected File Read/Write to display save panels", NSSavePanel / `.fileExporter` 안 뜸) → sandbox-savepanel-entitlement (`.entitlements` 의 `com.apple.security.files.user-selected.read-only` → `...read-write`). (5) Korean 파일명이 JS/regex 에서 안 잡힘 (macOS NFD vs JS NFC) — `readdirSync` 로 순회하며 `/2018년_상반기/` 매칭이 0개 → nfd-korean-filenames (`rawFile.normalize('NFC')` before matching). (6) SwiftData `@Model` 에 새 필드를 추가할 때 lightweight migration 이 조용히 실패 — 출시 앱이 OTA 업데이트 후 빈 데이터로 열리거나 ModelContainer 가 fresh in-memory store 로 fallback 하거나 crash ("업데이트하고 데이터가 사라졌다", "ModelContainer fallback to in-memory" 로그) → swiftdata-add-field-migration (새 프로퍼티 Optional 선언 + `asValue` 에서 `?? .default` 폴백 + Codable `init(from:)` 에서 `decodeIfPresent` — 3-layer). (7) Xcode `.xcstrings` (String Catalog / Localizable.xcstrings) JSON 을 Python 으로 batch 편집할 때 git diff 가 수천 줄 churn 으로 터짐 ("xcstrings 일괄 편집", localization, "한꺼번에 20개 KO 번역 추가해줘") → xcstrings-batch-edit (`json.dumps` 에 `ensure_ascii=False` + Xcode 의 space-colon-space separator 를 명시 + 기존 키 순서 건드리지 말고 append-only). 트리거 — NSPanel, `.screenSaver`, `canBecomeKey`, `sample`, `CGWindowList`, `com.apple.security.files.user-selected.read-write`, NFD/NFC, `readdirSync`, SwiftData, `@Model`, ModelContainer, lightweight migration, `decodeIfPresent`, `.xcstrings`, String Catalog, `json.dumps`, `separators`, "앱이 안 뜬다", "Export 눌러도 반응 없음", "화면 전체 덮는 alert", "업데이트하고 데이터가 사라졌다", "xcstrings 일괄 편집".
argument-hint: [symptom or app/path]
allowed-tools: Read, Glob, Grep, Bash, Edit
---

# macos-native — native macOS + Apple runtime/data gotchas (AppKit / SwiftUI / sandbox / filesystem / SwiftData / xcstrings)

네이티브 macOS + Apple 런타임/데이터에서 자주 터지는 일곱 가지 증상 (NSPanel 의 강제 dismiss, 모든-Space overlay, "앱이 안 뜬다" 진단, sandbox save-panel entitlement, Korean NFD 파일명, SwiftData 새 필드 lightweight migration 실패, `.xcstrings` Python batch 편집) 을 구분해 맞는 fix shard 로 라우팅한다. **앱 가시성/CPU 가 모호한 증상이면 추측 전에 `assets/macos_app_doctor.sh <AppNameOrPID>` 로 실측부터 한다.**

## Trigger

다음 중 하나라도 매치하면 적용 (EN + KO):

- NSPanel overlay 가 사용자가 *실수로 못 닫게* 해야 함 — 백드롭 클릭 / Return / Escape / Space 로 너무 쉽게 닫힘. "알림이 너무 쉽게 꺼진다" / "정확히 버튼을 눌러야 닫히게" / "키보드로 못 끄게". 페이즈 종료 / break 알림 / 강한 confirmation 용 NSPanel.
- 일시적 alert/overlay 가 *모든 앱 & 모든 Space (full-screen 앱 포함)* 위에 떠야 함. "알림이 약해서 자꾸 놓친다" / "화면 전체 덮는 alert 같은 게 필요하다" / "정신차리고 세션을 끝내던 하지". UNUserNotification 으로는 부족.
- "빌드는 되는데 실행 후 화면이 안 뜬다" / "프로세스는 살아있는데 보이지 않는다" / "100% CPU 만 잡힌다" / "앱이 안 뜬다" / "구동 안 됨" / "메모리 문제인 것 같다". 증상이 모호할 때.
- sandboxed Save/Export panel 이 silent 하게 아무것도 안 함. "Export 버튼 눌러도 아무 반응 없음". console 에 `your app has the User Selected File Read entitlement but it needs User Selected File Read/Write to display save panels`. NSSavePanel / `.fileExporter` 가 안 뜸.
- Korean 파일명이 JS/regex 에서 안 잡힘. `readdirSync` 로 순회하며 `/2018년_상반기/` 같은 한글 패턴 매칭이 0개인데 `ls` 엔 파일이 보임. `f === "2018년_상반기"` 가 false. macOS NFD vs JS NFC.
- 출시한 SwiftData 앱의 `@Model` 클래스에 새 필드 (`var categoryRaw: String`, `var note: String`, `var lastSeenAt: Date` 등) 를 추가. 시뮬레이터 reset 후엔 잘 되는데 OTA 업데이트 받은 실기기에서 데이터가 비거나 앱이 안 뜸. "ModelContainer fallback to in-memory" 로그. 사용자가 "업데이트하고 나니까 기록이 다 사라졌다" 컴플레인. lightweight migration 이 조용히 실패.
- `.xcstrings` (Localizable.xcstrings 등 String Catalog) 에 localized string 여러 개를 Python json 으로 batch 추가 / 마이그레이션 스크립트. "한꺼번에 20개 KO 번역 추가해줘", "xcstrings 일괄 편집". entry 한두 개 추가했는데 `git diff` 가 수천 줄 churn 으로 나옴 (separator / ordering 함정).

## Diagnose first

`(3) app-launch-diagnosis` 처럼 **앱 가시성 / CPU 가 모호한 증상**이면 추측하지 말고 실측한다. 네 가지 신호 (process state+CPU / stack sample / on-screen window bounds / external-display) 를 한 번에 본다:

```bash
assets/macos_app_doctor.sh <AppNameOrPID>
# 예: assets/macos_app_doctor.sh Cadence   또는   assets/macos_app_doctor.sh 4231
```

heuristic helper (best-effort flags) — 출력하는 것:

1. **`ps -p <pid> -o pid,state,%cpu,%mem,command`** — `%cpu >= 80` 이면 `FLAG: runaway CPU` (무한 layout 루프 의심).
2. **`sample <pid> 2 -mayDie`** head — stack 의 hot-spot leaf (sample 은 권한 prompt 가능).
3. **CGWindowList bounds** — owner 가 이름을 포함하는 윈도우의 x/y/w/h. `0x0` / off-screen origin 플래그.
4. **external-display 힌트** — NSScreen 목록 + `screencapture -x -D <n> ...` 명령 (자동 캡쳐 안 함).

판정: runaway CPU → 무한 루프 (shard 의 step 2 `sample`). 0×0 → 윈도우 사이징. off-screen origin → 외부 디스플레이. window 없음 → scene/윈도우 생성 문제. (나머지 네 증상은 `assets` 진단 불필요 — 아래 Route 의 discriminator 로 바로 간다.)

## Route

| Symptom (discriminator) | Fix | Shard |
|---|---|---|
| NSPanel overlay 가 백드롭 클릭 / Return / Escape / Space 로 *너무 쉽게* 닫힘. "정확히 버튼을 눌러야 닫히게", "키보드로 못 끄게" | 네 layer defense in depth — backdrop `.onTapGesture` 제거, Button `.keyboardShortcut(.return/.escape)` 제거, NSPanel subclass `canBecomeKey=false`+`canBecomeMain=false`, `becomesKeyOnlyIfNeeded=true` | `references/nspanel-blocking-dismiss.md` |
| 일시적 alert/overlay 가 *모든 앱 & 모든 Space (full-screen 포함)* 위에 떠야 함. "화면 전체 덮는 alert" | NSPanel `level = .screenSaver` + `collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]` + `.nonactivatingPanel` + NSScreen frame (single 또는 union), `orderFrontRegardless()` | `references/nspanel-screensaver-overlay.md` |
| "빌드는 되는데 화면이 안 뜬다" / "alive but invisible" / "100% CPU" / "앱이 안 뜬다" — 모호 | `ps`/`sample`/`CGWindowList`/`screencapture` 7단계로 단일 가설로 좁힘 (먼저 `assets/macos_app_doctor.sh`) | `references/app-launch-diagnosis.md` |
| sandboxed Save/Export panel silent fail. console "User Selected File Read ... needs Read/Write to display save panels". NSSavePanel / `.fileExporter` 안 뜸 | `.entitlements` 의 `com.apple.security.files.user-selected.read-only` → `...read-write` | `references/sandbox-savepanel-entitlement.md` |
| Korean 파일명이 JS/regex 에서 안 잡힘 (macOS NFD vs JS NFC). `readdirSync` + 한글 regex 0개 매칭 | 매칭 전에 `rawFile.normalize('NFC')` (filesystem op 엔 원본 NFD `rawFile` 그대로) | `references/nfd-korean-filenames.md` |
| 출시 SwiftData 앱에 `@Model` 새 필드 추가 후 OTA 업데이트 실기기에서 데이터 빔 / "업데이트하고 데이터가 사라졌다" / "ModelContainer fallback to in-memory" 로그 / crash | 3-layer 폴백 — 새 프로퍼티 Optional 선언 + `asValue` 에서 `flatMap` + `?? .default` + Codable `init(from:)` 에서 `decodeIfPresent` | `references/swiftdata-add-field-migration.md` |
| `.xcstrings` (String Catalog) 를 Python batch 편집했더니 `git diff` 가 수천 줄 churn. "xcstrings 일괄 편집", "한꺼번에 20개 KO 번역 추가" | `json.dumps(..., indent=2, ensure_ascii=False, separators=(',', ' : '))` 로 Xcode separator 매칭 + 기존 키 순서 건드리지 말고 append-only (`sorted()` 금지) | `references/xcstrings-batch-edit.md` |

## Notes

- 두 NSPanel shard 는 연쇄한다: `nspanel-screensaver-overlay` 가 *모든 Space 위에 띄우는* base controller (`.screenSaver` level + collectionBehavior + frame), `nspanel-blocking-dismiss` 가 그 위에 *dismiss 강도* 를 높임 (`HardenedPanel` subclass + backdrop/button 수정). overlay 를 만들고 "실수로 못 닫게" 도 필요하면 두 shard 를 같이 본다.
- `(3) app-launch-diagnosis` 의 Failure table 은 추가 증상별로 다른 skill (`[[swiftui-window-defaultsize]]`, `[[swiftui-menubarextra-no-timelineview]]`, `[[swiftui-window-offscreen-restore-fix]]`, `[[swiftui-window-vs-windowgroup-menubarextra]]`, `[[xcodebuild-developer-dir-override]]`) 로 넘긴다 — 그건 이 skill 밖. 윈도우 사이징/가시성 자체는 `swiftui-macos-window` skill 이 다룬다.
- `(4)` save-panel, `(5)` NFD, `(6)` SwiftData migration, `(7)` xcstrings batch 는 서로/다른 셋과 무관 — discriminator (console 메시지 / 한글 파일명 mismatch / "데이터가 사라졌다" 로그 / xcstrings churn) 로 바로 라우팅, `assets` 진단 불필요.
- `(6)` 과 `(7)` 은 native macOS window/AppKit 이 아니라 Apple *런타임/데이터* 함정 (SwiftData persistence, xcstrings localization) 이지만 같은 Apple 생태계라 이 skill 에 함께 둔다. SwiftData 의 store-mutation 후 UI refresh 안 되는 별개 함정은 `../swiftui/references/version-counter-bridge.md` 가 다룬다.
- 7 shards: `references/nspanel-blocking-dismiss.md`, `references/nspanel-screensaver-overlay.md`, `references/app-launch-diagnosis.md`, `references/sandbox-savepanel-entitlement.md`, `references/nfd-korean-filenames.md`, `references/swiftdata-add-field-migration.md`, `references/xcstrings-batch-edit.md`. 각 shard 는 self-contained — 해당 fix 의 steps + code + failure table + notes 전체를 담는다 (두 NSPanel shard 만 base controller 를 한쪽에 두고 서로 참조).
