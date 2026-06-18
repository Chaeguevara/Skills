# Refinement log

Memory across autonomous maintenance runs. Each entry: what changed, why, and
the eager-context token delta (description char count before→after). Never undo
or oscillate a prior run's change unless it was clearly wrong.

---

## 2026-06-18 (UTC)

**Action:** Tightened the `description:` frontmatter of the 6 most bloated
skills. These descriptions had grown to ~700–870 chars by duplicating the
body's `## Trigger` / fix-step detail verbatim — wasteful because descriptions
load eagerly into every session while bodies load only on activation.

Each rewrite kept ALL trigger keywords, every verbatim user phrase (Korean
kept as-is), and every verbatim error string; only prose redundancy with the
body was removed. Validated: frontmatter format unchanged (unquoted plain
scalar, same lenient style as the rest of the repo — strict PyYAML already
rejected 4/6 originals, so no regression), `name` == directory, description
non-empty.

| skill | desc chars | delta |
|---|---|---|
| macos-nspanel-blocking-dismiss | 801→652 | −149 |
| apple-watchos-target-exclude-shared-views | 870→697 | −173 |
| swiftui-form-binding-closure-typecheck-timeout | 841→669 | −172 |
| sourcekit-stale-no-such-module | 739→631 | −108 |
| swiftui-tinted-surface-chip-legibility | 711→586 | −125 |
| xcstrings-python-batch-edit | 674→585 | −89 |

**Total:** 4636→3820 chars (−816, ~18%, ≈270 tokens of eager context saved
per session).

README.md not touched — it carries its own hand-written skill summaries, not
the frontmatter descriptions, so discoverability there is unaffected.

**Next-run candidates (not yet done):** continue tightening the next tier of
bloated descriptions (swiftui-text-timerinterval-pitfalls,
swiftui-inline-textfield-vs-sheet, geometric-folding-fabrication,
sfsymbols-numeric-circle-range-50, swiftui-stroke-only-shape-hittest,
swiftdata-add-field-migration — all ~900+ chars). Merge clusters still need
real-redundancy verification before acting (geometric-folding vs
-fabrication and the two macos-nspanel skills are the closest pairs).
