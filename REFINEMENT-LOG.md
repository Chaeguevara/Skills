# Refinement Log

Memory across autonomous maintainer runs. Each entry: date (UTC), changes,
reasoning, estimated token delta. Never undo/oscillate a prior change unless
clearly wrong. Pick up where the last run left off.

## 2026-06-17

**Action:** Tightened the `description:` frontmatter of the 6 most bloated
skills (descriptions are eagerly loaded into every session, so this is the
real token tax). No bodies touched; all fix detail already lives in each
skill's `## Steps` section.

Char deltas (description only):
- `swiftui-text-timerinterval-pitfalls`  764 -> 518 (-246)
- `macos-nspanel-blocking-dismiss`       801 -> 572 (-229)
- `swiftui-form-binding-closure-typecheck-timeout` 841 -> 656 (-185)
- `sourcekit-stale-no-such-module`       739 -> 574 (-165)
- `apple-watchos-target-exclude-shared-views` 870 -> 706 (-164)
- `sfsymbols-numeric-circle-range-50`    735 -> 639 (-96)

Total: 4750 -> 3665 chars, saved 1085 chars (~271 tokens/session).

**Method:** Dropped fix-step prose, rationale, and duplicated phrasing that
restated body content. PRESERVED verbatim: every error string (e.g.
"No such module 'WatchKit'", "The compiler is unable to type-check this
expression in reasonable time", "No symbol named 'X' found in system symbol
set"), every Korean user-feedback trigger phrase, every API/modifier name,
and the whack-a-mole quote. Discriminator pass confirmed no trigger keyword
lost, frontmatter still parses (single-line unquoted plain scalar, matching
repo convention), name == dir, descriptions non-empty.

**Note for next run:** Remaining bloated descriptions (>600 chars) to
consider next: `mit-ocw-vault` (714), `swiftui-tinted-surface-chip-legibility`
(711), `adsense-content-approval-strategy` (701), `swift6-sending-non-sendable-apple-types`
(700), `xcstrings-python-batch-edit` (674), `swiftui-inline-textfield-vs-sheet`
(638), `swift6-appintent-static-let` (627), `swiftui-stroke-only-shape-hittest`
(621), `mobile-header-info-architecture` (615), `macos-sandbox-savepanel-entitlement`
(613). `geometric-folding-fabrication` (957) is the single longest but is a
MERGE candidate vs `geometric-folding` — evaluate real redundancy before
either tightening or merging (they appear complementary: fabrication =
CAD/CAM + rigidity + rhino-mcp, folding = flat-foldability theorems; merge
NOT obviously safe). Merge clusters still unevaluated: Cloudflare,
macos-nspanel (screensaver-overlay vs blocking-dismiss appear distinct),
Next.js perf vs web-perf.

**Important:** Repo `description` fields are single-line plain YAML scalars
containing `: ` and embedded double-quotes; strict `yaml.safe_load` rejects
~23 of them, but the live Claude Code parser is line-based so they work.
Keep edits single-line and match the existing unquoted style — do NOT try
to "fix" YAML strictness by quoting (would break embedded "error strings").
