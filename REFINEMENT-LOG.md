# Refinement log

Memory across autonomous maintenance runs. Each entry: what changed, why, and
the estimated token delta (before→after description char counts). Never undo or
oscillate a prior run's change unless it was clearly wrong.

## 2026-06-18 (UTC)

First run — established this log. Tightened the `description:` frontmatter of 6
of the most bloated skills. In each, the eagerly-loaded description embedded the
full **"한 줄 fix / 진짜 fix — ..."** solution (often with literal code). That
solution is NOT a trigger surface — it already lives verbatim in the body's
Steps / Failure table — so trimming it from the description loses no
discoverability. EVERY trigger keyword, user-quote, file pattern, and verbatim
error string was preserved untouched.

| Skill | desc chars (before→after) | Δ |
|---|---|---|
| apple-watchos-target-exclude-shared-views | 1152→881 | -271 |
| macos-nspanel-blocking-dismiss | 1161→861 | -300 |
| swift6-sending-non-sendable-apple-types | 838→748 | -90 |
| xcstrings-python-batch-edit | 970→842 | -128 |
| swiftui-texteditor-vs-textfield-macos | 822→669 | -153 |
| swiftui-stroke-only-shape-hittest | 893→827 | -66 |

Total ≈ -1008 chars (~250–350 tokens) saved from eager-load context.

Verbatim error strings explicitly kept: `"sending 'X' risks causing data
races"`, the watchOS modifier-unavailable cluster names, the whack-a-mole quote
("popover 안 되네, 이번엔 segmented, 다음엔 fileImporter..."), the macOS NSPanel
user-feedback quotes, the "엔터 안 먹는다" complaints, the stroke-hittest
complaints, and the xcstrings separator detail.

### Candidates noted for future runs (NOT yet acted on)
- More bloated descriptions to tighten next: docs-toc-shards-style,
  sfsymbols-numeric-circle-range-50, swiftui-form-binding-closure-typecheck-timeout,
  swiftui-text-timerinterval-pitfalls, swiftui-tinted-surface-chip-legibility,
  live-activity-update-budget-debounce, swiftui-inline-textfield-vs-sheet,
  swiftdata-add-field-migration (all carry a removable fix-clause in the desc).
- Merge clusters to VERIFY (do not merge merely-related skills):
  - geometric-folding vs geometric-folding-fabrication — folding looks like a
    subset/reference of fabrication; check for genuine redundancy.
  - macos-nspanel-blocking-dismiss vs macos-nspanel-screensaver-overlay — both
    NSPanel overlays but DIFFERENT intents (forced-dismiss vs all-spaces
    screensaver-level); likely NOT mergeable.
  - Cloudflare cluster + Next.js perf cluster — large reference skills, verify
    before touching.
