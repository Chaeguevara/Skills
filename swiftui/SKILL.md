---
name: swiftui
description: >-
  SwiftUI (macOS/iOS/watchOS/visionOS) 의 다섯 sub-area 함정 15가지를 증상별로 진단하고 맞는 fix
  shard 로 라우팅한다 — broad SwiftUI pitfalls router. WINDOW/MENUBAR (macOS window & menubar
  visibility/sizing) — 윈도우가 0×0 으로 열림 + CPU 정상 이면 `.frame` (컨텐트) vs scene `.defaultSize`
  혼동 → defaultsize; 윈도우 0×0 + CPU 100% + `MenuBarExtra` label 안에 `TimelineView` 면 무한
  invalidation 루프 → menubarextra-timelineview; 정상 크기인데 화면 밖 / 분리된 외부 모니터 위 (`NSWindow Frame`
  음수 origin) 면 → offscreen-restore; 재실행 (state restoration) 후 윈도우 아예 안 뜸 / Dock 재클릭 무반응 면
  `Window` vs `WindowGroup` + applicationShouldHandleReopen → window-vs-windowgroup. ("윈도우가 0×0",
  "화면이 안 떠", "윈도우가 어디 있는지 모르겠다", `CGWindowList` bounds, `MenuBarExtra`).
  TEXT INPUT (text-input & form-binding) — macOS multi-line 에서 Return 이 newline 대신 commit ("엔터 안
  먹는다" / "줄바꿈 안 된다" / `TextField(axis:.vertical)`) → texteditor-vs-textfield; 짧은 단일 값을
  sheet/popover vs inline 으로 캡처할지 결정 ("창 띄우지 말고 거기다 써") → inline-vs-sheet; "The compiler is
  unable to type-check this expression in reasonable time" + 무관한 "Cannot find type" 도미노 (closure
  `Binding(get:set:)` 를 `.fileExporter`/`.sheet`/Form chain 에 직접) → form-binding-typecheck;
  `List(selection:)` 가 iOS 에서 무동작 / `'init(_:selection:rowContent:)' is unavailable in iOS`
  (Optional `Binding<Element?>` 필수) → list-selection-optional.
  VIEW RENDERING (hit-test & legibility) — stroke-only shape 가 그려진 선 픽셀에만 hit, 가운데가 안 눌림
  ("히트박스가 너무 작다", `Color.clear` + `.onTapGesture` 무반응) → contentShape 로 stroke-only-hittest;
  tint-on-tint chip 글자가 안 보임 (foreground 와 surface 가 같은 tint, 또는 light tint 위 `.secondary`
  wash-out) ("글자가 안 보인다", "색이 똑같다") → tinted-chip-legibility.
  WIDGETS / LIVE ACTIVITY (ActivityKit / WidgetKit) — Live Activity 가 stale, `Activity.update(_:)` 가
  budget throttle 로 drop ("live activity 멈춘다", "lock screen stale", "exceeded budget") → ~5초
  debounce + deferred catch-up → live-activity-debounce; `Text(timerInterval:countsDown:)` self-ticking
  타이머 방향/멈춤/multi-line range cascade ("Missing argument label 'pauseTime'") → text-timerinterval;
  `Image(systemName: "(n).circle.fill")` 를 n>50 보간 → "No symbol named" (SF Symbols 숫자는 0–50 만) →
  sfsymbols-numeric-range; widget 이 앱 대비 stale counter ("위젯이 앱이랑 다르다", "바로 안 갱신된다") → App
  Group store + version counter + `WidgetCenter.reloadTimelines` → version-counter-bridge.
  NATIVE FILE EXPORT — `.fileExporter` + 얇은 `FileDocument` 래퍼로 macOS 네이티브 `NSSavePanel` / iOS Files
  피커를 한 코드 패스로 ("맥에 내보내기 다이얼로그 뜨게", "save dialog 뜨게", "저장됐다 메시지 말고 native sheet",
  `FileManager...documentDirectory` 로 조용히 dump 하려는 유혹) → fileexporter-native-save.
argument-hint: [symptom or .swift file]
allowed-tools: Read, Glob, Grep, Bash, Edit
---

# swiftui — broad SwiftUI pitfalls router (window · text · rendering · widgets · export)

