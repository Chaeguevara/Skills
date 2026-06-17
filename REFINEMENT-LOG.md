# Refinement log

Memory across autonomous maintenance runs. Newest entries first. Each run
does ONE bounded improvement (tighten a small batch of bloated `description`
fields, or merge one near-duplicate cluster) and records it here so future
runs don't oscillate or undo prior work.

## 2026-06-17 (UTC) — Trim fix-recipe tails from 6 bloated descriptions

The `description:` frontmatter loads eagerly into every session, so it is the
real token tax; skill bodies load only on activation. The 6 most bloated
descriptions each embedded a full *fix recipe* (solution code/steps) that
duplicates content already present in the skill body. Discovery is driven by
symptoms + verbatim error strings, not by the fix — so the fix recipe is pure
eager-context waste. Trimmed each fix tail to a one-line pointer ("...(본문)")
while preserving EVERY trigger keyword, user phrase, and verbatim error
string. Verified each fix remains in the body before trimming.

| Skill | desc chars before → after |
|---|---|
| apple-watchos-target-exclude-shared-views | 870 → 628 |
| swiftui-form-binding-closure-typecheck-timeout | 841 → 796 |
| macos-nspanel-blocking-dismiss | 801 → 605 |
| swiftui-text-timerinterval-pitfalls | 764 → 694 |
| sourcekit-stale-no-such-module | 739 → 681 |
| sfsymbols-numeric-circle-range-50 | 735 → 611 |

Total: 4750 → 4015 chars (−735, ~15% of these descriptions; ~180 tokens
saved from every session's eager context).

Error strings explicitly re-verified present after trim: "The compiler is
unable to type-check this expression in reasonable time", "Cannot find type
'X'", "Missing argument label 'pauseTime:'", "PartialRangeThrough<Date> to
Date", "No such module 'WatchKit'/'CoreNFC'", "No symbol named 'X' found in
system symbol set", "unable to load binary archive for shader library".

No skills merged this run. Frontmatter validated: name == dir, description
non-empty for all 6 touched files.

### Candidate work for future runs
- More bloated descriptions remain (geometric-folding-fabrication 889 is
  keyword-dense reference — low-value to trim; swiftui-tinted-surface-chip
  711, swift6-sending-non-sendable 700, adsense-content-approval 669, etc.
  still carry fix tails worth trimming).
- Merge clusters to EVALUATE (verify real redundancy first): Next.js perf
  cluster vs web-perf; Cloudflare cluster (cloudflare/durable-objects/
  workers-best-practices/wrangler/agents-sdk/sandbox-sdk); geometric-folding
  vs geometric-folding-fabrication; the two macos-nspanel skills.
