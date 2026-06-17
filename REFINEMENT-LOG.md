# Refinement Log

Memory across autonomous maintainer runs. Newest entries on top. Each run:
tighten bloated `description` frontmatter (the eagerly-loaded token tax) and/or
merge genuinely redundant skills, without losing trigger keywords, verbatim
error strings, or technical content.

---

## 2026-06-17 (UTC)

**Action:** Tightened the `description` frontmatter of 6 of the most bloated
skills by removing the trailing fix-recipe sentence (`한 줄 fix — …` /
`올바른 반응 — …`). These tails were pure solution detail already reproduced
verbatim in each skill's body (`## Steps` / `## Trigger`), so they add eager
token cost on every session without aiding skill selection. All domain context,
trigger phrases, user-quote signals, and verbatim error strings were preserved.

**Changes (description char count before → after):**
- `macos-nspanel-blocking-dismiss` 801 → 451
- `swiftui-text-timerinterval-pitfalls` 764 → 638
- `sfsymbols-numeric-circle-range-50` 735 → 525
- `swiftui-tinted-surface-chip-legibility` 711 → 584
- `swift6-sending-non-sendable-apple-types` 700 → 509
- `sourcekit-stale-no-such-module` 739 → 637

**Total:** 4450 → 3344 chars (−1106, ≈ −300 tokens eagerly loaded every session).

**Discriminator pass:** (a) all trigger keywords + verbatim error strings
retained (checked programmatically); (b) frontmatter valid, name == dir,
description non-empty; (c) no technical meaning lost — fixes live in bodies;
(d) net reduction confirmed.

**Notes for next run:**
- 23 skills' frontmatter fails *strict* PyYAML parse because descriptions are
  unquoted plain scalars containing `: ` (e.g. `systemName: `). Claude Code's
  loader is lenient (reads to the closing `---`), so this is latent, not broken.
  Do NOT mass-quote as a "fix" — it's churn with no token win and risk of
  changing the trigger surface.
- `geometric-folding-fabrication` (889) is the longest description but is almost
  entirely a "Use for …" use-case enumeration = discoverability surface. Do NOT
  trim it; cutting would lose trigger keywords.
- Remaining fix-tail trim candidates (same safe pattern, not yet done):
  `apple-watchos-target-exclude-shared-views` (keep `Project.yml`/xcodegen/
  `excludes` keywords if trimming), `swiftui-form-binding-closure-typecheck-timeout`,
  `swiftui-stroke-only-shape-hittest`, `swiftui-inline-textfield-vs-sheet`,
  `swift6-appintent-static-let`, `xcstrings-python-batch-edit`.
- Merge clusters evaluated, NOT merged (not true duplicates): geometric-folding
  (theorem lookup) vs geometric-folding-fabrication (CAD/CAM + fabrication) are
  complementary; the two macos-nspanel skills target different problems
  (deliberate-dismiss vs all-Space screensaver overlay).