SwiftUI 다섯 sub-area (window/menubar 가시성, text-input/form-binding, view-layer hit-test/legibility, widget/Live Activity, native file export) 의 15가지 증상을 discriminator 로 구분해 맞는 fix shard 로 라우팅한다. **추측 전에 해당 area 의 진단 스크립트로 실측/정적-스캔부터 한다. fix 는 memory 가 아니라 shard 에서.**

## Trigger

다음 중 하나라도 매치하면 적용 (EN + KO):

- **window/menubar** — "윈도우가 0×0", "윈도우가 너무 작게 떠", "화면이 안 떠", "윈도우가 어디 있는지 모르겠다", "앱은 깔리는데 화면이 안 뜬다". `CGWindowList` bounds `(0,0,0,0)`, `MenuBarExtra` + `TimelineView` + CPU 100%, `NSWindow Frame` 음수 origin, 재실행 후 미출현 + Dock 재클릭 무반응.
- **text input** — "엔터 안 먹는다", "줄바꿈 안 된다", "한 줄로 다 들어간다", "창 띄우지 말고 거기다 써", "unable to type-check this expression", "Cannot find type", "unavailable in iOS". `TextField(axis:.vertical)`, closure `Binding(get:set:)`, `List(selection:)`.
- **view rendering** — "안 눌린다", "히트박스가 너무 작다", "딱 그림 위를 눌러야만 된다", "글자가 안 보인다", "색이 똑같다", "mac 에선 안 보임". `strokeBorder` / `.stroke` only, `Color.clear` + `.onTapGesture`, `foregroundStyle(phase.tint)` + 같은 tint background, `.secondary` on light tint, WCAG contrast.
- **widgets / Live Activity** — "live activity 멈춘다", "lock screen stale", "exceeded budget", "No symbol named", "위젯이 앱이랑 다르다", "바로 안 갱신된다". `Activity.update(`, `Text(timerInterval:`, `Image(systemName:` 숫자 보간 `.circle.fill`, `WidgetCenter`, App Group `UserDefaults(suiteName:`.
- **native file export** — "맥에 내보내기 다이얼로그 뜨게 해줘", "save dialog 뜨게", "저장됐다 메시지 말고 native sheet", "어디 저장할지 선택". `.fileExporter`, `FileDocument`, `FileManager.default.urls(for: .documentDirectory` 로 조용히 dump 하려는 코드, "Saved to ~/Documents/..." 비-네이티브 UX.

## Diagnose first

증상이 모호하면 추측하지 말고 해당 area 스크립트를 먼저 돌린다. (export sub-area 는 결정/패턴 작업이라 스크립트 없음 — Route 로 바로.)

| 스크립트 | 언제 | 무엇을 본다 |
|---|---|---|
| `assets/window_doctor.sh <AppName> [bundleId]` | window/menubar — 0×0 / 화면 밖 / 미출현이 모호할 때 | on-screen bounds (0×0 / off-screen origin flag) + persisted `NSWindow Frame`. 0×0 + CPU 정상 → defaultsize; 0×0 + CPU 100% → menubarextra-timelineview; 정상 크기 화면 밖 → offscreen-restore; on-screen 없음 + 재실행 후 → window-vs-windowgroup |
| `assets/text_input_lint.sh <path>` | text input — 어느 함정인지 모호할 때 | multi-line `TextField(axis:` / `TextEditor` (Return-commit), closure-`Binding(get:set:)` near `.sheet`/`.fileExporter`/Form (type-check timeout), `List(selection:)` non-Optional (iOS), single-`TextField` sheet (inline 권장) |
| `assets/swiftui_view_lint.sh <path>` | view rendering — hit-test / legibility 후보 찾기 | stroke-only shape / `Color.clear`+tap 에 `contentShape` 없음, tint-on-tint chip 패턴. heuristic — 눈 + 실기기로 검증 |
| `assets/widget_lint.sh <path>` | widgets — 어느 함정인지 모호할 때 | `Activity.update(` near debounce 누락, `Text(timerInterval`, `Image(systemName:` 숫자 보간, `WidgetCenter`/`reloadTimelines` near App-Group store 누락 |

linter 출력은 어디를 볼지 좁히는 용도일 뿐 verdict 아님 — Route 표의 discriminator (가장 강한 신호) 로 간다.

