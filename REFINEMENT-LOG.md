# Refinement Log

Memory across autonomous maintainer runs. Newest entries at the top.
Each entry: date (UTC), changes, reasoning, estimated token delta
(before→after char count of affected `description:` fields — the eagerly
loaded token tax).

---

## 2026-06-16

**Tightened 5 bloated Apple/SwiftUI skill `description:` fields.**

The descriptions embedded full *fix mechanics* (specific code, enumerated
layers, API-call sequences) that belong in the skill body, not the eager
trigger surface. Verified each fix detail already exists in the body
(`grep`) before trimming, so zero repo information loss. Preserved EVERY
trigger keyword, modifier name, user phrase, file pattern, and verbatim
error string; only redundant restatements and body-level fix detail were
removed.

| Skill | before | after | saved |
|---|---|---|---|
| apple-watchos-target-exclude-shared-views | 870 | 631 | 239 |
| swiftui-form-binding-closure-typecheck-timeout | 841 | 701 | 140 |
| macos-nspanel-blocking-dismiss | 801 | 611 | 190 |
| swiftui-text-timerinterval-pitfalls | 764 | 681 | 83 |
| sourcekit-stale-no-such-module | 739 | 612 | 127 |
| **total** | **4015** | **3236** | **779** (~195 tokens) |

Verbatim error strings kept: "The compiler is unable to type-check this
expression in reasonable time", "Cannot find type 'X'", "Missing argument
label 'pauseTime:'", "Cannot convert Date to ClosedRange<Date>",
"PartialRangeThrough<Date> to Date", "No such module 'WatchKit'/'CadenceCore'/'CoreNFC'".

Considered but SKIPPED `geometric-folding-fabrication` (889, the single
most bloated): its content list + use-case list are genuinely
discoverability-dense (NURBS, curvature, toolpaths, developability, DOF,
panelization, FDM…); trimming risks dropping a trigger keyword. Default to
reject when unsure.

Merge clusters NOT yet evaluated for future runs: Next.js perf cluster vs
web-perf; Cloudflare cluster (cloudflare/durable-objects/workers-best-practices/
wrangler/agents-sdk/sandbox-sdk); geometric-folding vs
geometric-folding-fabrication; the two macos-nspanel skills
(blocking-dismiss vs screensaver-overlay — verify these are distinct
problems before any merge). VERIFY real redundancy before merging.
