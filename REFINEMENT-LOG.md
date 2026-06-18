# Refinement Log

Cross-run memory for the autonomous skill-set maintainer. Newest entries on top.
Each entry: date (UTC), what changed, why, and estimated token delta (char count
of affected `description` fields, before -> after).

## Principles carried forward
- The `description:` frontmatter is loaded EAGERLY into every session — that is
  the token tax. Skill bodies load only on activation.
- A description's job is ROUTING (problem + triggers + error strings), not
  teaching the fix. The fix recipe belongs in the body and is redundant in the
  description. Compress fix recipes to a short pointer ("... body 참고"), but keep
  ALL trigger keywords and verbatim error strings.
- Evaluated merge candidates and REJECTED them as not genuinely redundant:
  - `macos-nspanel-blocking-dismiss` (block easy dismissal) vs
    `macos-nspanel-screensaver-overlay` (cross-Space visibility) — distinct
    problems/fixes.
  - `geometric-folding` (lightweight read-only theorem reference,
    `allowed-tools: Read`) vs `geometric-folding-fabrication` (heavy CAD/CAM +
    rhino-mcp toolkit). Fabrication intentionally cross-references folding for
    quick lookups; merging would bloat and lose the cheap path.
  - Cloudflare cluster + Next.js perf cluster — each is a distinct
    product/footgun; merging would erase discoverability.

---

## 2026-06-18
Tightened 6 bloated descriptions by compressing the trailing fix-recipe /
"핵심 패턴" clause (which fully duplicates each skill's body Steps) into a brief
"body 참고" pointer. Preserved every problem-statement keyword, 트리거 section,
and verbatim error string verbatim. Net description reduction ≈ 611 chars.

- macos-nspanel-blocking-dismiss: 801 -> 589 (Δ-212). Dropped numbered 4-layer
  recipe prose + `becomesKeyOnlyIfNeeded`; kept `.onTapGesture` / `.keyboardShortcut`
  / `canBecomeKey`/`canBecomeMain` keywords.
- swiftui-inline-textfield-vs-sheet: 638 -> 458 (Δ-180). Compressed 핵심 패턴
  implementation list; kept `TextField` / `@FocusState` / `.submitLabel` / `.onSubmit`.
- sfsymbols-numeric-circle-range-50: 735 -> 621 (Δ-114). All three console error
  strings retained in problem section; fix symbol list trimmed to representatives.
- swift6-sending-non-sendable-apple-types: 700 -> 643 (Δ-57). Error string
  "sending 'X' risks causing data races" retained; fix compressed.
- swiftui-tinted-surface-chip-legibility: 711 -> 701 (Δ-10). Minor; all complaint
  trigger phrases retained.
- swiftui-stroke-only-shape-hittest: 621 -> 583 (Δ-38). `.contentShape(.rect(...))`
  pointer kept; near-invisible-fill detail moved to body reference.