## Route

| symptom | fix | shard |
|---|---|---|
| **window/menubar** — 윈도우 0×0 / 너무 작게, **CPU 정상**. `.frame` 을 컨텐트에 걸었는데 안 먹음 | scene `.defaultSize(width:height:)` + `.windowResizability(.contentMinSize)` (컨텐트엔 `.frame(minWidth:minHeight:)` 만) | `references/defaultsize.md` |
| **window/menubar** — 윈도우 0×0 **+ CPU 100%** + `MenuBarExtra` label 안 `TimelineView`. `sample` 에 `MenuBarExtraController.updateButton` | `TimelineView` 제거 → `@Observable` ticker 의 `tickDate` 를 라벨 body 안에서 조건부로만 읽기 | `references/menubarextra-timelineview.md` |
| **window/menubar** — 정상 크기로 열리지만 **화면 밖 / 분리된 외부 모니터** 위. `NSWindow Frame` 음수 origin | `NSViewRepresentable` + `Timer` 폴링으로 NSWindow 잡고 `visibleFrame.intersects` false 면 `setFrameOrigin` 으로 main 가운데 재배치 | `references/offscreen-restore.md` |
| **window/menubar** — 재실행 (state restoration) 후 **윈도우 아예 미출현** / Dock 재클릭 무반응. `Window(_, id:)` + `MenuBarExtra` | `Window` → `WindowGroup` + `CommandGroup(replacing: .newItem) {}` + `applicationShouldHandleReopen` (Dock-reopen / find-or-create) | `references/window-vs-windowgroup.md` |
| **text input** — macOS multi-line 에서 Return = commit (줄바꿈 안 됨). iOS 정상. `TextField(_:text:axis:.vertical)` | `#if os(macOS)` → `TextEditor` (native NSTextView, Return = newline) + `ZStack` placeholder; iOS 는 `TextField(axis:.vertical)` 유지 | `references/texteditor-vs-textfield.md` |
| **text input** — 짧은 단일 값을 sheet/popover vs 그 자리 inline 으로 캡처할지 결정. "창 띄우지 말고 거기다 써" | inline `TextField` + `@FocusState` capsule (`.contentShape` + `.onTapGesture { focused = true }` + `.submitLabel(.done)` + `.onSubmit`) | `references/inline-vs-sheet.md` |
| **text input** — "unable to type-check this expression" + 무관한 "Cannot find type" 도미노. closure-`Binding(get:set:)` 를 `.fileExporter`/`.sheet`/Form chain 에 직접 | closure-Binding 버리고 plain `@State Bool` flag + non-Optional (sentinel) document state 로 hoist; 더 길면 `@ViewBuilder` section 분리, 또는 `ShareLink`+`Transferable` | `references/form-binding-typecheck.md` |
| **text input** — `List(selection:)` 이 iOS 에서 무동작 / `'init(_:selection:rowContent:)' is unavailable in iOS` | selection state 를 `@State var sel: T? = .x` (Optional) 로 + 읽는 곳마다 `sel ?? .x` 폴백; 공유 view 도 Optional 로 통일 | `references/list-selection-optional.md` |
| **view rendering** — stroke-only / `Color.clear` shape, hit area 가 그려진 선에만; 가운데·padding·점선 사이 안 눌림 | `.contentShape(.rect(cornerRadius:N))` (layout 후) + near-invisible `Color(white:0.5, opacity:0.001)` fill | `references/stroke-only-hittest.md` |
| **view rendering** — tint-on-tint chip / light tint 위 `.secondary` — 글자 안 보임 (teal/cyan/yellow/mint, light mode) | solid `phase.tint` capsule + white bold (A); `.primary` + `.semibold` body (B); `.regularMaterial` surface (C); ≥4.5:1 검증 | `references/tinted-chip-legibility.md` |
| **widgets** — Live Activity stale, `Activity.update(_:)` drop. 매 tick / 0.5s / 키 입력마다 push. "exceeded budget" | manager 하나로 `lastPushAt` + ~5초 debounce + deferred catch-up Task. 시간 표시는 self-ticking `Text(timerInterval:)` 에 위임. `staleDate` 길게 | `references/live-activity-debounce.md` |
| **widgets** — `Text(timerInterval:countsDown:)` 방향/멈춤/multi-line range cascade ("Missing argument label 'pauseTime'"), count-up `.distantFuture` | range 한 줄 / parens / 헬퍼 추출 (`static func elapsedRange(from:) -> ClosedRange<Date>`) + 24h finite upper bound + `countsDown:` 방향 확인 | `references/text-timerinterval.md` |
| **widgets** — `Image(systemName: "\(n).circle.fill")` n>50 — "No symbol named" + IconRendering / XPC 노이즈, 회색 placeholder | SF Symbols 숫자는 0–50 만 — 초과는 의미 기반 symbol (`trophy.fill`/`crown.fill`/`rosette`) 또는 ZStack(circle + Text) 직접 합성 | `references/sfsymbols-numeric-range.md` |
| **widgets** — widget 이 앱 대비 stale counter / value. mutation 후 즉시 안 보임. "바로 안 생긴다", "위젯이 앱이랑 다르다" | App Group `UserDefaults(suiteName:)` store + `@Observable` 에 `version: Int` + mutation wrapper (`version &+= 1`) + body 첫 줄 read, widget 쪽 `WidgetCenter.shared.reloadAllTimelines()` | `references/version-counter-bridge.md` |
| **native file export** — macOS 네이티브 save dialog / iOS Files 피커 띄우기, 한 코드 패스. "저장됐다 메시지 말고 native sheet" | generic `FileDocument` (인코딩된 `Data` 만) + `.fileExporter` + `Binding(get:set:)` isPresented; Cancel 은 `NSUserCancelledError` 조용히 무시; 2개 stack 이면 closure-Binding 대신 plain flag | `references/fileexporter-native-save.md` |

