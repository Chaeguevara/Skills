# Refinement log

Memory across autonomous maintenance runs. Each entry = one run. Newest first.
The `description:` frontmatter loads eagerly into every session, so tightening
it is the highest-value token reduction. Bodies load only on activation.

---

## 2026-06-16 (UTC) — tighten 6 most-bloated descriptions

First refinement run (log created this run). No prior runs to continue.

Tightened the `description` frontmatter of the 6 skills with the largest
descriptions. Each description had been duplicating the SKILL.md body's fix
code/steps verbatim; the body already carries `## Trigger` / `## Steps`, so the
eager-loaded description only needs the problem statement, every trigger
keyword, and every verbatim error string. Verified each body still contains the
full fix detail before trimming it from the description (zero capability loss).

ALL trigger phrases and verbatim error strings preserved, including:
"알림이 너무 쉽게 꺼진다" / "정확히 버튼을 눌러야 닫히게" / "키보드로 못 끄게";
the watchOS-unavailable modifier list and "popover 안 되네, 이번엔 segmented,
다음엔 fileImporter..."; "The compiler is unable to type-check this expression in
reasonable time" + "Cannot find type 'X'"; "No such module 'WatchKit' /
'CadenceCore' / 'CoreNFC'"; "글자가 안 보인다" / "watch 에선 잘 보이는데 mac 에선
안 보인다"; the `separators=(',', ' : ')` fix + "한꺼번에 20개 KO 번역 추가해줘".

Description byte deltas (UTF-8, description value only):

| Skill | before | after | delta |
|---|---|---|---|
| macos-nspanel-blocking-dismiss | 1162 | 780 | −382 |
| apple-watchos-target-exclude-shared-views | 1153 | 818 | −335 |
| swiftui-form-binding-closure-typecheck-timeout | 1116 | 897 | −219 |
| sourcekit-stale-no-such-module | 1048 | 832 | −216 |
| swiftui-tinted-surface-chip-legibility | 984 | 872 | −112 |
| xcstrings-python-batch-edit | 971 | 779 | −192 |
| **total** | | | **−1456** |

~1456 bytes (~400–500 eager tokens) saved per session. README.md unchanged
(it does not reproduce these descriptions). No skills merged this run.

Note for future runs: many descriptions still run 700–950 bytes (the rest of
the SwiftUI/macOS cluster). Same pattern applies — trim duplicated fix code,
keep triggers + error strings. Merge clusters not yet evaluated.
