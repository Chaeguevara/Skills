# CONSOLIDATION — repo-wide skill integration loop

> Driven by 2hr cron `4176f67e`. **On resume:** read this file → first unchecked `[ ]` in §Queue →
> do it → check off → log. One topic-integration per fire; commit atomically.

## Policy (user, 2026-06-19 — supersedes the earlier "0 merges" stance)

1. **If skills can be categorized under a topic → integrate them into one topic skill.**
2. **Orphan = a skill that is *only* a `SKILL.md`** (no `references/`, no `assets/`). If short enough,
   fold it into a topic skill alongside its siblings.
3. **Develop each topic skill** with `references/` shards (one per former orphan) **and a script**
   (`assets/`) so the topic is **repeatable + consistent** — the consulting-deck-craft / wrangler model.

Trigger precision (the earlier Haiku concern) is preserved INSIDE the topic skill: the router
`description` enumerates every sub-symptom (EN+KO) so Haiku still matches, and the body routes
symptom → the right `references/<former-skill>.md` shard. So integration ≠ losing precision.

## Integration recipe (apply to every topic)

1. New dir `<topic>/`. `SKILL.md` = router: frontmatter `description` lists ALL member symptoms +
   discriminators (so Haiku picks the topic), body = a symptom→shard routing table + "run the script first".
2. `references/<former-skill>.md` per member — move the fix content (preserve every fix; trim only true dup).
3. `assets/<topic>_doctor.(sh|py)` — extract the repeated diagnostic/mechanic the members share into ONE
   script (repeatable + consistent). Add a script only where there's a real shared mechanic; don't force one.
4. `git rm -r` the old member dirs (reversible via git). Verify: frontmatter valid, shards exist, script `bash -n`/runs.
5. Atomic commit per topic.

## Classification (2026-06-19): 48 orphans, 21 developed

DEVELOPED (have refs/assets — mostly stay as own topic, may absorb orphans): consulting-deck-craft,
wrangler(16), cloudflare(63), agents-sdk(19), turnstile-spin(6), durable-objects(3), workers-best-practices(2),
sandbox-sdk(2), cloudflare-email-service(5), geometric-folding(+ref), geometric-folding-fabrication(+6),
click-anchor-similarity, data-go-kr-api-quirks, tier-grading-system, ssg-determinism, obsidian-knowledge,
nextjs-{search-params-ssg,adsense-script,static-route-bundle,cls-korean-fonts}, rsc-client-prop-shape.

## Integration queue (ranked; one per fire)

- [x] **INT-1 `swiftui-macos-window`** ← swiftui-window-defaultsize, swiftui-window-offscreen-restore-fix,
  swiftui-window-vs-windowgroup-menubarextra, swiftui-menubarextra-no-timelineview.
  Script: `window_doctor.sh` (CGWindowList bounds probe + plist `NSWindow Frame` reader — both duplicated
  across the members). Discriminators: defaultsize=0×0 CPU-normal · menubarextra=0×0 + CPU100% + TimelineView ·
  offscreen=normal-size-but-off-screen(external monitor) · window-vs-windowgroup=window won't open after relaunch. ✅ iter (this fire)
- [x] **INT-2 `swiftui-text-input`** ← swiftui-texteditor-vs-textfield-macos, swiftui-inline-textfield-vs-sheet,
  swiftui-form-binding-closure-typecheck-timeout, swiftui-list-selection-ios-optional.
  Script: `text_input_lint.sh` (greps Swift source for all 4 pitfalls). 4→1, renames clean. ✅
- [x] **INT-3 `macos-native`** ← macos-nspanel-blocking-dismiss, macos-nspanel-screensaver-overlay,
  macos-app-launch-diagnosis, macos-sandbox-savepanel-entitlement, macos-nfd-korean-filenames.
  Script: `macos_app_doctor.sh` (ps/sample/CGWindowList/screencapture). 5→1, renames clean. ✅