## Notes

- 한 area 안에서 증상은 자주 **연쇄**한다. **window**: TimelineView 폭주를 풀면 0×0 이 풀려도 윈도우가 안 뜨거나 (window-vs-windowgroup) 화면 밖 (offscreen-restore) 일 수 있음 — 하나 고치고 `assets/window_doctor.sh` 재측정. **text input**: inline `axis:.vertical` 을 쓰면 macOS Return-commit 으로 넘어가고 (texteditor-vs-textfield), `.fileExporter` 2개 stack 은 type-check timeout (form-binding-typecheck) 으로 이어짐. **widgets**: live-activity-debounce 의 회피책("시간 표시는 push 말고 self-ticking 위젯에 위임")이 곧 text-timerinterval 의 올바른 사용법.
- **Cross-area 연결**: form-binding-typecheck 의 ShareLink/macOS Save 한계는 fileexporter-native-save 로 이어지고, 둘 다 macOS sandbox 권한 (`../macos-native/references/sandbox-savepanel-entitlement.md`) 이 빠지면 NSSavePanel 이 silent fail.
- 0×0 의 두 원인을 가르는 핵심은 **CPU**: defaultsize 는 layout 결정 실패 (CPU idle), menubarextra-timelineview 는 무한 invalidation (CPU 100%).
- text input (3) 의 "Cannot find type" 은 *증상이지 원인 아님* — import 의심은 시간 낭비, 첫 에러 ("unable to type-check") 부터 푼다.
- view rendering: SwiftUI 는 *그려진 픽셀* 만 hit; `Color.clear` 는 hit area 0, positive alpha 면 살아남. legibility 는 light mode + LCD 로 검증 (dark/OLED 만 보지 말 것).
- 다른 skill 로 넘어가는 경계: Xcode/xcodegen/cross-platform modifier 빌드 문제는 `apple-build`, Swift 6 strict-concurrency 에러는 `swift6-concurrency`, NSPanel overlay / sandbox entitlement / NFD 파일명 등 AppKit/sandbox 는 `macos-native`, SwiftData 마이그레이션은 `swiftdata-add-field-migration`.
- 15 shards (5 area): window/menubar — defaultsize, menubarextra-timelineview, offscreen-restore, window-vs-windowgroup; text — texteditor-vs-textfield, inline-vs-sheet, form-binding-typecheck, list-selection-optional; rendering — stroke-only-hittest, tinted-chip-legibility; widgets — live-activity-debounce, text-timerinterval, sfsymbols-numeric-range, version-counter-bridge; export — fileexporter-native-save. 각 shard 는 self-contained (steps + code + failure table + notes 전체).
