# Refinement Log

Memory across autonomous maintenance runs. Newest first. Each entry: date (UTC),
what changed, why, and the description char delta (eagerly-loaded token tax).

## 2026-06-16

**Tightened 6 bloated `description` fields by removing embedded fix recipes.**

The `description:` frontmatter loads eagerly into every Claude session, so it is
the real token tax. These six skills crammed a full "한 줄 fix —" / "진짜 fix —"
solution recipe into the description — content that already lives verbatim in the
skill body (Steps / Failure table / Notes). Removing the recipe from the
description is zero-information-loss for the repo and pure eager-context savings.

Every verbatim error string and trigger phrase was preserved (they all sat
*before* the fix-recipe cut point). Two facts that were NOT duplicated in their
bodies were kept in the description: the watchOS HIG line "focused companion, not
a port", and (compressed) the nspanel `canBecomeKey`/`becomesKeyOnlyIfNeeded` API
pointer.

| Skill | desc chars before -> after |
|---|---|
| apple-watchos-target-exclude-shared-views | 870 -> 662 (-208) |
| swiftui-form-binding-closure-typecheck-timeout | 841 -> 710 (-131) |
| macos-nspanel-blocking-dismiss | 801 -> 645 (-156) |
| swiftui-text-timerinterval-pitfalls | 764 -> 638 (-126) |
| sfsymbols-numeric-circle-range-50 | 735 -> 525 (-210) |
| swiftui-tinted-surface-chip-legibility | 711 -> 584 (-127) |

**Total: 4722 -> 3764 chars (-958, ~21%).**

Verified before cutting: every removed fix detail (`@State Bool` flag +
@ViewBuilder split; 4-layer dismiss blocking; `elapsedRange` helper;
trophy/crown/medal/rosette/seal.fill + ZStack; solid capsule + white text) exists
in the corresponding body. Frontmatter validated: name == dir, description
non-empty, delimiters intact.

### Notes for next run
- Many remaining Korean skills still embed "한 줄 fix" / "핵심 패턴" recipes in
  their descriptions (see candidates: macos-nspanel-screensaver-overlay,
  swift6-appintent-static-let, swiftdata-add-field-migration,
  swiftui-inline-textfield-vs-sheet, swiftui-stroke-only-shape-hittest,
  swiftui-texteditor-vs-textfield-macos, xcstrings-python-batch-edit,
  xcodegen-share-files-widget-extension, swiftui-window-defaultsize,
  swiftui-cross-platform-conditional-modifiers, leaflet-marker-hitbox,
  live-activity-update-budget-debounce). Same safe pattern applies: keep triggers
  + error strings, drop the recipe that the body already carries. Verify body
  coverage first.
- Merge clusters NOT yet evaluated this run: Next.js perf cluster vs web-perf;
  Cloudflare cluster; geometric-folding vs geometric-folding-fabrication; the two
  macos-nspanel skills (blocking-dismiss vs screensaver-overlay — these looked
  like genuinely distinct problems on a first glance, do NOT merge without care).
- NOTE: descriptions use unquoted YAML scalars containing colons, so strict YAML
  parsers reject them; the skill loader tolerates this. Left format as-is to avoid
  churn — do not mass-reformat.
