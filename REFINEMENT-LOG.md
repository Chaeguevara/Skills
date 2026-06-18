# Refinement log

Memory across autonomous maintainer runs. Each entry: date (UTC), changes,
reasoning, estimated token delta (before→after char count of affected
`description` fields). Priority: (1) tighten bloated eagerly-loaded
`description` frontmatter, then (2) dedupe/merge genuinely redundant skills.

---

## 2026-06-18

**Action:** Tightened the 6 most bloated `description` fields. Each had a full
fix-recipe duplicated verbatim from its SKILL.md body — body content that loads
only on activation, so its presence in the eagerly-loaded description was pure
token tax. Trimmed prose, glosses, illustrative example filenames, and
duplicated mechanism explanations. Preserved EVERY verbatim error string, user
phrase (Korean kept as-is), modifier/API name, and the fix gist.

| Skill | before→after | Δ chars |
|---|---|---|
| apple-watchos-target-exclude-shared-views | 870→711 | −159 |
| swiftui-form-binding-closure-typecheck-timeout | 841→705 | −136 |
| macos-nspanel-blocking-dismiss | 801→652 | −149 |
| swiftui-text-timerinterval-pitfalls | 764→692 | −72 |
| sourcekit-stale-no-such-module | 739→629 | −110 |
| swiftui-tinted-surface-chip-legibility | 711→608 | −103 |

**Total:** 4726 → 3997 chars (−729, ~15.4%; roughly 180–240 tokens saved per
session load).

**Discriminator (GAN) verdict:** kept. (a) all trigger keywords/error strings/
user phrases retained — verified per skill; (b) frontmatter parses, name==dir,
description non-empty for all 6; (c) every fix still stated, only terser;
(d) net reduction confirmed.

**Next-run candidates (still bloated, not yet touched):**
geometric-folding-fabrication (889, mostly discoverability keywords — trim with
care), sfsymbols-numeric-circle-range-50 (735), swift6-sending-non-sendable-
apple-types (700), xcstrings-python-batch-edit (674), adsense-content-approval-
strategy (669), swiftui-inline-textfield-vs-sheet (638). Merge clusters
evaluated but NOT yet acted on — verify real redundancy first.
