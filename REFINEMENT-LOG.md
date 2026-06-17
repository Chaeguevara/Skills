# Refinement log

Memory across autonomous maintenance runs. Newest entries at the top.
Each run: tighten bloated `description` frontmatter (eagerly loaded → real
token tax) and/or merge genuine near-duplicate skills, without losing trigger
keywords, verbatim error strings, or technical precision.

---

## 2026-06-17 (UTC)

**Action:** Tightened the `description` frontmatter of 6 of the most bloated
skills by removing trailing fix-step prose that is already fully present in
each skill's body (`## Steps`). Bodies load only on activation, so duplicating
the fix recipe in the eagerly-loaded description is pure token tax. Every
trigger phrase and verbatim error string was preserved; descriptions now point
to "본문" (the body) for the fix.

| skill | before | after | Δ chars |
|---|---|---|---|
| macos-nspanel-blocking-dismiss | 801 | 570 | −231 |
| apple-watchos-target-exclude-shared-views | 870 | 683 | −187 |
| sourcekit-stale-no-such-module | 739 | 669 | −70 |
| swiftui-text-timerinterval-pitfalls | 764 | 696 | −68 |
| swiftui-form-binding-closure-typecheck-timeout | 841 | 787 | −54 |
| swiftui-tinted-surface-chip-legibility | 711 | 666 | −45 |

Total: 4726 → 4071, **−655 chars (~165 tokens)** off every session's eager
description load. Validated: all frontmatter parses, `name` == directory name,
descriptions non-empty.

**Notes for next run:**
- Total description budget at run start: 30,882 chars across 68 skills.
- Remaining bloated descriptions with body-duplicated fix prose still to trim:
  `geometric-folding-fabrication` (889 — but it's a merge candidate, mostly
  trigger keywords not fix prose; leave for merge eval), `sfsymbols-numeric-
  circle-range-50` (735, has "한 줄 fix —" tail), `swift6-sending-non-sendable-
  apple-types` (700), `xcstrings-python-batch-edit` (674),
  `adsense-content-approval-strategy` (669), `swiftui-inline-textfield-vs-sheet`
  (638), `swift6-appintent-static-let` (627), `swiftui-stroke-only-shape-
  hittest` (621). Check each body has the fix before trimming.
- Merge clusters NOT yet evaluated: Next.js perf cluster vs `web-perf`;
  Cloudflare cluster (cloudflare/durable-objects/workers-best-practices/
  wrangler/agents-sdk/sandbox-sdk); `geometric-folding` vs
  `geometric-folding-fabrication`; the two `macos-nspanel-*` skills. VERIFY real
  redundancy before merging — these looked related but distinct on first pass.
