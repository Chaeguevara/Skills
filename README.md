# Skills

Claude Code skills for persistent knowledge and automation across every session.

## Reference / domain knowledge

### `geometric-folding`
Reference knowledge base for mathematical and computational origami. Loaded automatically when any session touches folding theory.

Covers: Maekawa's theorem (`|M−V|=2`), Kawasaki's theorem (alternating angles), local foldability conditions, local foldability graphs (LFG), degree-4 vertices, layer ordering, global flat-foldability (NP-hardness), tree method, box pleating, and rigid origami.

Files: `SKILL.md`, `theorems-deep.md`

---

### `obsidian-knowledge`
Captures knowledge into the Obsidian PARA vault as a properly formatted markdown note with wiki-links to related existing notes.

Triggers on: "save this", "add this to my vault", "create a note for this", "take notes on", or pasted content to preserve.

Files: `SKILL.md`, `frontmatter-patterns.md`, `vault-index.md`

---

### `obsidian-daily`
Creates today's daily note in the Obsidian PARA vault (`00.Inbox/YYYY-MM-DD.md`). Reports the path if the note already exists; otherwise creates it from a lean template.

Files: `SKILL.md`

## Web / Next.js gotchas (general)

These capture footguns I've stepped on more than once. Each is a self-contained `SKILL.md` with reproducer + fix.

### `nextjs-adsense-script`
Add Google AdSense to a Next.js App Router site without breaking the `data-nscript` validator. Use raw `<script>` JSX or lazy DOM injection — never `next/script` directly.

### `nextjs-search-params-ssg`
Read `?foo=bar` query params in a fully static page without breaking SSG. `useSearchParams()` requires a Suspense boundary; use `window.location.search` in `useEffect` for cosmetic flags.

### `nextjs-cls-korean-fonts`
Fix Cumulative Layout Shift caused by Korean web fonts loaded via `next/font/google`. `display: "optional"` + `preload: false` eliminates the swap-driven reflow.

### `ssg-determinism`
Pre-compute clusters / samples / rankings at build time without breaking deterministic builds. Replace `Math.random` with seeded RNG or max-min-distance init.

### `rsc-client-prop-shape`
Decide what shape of data to send from a Next.js Server Component to a Client Component. Project to compact form before passing — large props inflate the page HTML and hurt LCP.

### `nextjs-og-image-metadata`
Avoid the `generateImageMetadata` footgun in dynamic OG image routes. If misused, every page in `[id]/opengraph-image.tsx` gets `<meta og:image>` tags for ALL siblings — RSC payload bloats 5–10×. Includes a scanner.

### `nextjs-browserslist-turbopack`
Force modern-target browser compilation in Next 16 + Turbopack. `package.json` `browserslist` is silently ignored; use `.browserslistrc` to drop ~14KB of legacy method polyfills. Includes a polyfill scanner.

### `nextjs-preconnect-strategy`
Decide where to put `<link rel="preconnect">` in App Router — root layout vs per-page. Avoids "Unused preconnect" / ">4 preconnects" Lighthouse warnings. Covers the silent-killer crossorigin mismatch (preconnect's `crossOrigin` must match the actual fetch's mode) + preconnect vs dns-prefetch trade-off.

### `nextjs-conditional-feature-bundling`
Chunk-split conditional features (`?beta=1`, modals, admin panels) so they only download when triggered. Components via `next/dynamic`, libraries via `import()` inside `useEffect`. Includes a scanner for static-import + conditional-render candidates.

### `bulk-data-via-script-not-tokens`
대량 데이터(공공 API, 엑셀, CSV, 페이지네이션 응답)를 토큰으로 처리하지 않고 데이터 구조를 이해한 뒤 스크립트로 옮기는 패턴. probe → script → metrics-only report. 한글 정규화, 페이지네이션, 매칭 폴백 체인 포함.

---

## Apple platforms — SwiftUI / iOS / macOS / watchOS gotchas

Cadence (timer) 프로젝트에서 부딪힌 실제 시행착오들. 각각 increased self-containment + 구체적 reproducer + fix.

### macOS SwiftUI 윈도우 빌드/구동 이슈