- [x] **INT-4 `apple-build`** ← xcodegen-share-files-widget-extension, xcodebuild-developer-dir-override,
  sourcekit-stale-no-such-module, apple-watchos-target-exclude-shared-views, swiftui-cross-platform-conditional-modifiers.
  Script: `build_doctor.sh` (xcode/sdks/stale subcommands). 5→1, cross-topic wiki-links repointed. ✅
- [x] **INT-5 `swift6-concurrency`** ← swift6-appintent-static-let, swift6-sending-non-sendable-apple-types.
  Script: `swift6_doctor.sh` (intents/sending subcommands). 2→1, inline build (git mv), wiki-links repointed. ✅
- [x] **INT-6 `apple-widgets`** ← live-activity-update-budget-debounce, swiftui-text-timerinterval-pitfalls,
  sfsymbols-numeric-circle-range-50, swiftui-version-counter-store-bridge.
  Script: `widget_lint.sh` (4 pitfalls). 4→1. ✅ — swiftdata + xcstrings left standalone (INT-16/17, queue bottom).
- [x] **INT-7 `swiftui-rendering`** ← swiftui-stroke-only-shape-hittest, swiftui-tinted-surface-chip-legibility.
  Script: `swiftui_view_lint.sh` (hit-test + tint-contrast). 2→1, inline (git mv). ✅ — fileexporter-native-save deferred → INT-18 (fold into macos-native, save-panel sibling).
