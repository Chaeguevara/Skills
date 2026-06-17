# Refinement log

Memory across autonomous-maintainer runs. Each entry: what changed, why, and
the estimated token delta (description char counts, since `description:` is the
eagerly-loaded token tax in every session).

---

## 2026-06-17 12:11 UTC

**Action:** Tightened the 6 most bloated `description` fields. Each had the full
fix recipe (code/steps) inlined into the eagerly-loaded description, even though
that detail already lives verbatim in the body's Steps/Failure/Notes sections.
Trimmed the solution recipes to a brief "(body 참조)" pointer while preserving
EVERY trigger keyword, user phrase, modifier name, file pattern, and verbatim
error string (the actual selection-trigger surface).

| Skill | before→after chars | delta |
|---|---|---|
| macos-nspanel-blocking-dismiss | 1161→800 | -361 |
| apple-watchos-target-exclude-shared-views | 1152→895 | -257 |
| swiftui-form-binding-closure-typecheck-timeout | 1115→938 | -177 |
| sourcekit-stale-no-such-module | 1047→840 | -207 |
| swiftui-tinted-surface-chip-legibility | 983→919 | -64 |
| xcstrings-python-batch-edit | 970→804 | -166 |

**Total:** 6428→5196 chars (−1232, ~19%) saved from per-session eager context.

**Preserved verbatim (verified still present):** error strings "The compiler is
unable to type-check this expression in reasonable time", "Cannot find type 'X'",
"No such module 'WatchKit'/'CadenceCore'/'CoreNFC'"; all modifier names
(`.fileImporter`/`.popover`/`.pickerStyle(.segmented)`/`.formStyle(.grouped)`/
`.keyboardShortcut`/`.presentationDetents`/`NavigationSplitView`); all Korean
user-phrase triggers ("알림이 너무 쉽게 꺼진다", "글자가 안 보인다", "한꺼번에 20개 KO 번역 추가해줘",
"popover 안 되네, 이번엔 segmented...", etc.).

**Note for next run:** The remaining bloated descriptions (swiftui-text-
timerinterval-pitfalls, swiftui-inline-textfield-vs-sheet, geometric-folding-
fabrication, sfsymbols-numeric-circle-range-50, swiftui-stroke-only-shape-
hittest, swiftdata-add-field-migration, docs-toc-shards-style, macos-sandbox-
savepanel-entitlement, ...) follow the same pattern — fix recipe inlined into
description. Same safe trim applies. Did NOT touch them this run (≤6 batch cap).

**Observation (not acted on):** 23 SKILL.md descriptions do not pass strict
`yaml.safe_load` because of bare `": "` inside the plain scalar (e.g.
`canBecomeKey: false`). The repo is in active use, so the actual skill loader is
lenient (single-line convention). Left the format as-is to avoid risking the
loader; matched the existing convention exactly. Flagging for a future run to
decide whether quoting/block-scalar is warranted.

**Merge clusters — evaluated, NOT merged this run:** deferred to a future run;
no merge attempted because tightening descriptions was the higher-value, lower-
risk action available (descriptions are the eager token tax; bodies load only on
activation). Candidate clusters still open: Next.js perf vs web-perf, Cloudflare
cluster, geometric-folding vs geometric-folding-fabrication, the two macos-nspanel
skills. VERIFY real redundancy before merging.