- **`macos-app-launch-diagnosis`** — "앱이 안 뜬다" / "메모리 문제 같다" 같이 모호한 증상을 좁히는 명령어 워크플로우 (`ps`, `sample`, `CGWindowList`, `screencapture -D`). 다른 5개 macOS 스킬의 입구.
- **`swiftui-menubarextra-no-timelineview`** — `MenuBarExtra` 라벨 안에 `TimelineView(.periodic(by: 1))` 쓰면 macOS 26 SwiftUI 가 `MenuBarExtraController.updateButton` 무한 루프 → 100% CPU + 메인 윈도우 0×0.
- **`swiftui-window-vs-windowgroup-menubarextra`** — `Window` + `MenuBarExtra` 조합은 state restoration 때문에 윈도우가 안 열림. `WindowGroup` 으로 바꾸기.
- **`swiftui-window-offscreen-restore-fix`** — 외부 모니터에 떠있던 saved frame 이 모니터 분리/꺼짐 후에도 복원돼서 윈도우가 안 보임. `NSViewRepresentable` + `Timer` 폴링으로 `NSScreen.main` 위로 재배치.
- **`swiftui-window-defaultsize`** — 컨텐트의 `.frame(idealWidth:idealHeight:)` 는 윈도우 사이즈 결정에 무력. Scene-level `.defaultSize(width:height:)` 필수.

### Swift 6 / AppIntents / Widget extension

- **`swift6-appintent-static-let`** — Swift 6 strict concurrency 에서 `AppIntent.title` / `description` / `openAppWhenRun` 같은 `static var` 는 컴파일 에러. 전부 `static let` 으로.
- **`swift6-sending-non-sendable-apple-types`** — Apple framework 의 non-Sendable 타입 (`Activity<T>`, `[String: Any]`, `WCSession` 등) 을 actor boundary 너머로 보낼 때 "sending 'X' risks data races" 에러. `@retroactive @unchecked Sendable` extension 또는 `@unchecked Sendable Box` 패턴.
- **`xcodegen-share-files-widget-extension`** — Widget extension 이 메인 앱의 `App/Shared/` 타입을 못 본다. xcodegen `Project.yml` 에서 extension 타겟 sources 에 개별 파일 명시.
- **`swiftui-list-selection-ios-optional`** — iOS / iPad 의 `List(_:selection:)` single-select 는 `Binding<Element?>` 만 받음. macOS 에서 복붙한 `Binding<Element>` 는 "init unavailable in iOS" 에러.
- **`swiftui-cross-platform-conditional-modifiers`** — `textInputAutocapitalization` (iOS-only), `textFieldStyle(.roundedBorder)` (not watchOS), `popover` (not watchOS), `keyboardShortcut` (non-Optional KeyEquivalent) 등 modifier 가 platform 마다 unavailable 일 때 한 줄만 `#if os(...)` 로 conditional. 더 복잡한 케이스는 ViewModifier 추출.
- **`swiftui-version-counter-store-bridge`** — `@Observable` 아닌 protocol-backed store 의 mutation 을 SwiftUI view 가 react 못 할 때, `@Observable` AppModel 에 version counter 두고 mutation wrapper 에서 bump + view body 첫 줄에 read 로 dependency 등록.

### macOS 시스템 통합

- **`macos-nspanel-screensaver-overlay`** — 모든 앱 위에 모든 Space 에서 보이는 일시적 alert/overlay. `NSPanel` + `.level = .screenSaver` + `.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]`. UNUserNotification 으로 부족한 "지금 봐야 한다" 케이스.

### Xcode 빌드 도구

- **`xcodebuild-developer-dir-override`** — `xcode-select` 가 CommandLineTools 면 `xcodebuild` 가 거부. `sudo` 대신 `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild ...` 로 명령 단위 우회.

---

## Structure

Each skill is a directory containing `SKILL.md` (frontmatter + body). Some skills also bundle reference scripts/templates that the body links to:

```
skills/
├── data-go-kr-api-quirks/
│   ├── SKILL.md
│   ├── probe-endpoint.sh        # bash probe for /info /list /v1 path discovery
│   └── ingest-skeleton.mts      # reusable TS ingest with pagination + matching
├── tier-grading-system/
│   ├── SKILL.md
│   └── calibrate-thresholds.mjs # feed scores → recommend S/A/B/C/D thresholds
├── click-anchor-similarity/
│   ├── SKILL.md
│   └── example-implementation.ts  # cosine similarity + autoWeights + rank
├── nextjs-static-route-bundle/
│   ├── SKILL.md
│   └── route-template.ts        # copy-paste route handler + client fetch
└── ...                          # other skills (markdown only when self-contained)
```

When a skill has a "Bundled tool" callout near the top of its SKILL.md, that means it ships with reusable scripts. Single-md skills are self-contained patterns where the inline code snippet is enough.