- ~~INT-8 `nextjs-performance`~~ — **DELETED** (user dropped all nextjs+cloudflare skills, 2026-06-19). web-perf went with it (per user).
- ~~INT-9 `nextjs-bundle`~~ — nextjs members deleted. Survivors `feature-flag-removal` + `ssg-determinism` are general (not nextjs) → standalone for now.
- ~~INT-10 `nextjs-adsense-seo`~~ — nextjs members deleted. Survivor `adsense-content-approval-strategy` (cross-project content strategy) → standalone.
- [ ] **INT-11 `web-maps`** ← leaflet-marker-hitbox, kakao-map-client-nav-relayout.
- [ ] **INT-12 `data-ingestion`** ← data-go-kr-api-quirks, bulk-data-via-script-not-tokens, external-content-citation-policy.
- [ ] **INT-13 `obsidian-vault`** ← obsidian-knowledge, obsidian-daily, mit-ocw-vault.
- [ ] **INT-14 `authoring`** ← writing-tone-personal, docs-toc-shards-style, git-commit-message-quality.
- [x] **INT-15 → `design-policy`** ← tailwind-v4-theme-bridge, mobile-header-info-architecture, click-anchor-similarity, design-feedback-checkpoint. 4→1 (renamed frontend-ui → design-policy per user). ✅
- [x] **INT-18 fileexporter** → folded into **swiftui** (not macos-native — it's a SwiftUI `.fileExporter` concern). ✅
- [x] **INT-16 swiftdata** → folded into **macos-native** (runtime/data). ✅
- [x] **INT-17 xcstrings** → folded into **macos-native** (not a separate apple-localization). ✅
- Swift mid-level topics (INT-1..7) further merged into 3: swiftui / apple-build / macos-native. ✅

KEEP STANDALONE (already a topic / too big to be an orphan): consulting-deck-craft, tier-grading-system,
geometric-folding(+fabrication). [cloudflare-family + turnstile-spin DELETED 2026-06-19 per user.]

## State
- **Skill count: 22.** 69 → 47 (INT-1..8) → 32 (deleted 15 nextjs+cloudflare) → **22** (Swift 7→3 + design-policy).
- **Swift consolidation (2026-06-19, user "integrate swift things" → 3 topics):** `swiftui` (window+text+rendering+widgets+fileexporter, 15 shards) · `apple-build` (+swift6, 7 shards) · `macos-native` (+swiftdata+xcstrings, 7 shards). Plus `design-policy` ← tailwind + click-anchor + mobile-header + design-feedback (was INT-15).
- **Next:** INT-11 `web-maps` (leaflet + kakao-map). Remaining: INT-11, INT-12 data-ingestion, INT-13 obsidian-vault, INT-14 authoring.

## Log (newest first)
- **Swift+design consolidation (2026-06-19, user):** "integrate swift things" → 3-topic merge (4 parallel
  agents, filesystem-only, atomic commits): swiftui (4 topics + fileexporter → 15 shards + 4 scripts),
  apple-build (+swift6 → 7 shards), macos-native (+swiftdata+xcstrings → 7 shards). Plus design-policy
  (tailwind+click-anchor+mobile-header+design-feedback → 4 shards). 32 → 22 skills. All routers YAML-valid.
- **Deletion (2026-06-19, user):** "don't need nextjs and cloudflare skills anymore" → git rm'd 15 skills
  (7 nextjs + 7 cloudflare + turnstile-spin; web-perf deleted with nextjs-performance, both confirmed).
  47 → 32 skills. Queue INT-8/9/10 retired; survivors feature-flag-removal, ssg-determinism,
  adsense-content-approval-strategy stay standalone. No dangling cross-links into deleted skills.
- **Iter 9 (2026-06-19, 2hr cron):** INT-8 `nextjs-performance` — web-perf hub + 3 nextjs perf orphans
  → 1 topic + 5 shards (folded cls reference.md) + 2 kept scripts (check-polyfills, check-fonts). Route
  table keyed by exact Lighthouse wording = the flag→fix mapper.
- **Iter 8 (2026-06-19, dynamic tick):** INT-7 `swiftui-rendering` — 2 view-layer skills
  (stroke-only-hittest, tinted-chip-legibility) → 1 topic + 2 shards + `swiftui_view_lint.sh`. Inline
  (git mv). Fixed queue ordering: moved LOW-pri INT-16/17 + new INT-18 (fileexporter→macos-native) to bottom.
- **Iter 7 (2026-06-19, dynamic tick):** INT-6 `apple-widgets` — 4 widget/LiveActivity skills
  (live-activity-debounce, text-timerinterval, sfsymbols-numeric, version-counter-bridge) → 1 topic +
  4 shards + `widget_lint.sh`. swiftdata + xcstrings left standalone (own topics, queued INT-16/17).
- **Iter 6 (2026-06-19, dynamic tick):** INT-5 `swift6-concurrency` — 2 skills (appintent-static-let,
  sending-non-sendable) → 1 topic + 2 shards + `swift6_doctor.sh`. Built inline (git mv), frontmatter
  stripped from shards, wiki-links repointed to apple-build / macos-native shards.
- **Iter 5 (2026-06-19, 2hr cron):** INT-4 `apple-build` — 5 Xcode/build skills (xcodegen-share,
  developer-dir, sourcekit-stale, watchos-exclude, cross-platform-modifiers) → 1 topic + 5 shards +
  `build_doctor.sh`. Cross-topic wiki-links (to swiftui-text-input / swiftui-macos-window) repointed.
- **Iter 4 (2026-06-19, dynamic tick):** INT-3 `macos-native` — 5 macOS skills (nspanel x2, app-launch,
  savepanel-entitlement, nfd-filenames) → 1 topic + 5 shards + `macos_app_doctor.sh`. Renames clean.
- **Iter 3 (2026-06-19, dynamic tick):** INT-2 `swiftui-text-input` — 4 text-input/form-binding skills
  → 1 topic + 4 shards + `text_input_lint.sh`. Renames clean, fixes preserved.
- **Iter 2 (2026-06-19):** Received topic-integration policy (supersedes "0 merges"). Classified 48
  orphans / 21 developed. Built the queue (15 integrations). Executed INT-1 `swiftui-macos-window`
  (4 window/menubar skills → 1 topic skill + 4 shards + window_doctor.sh).
- **Iter 1 (2026-06-19):** Mapped 69 skills (18 agents). Original verdict was 0-merges; SUPERSEDED by
  the new policy. Executed P1.1 wrangler 818→215 (still valid — kept). Raw cluster map retained below as reference.

## Doctrine (don't relitigate)
- Topic > orphan: a SKILL.md-only short skill belongs inside a topic skill, not alone.
- Preserve trigger precision via the router description (enumerate every member symptom EN+KO).
- Develop with references/ shards + a script; preserve every fix (move, don't delete).
- One topic per fire; commit atomically; keep this file current for resume.
