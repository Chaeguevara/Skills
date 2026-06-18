# Refinement log

Memory across autonomous maintenance runs. Newest entries on top. Each run
makes ONE bounded improvement, then stops. Never undo/oscillate a prior
change unless it was clearly wrong.

## 2026-06-18 (UTC) — trim solution clauses from 6 bloated descriptions

Evaluated the suggested merge clusters first and rejected them as NOT
genuinely redundant:
- `geometric-folding` is a Read-only theory KB that
  `geometric-folding-fabrication` intentionally delegates theorem lookups
  to; merging would bloat the lightweight reference. Keep split.
- The two `macos-nspanel-*` skills solve distinct problems
  (dismiss-blocking vs cross-Space screen-saver-level visibility). Keep split.
- Cloudflare / Next.js-perf clusters not yet evaluated in depth.

Action taken (description tightening, highest token value since
`description:` loads eagerly into every session):
Removed the trailing "한 줄 fix —" solution clause from 6 of the most
bloated descriptions. Each removed clause is duplicated verbatim in the
skill body (verified via grep before editing), and a fix recipe is NOT a
discovery trigger — skills are matched on problem/error symptoms, all of
which were preserved word-for-word (every error string and 트리거 phrase
kept intact). Bodies unchanged, so zero capability loss.

| skill | desc chars before -> after |
|---|---|
| macos-nspanel-blocking-dismiss | 801 -> 451 |
| sfsymbols-numeric-circle-range-50 | 735 -> 525 |
| swift6-sending-non-sendable-apple-types | 700 -> 509 |
| swiftui-form-binding-closure-typecheck-timeout | 841 -> 710 |
| swiftui-tinted-surface-chip-legibility | 711 -> 584 |
| swiftui-text-timerinterval-pitfalls | 764 -> 638 |

Total: 4552 -> 3417 chars, saved 1135 chars (~283 tokens) of eager
per-session context.

Next-run candidates: apple-watchos-target-exclude-shared-views (870, fix
is entangled with discovery-relevant xcodegen keywords — handle carefully),
adsense-content-approval-strategy (701, all discovery content — hard to
trim), sourcekit-stale-no-such-module (739), mit-ocw-vault (714).
