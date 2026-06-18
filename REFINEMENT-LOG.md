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

---

## 2026-06-18 (UTC) — run 2

**Action:** Continued the next tier. Tightened the `description:` of 5 more
bloated skills, again removing only prose redundant with the body (duplicated
trigger lists, and error strings repeated twice within the same description).
Kept EVERY trigger keyword, framework/API name, verbatim user phrase, and
verbatim error string (each kept at least once).

Per-skill reasoning:
- `adsense-content-approval-strategy` — dropped the trailing "Cross-project —
  applies to any content site …" sentence that re-listed the same
  directory/listing/blog targets already named; folded blog/directory/guide
  hub/listing aggregator/database into the page-tree clause. Rejection
  strings, crawler, `nextjs-adsense-script` cross-ref preserved.
- `swift6-sending-non-sendable-apple-types` — the error
  `"sending 'X' risks causing data races"` appeared twice; removed the second
  copy plus a redundant "Swift 6 strict concurrency 환경에서". All framework
  types (ActivityKit/WatchConnectivity/Combine/CoreBluetooth) + fix kept.
- `swiftui-inline-textfield-vs-sheet` — collapsed the verbose code-signature
  tail (placeholder/$binding, `{ focused = true/false }`, border opacity/width
  prose) to the bare API names; all three user phrases, SessionNotesPanel,
  @FocusState/.submitLabel(.done)/.onSubmit kept.
- `swift6-appintent-static-let` — removed the duplicate
  "is not concurrency-safe …" error string (kept once verbatim); all intent
  protocol names + `static var`→`static let` fix kept.
- `macos-sandbox-savepanel-entitlement` — dropped the "read-write 켰다고 전체
  disk 접근 아님 …" reassurance that already lives in the body `## Don't`. Full
  verbatim console string + triggers + entitlement fix kept.

Validated: frontmatter parses, `name` == directory, description non-empty for
all 5 (same unquoted plain-scalar style).

| skill | desc chars | delta |
|---|---|---|
| adsense-content-approval-strategy | 669→603 | −66 |
| swift6-sending-non-sendable-apple-types | 700→625 | −75 |
| swiftui-inline-textfield-vs-sheet | 638→481 | −157 |
| swift6-appintent-static-let | 627→551 | −76 |
| macos-sandbox-savepanel-entitlement | 613→546 | −67 |

**Total:** 3247→2806 chars (−441, ~14%, ≈145 tokens of eager context saved
per session).

**Evaluated but REJECTED this run:** `geometric-folding-fabrication` (957) —
its length is mostly irreducible keyword lists (MIT course tags + the full
fabrication trigger taxonomy); best safe rewrite netted only ~−21, not worth
the discoverability risk. `mit-ocw-vault` (714) — already tight, keyword-dense
routing table, no prose to cut. `sfsymbols-numeric-circle-range-50` (735) and
`swiftui-text-timerinterval-pitfalls` (764) — dense Korean with verbatim
console/error clusters and mechanism explanation; little pure-prose slack,
deferred.

**Next-run candidates:** sfsymbols-numeric-circle-range-50 and
swiftui-text-timerinterval-pitfalls (attempt only the clear prose slack),
swiftui-stroke-only-shape-hittest (621), mobile-header-info-architecture
(615), swift6-appintent done. Merge clusters still unverified.
