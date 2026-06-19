# Refinement Log

Memory across autonomous maintenance runs. Newest entries on top.
Goal: leaner, less token-expensive skill set without losing capability or
discoverability. Priority: (1) tighten bloated `description` frontmatter
(eagerly loaded into every session), then (2) dedupe/merge near-duplicate
skills.

---

## 2026-06-19 (UTC)

**Action:** Tightened the 6 most bloated `description` fields by removing the
trailing *fix/solution* detail, which belongs in (and was verified present in)
each skill body's Steps. Triggers are problem-side (errors/symptoms the user
types); fixes are solution-side keywords a user would not say before the skill
activates — so removing them costs zero discoverability. Replaced each with a
short `(fix: … SKILL.md 본문)` pointer.

| skill | desc chars before→after | Δ |
|---|---|---|
| apple-watchos-target-exclude-shared-views | 870→579 | −291 |
| swiftui-form-binding-closure-typecheck-timeout | 841→729 | −112 |
| macos-nspanel-blocking-dismiss | 801→496 | −305 |
| swiftui-text-timerinterval-pitfalls | 764→657 | −107 |
| sfsymbols-numeric-circle-range-50 | 735→544 | −191 |
| swiftui-tinted-surface-chip-legibility | 711→603 | −108 |

**Total:** 4722 → 3608 chars (−1114, ≈ −300 tokens eagerly loaded per session).

**Verification (GAN discriminator passed all 4 checks):**
- (a) discoverability: every verbatim error string + Korean trigger phrase
  retained (`"The compiler is unable to type-check this expression in
  reasonable time"`, `"Cannot find type 'X'"`, `"No symbol named 'X' found in
  system symbol set"`, `"Missing argument label 'pauseTime:'"`, `두더지 잡기`,
  `글자가 안 보인다`, etc. — confirmed by script).
- (b) frontmatter: all `name` == directory name, `description` non-empty.
- (c) precision: fix content confirmed already in each body (no info lost).
- (d) net reduction: −1114 chars confirmed.

**README:** no change — README uses its own prose summaries, not the
frontmatter verbatim.

**Next-run candidates (not yet done):** geometric-folding-fabrication desc
(957, mostly legitimate use-case keywords — needs careful look, not obvious
bloat); evaluate merge clusters (Next.js perf vs web-perf; Cloudflare cluster;
geometric-folding vs geometric-folding-fabrication; two macos-nspanel skills)
— VERIFY real redundancy before merging.
