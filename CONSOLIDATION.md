# CONSOLIDATION — repo-wide skill consolidation loop

> Driven by 2hr cron `4176f67e`. Goal (user): "integrate redundant one + token-optimize + get to
> the point + make Haiku can use." **On resume:** read this file → first unchecked `[ ]` in §Queue →
> do it → check off → log. One consolidation action per fire; commit atomically.

## Headline finding (iter-1 map, 18-agent analysis, 743k tok)

**No whole-skill MERGE is warranted across all 69 skills.** Every one of 13 topic clusters returned
KEEP_SEPARATE / CROSS_LINK / PARTIAL_EXTRACT (confidence 4–5, risk LOW). The prior "haiku-proof"
pass already factored the repo well; merging two distinct fixes under one description would DILUTE
trigger precision and hurt the small models (Haiku) the user wants to support. **Do not keep hunting
for skills to merge** — the real redundancy is three other kinds:

1. **Internal token-bloat** — a few skills carry large reference dumps / duplicated sections
   (`wrangler` 818L, `cloudflare` 274L, `agents-sdk` 244L, `swiftui-fileexporter-native-save` 208L).
2. **Cross-skill duplicated explanation** — same chunk re-taught in 2 skills → PARTIAL_EXTRACT (link, don't merge).
3. **Cross-link reciprocity gaps** — A links B but B doesn't link back; cheap one-line fixes that
   sharpen Haiku routing between sibling skills.

## Queue (ordered by token-value × safety; check off as done)

### P1 — high-value token trims (preserve info: extract to references/ shards, keep pointer)
- [x] **wrangler** 818→**215**: moved per-product command tables into 16 `references/commands-*.md`
  shards (147/148 commands preserved — 1 = intentional dry-run dedup; real subcommand set byte-identical);
  kept Core table + pointer table; consolidated binding jsonc; tightened frontmatter; added see-also. ✅ iter 1
- [ ] **cloudflare** 274→~165: delete the duplicate Product Index (L167-274, re-enumerates the 63
  products the decision trees already route) → `references/index.md` or a fallback line listing the
  ~15 tree-less slugs; state the "trust the docs over pre-trained" rule ONCE (it appears 5×).
- [ ] **agents-sdk** 244→~175: delete Step-1 remote-docs table (dup of local references/* shards) +
  the Notes capability list (3rd enumeration) + the 3-4 Don't bullets that restate Failure-table rows.
- [ ] **swiftui-fileexporter-native-save** 208→~150: delete dup Step-5 code (already in Step 3),
  collapse ## Trigger (dup of frontmatter), trim Don't/Expected to net-new bullets only.

### P2 — PARTIAL_EXTRACT (DRY across skills; link, don't merge)
- [ ] **rsc-client-prop-shape** ↔ **nextjs-static-route-bundle**: replace rsc step-5 full route-handler
  (L54-80) + reference.md Pattern A with a 3-4 line decision branch + pointer to nextjs-static-route-bundle
  (which owns the copy-paste). Keep Pattern B (emit-to-public) — unique to rsc.
- [ ] **web-perf**: move Phase-5 sub-items b-e (tree-shaking/unused-JS/polyfills/compression, L103-122)
  into `web-perf/references/audit-catalog.md`; add a "## See also" mapping each Lighthouse flag →
  fix skill (preconnect→nextjs-preconnect-strategy, legacy-JS→nextjs-browserslist-turbopack, CLS→nextjs-cls-korean-fonts).

### P3 — per-cluster token trims (smaller each; batch a cluster per fire)
- [ ] swiftui-window-vs-windowgroup-menubarextra 149→~125: merge Step2+Step4 AppDelegate into one
  `ensureMainWindowVisible()` block; drop the line-115 prose recap.
- [ ] macos-nspanel-blocking-dismiss 200→~?: show only hardening DELTAS (HardenedPanel subclass + 3
  layer-marker comments), not the full re-assembled example.
- [ ] cluster token-trims from the map: window-offscreen Notes, window-defaultsize modifier list,
  inline-textfield rationale→comments, texteditor Don't→table-pointer, form-binding step5 demote,
  nspanel-screensaver narrative rows, xcodebuild Notes 62→12, watchos excludes example→4 paths,
  swift6-sending Box extraction note, nextjs-cls failure-table rows, nextjs-preconnect prose,
  conditional-feature Don't dups, adsense thin-page examples, geometric-fabrication Don't digest,
  docs-toc dir-tree→skeleton, live-activity Don't list, text-timerinterval Notes, sfsymbols console
  block, app-launch-diagnosis Notes list, savepanel failure rows.

### P4 — cross-link reciprocity (zero-risk one-liners; batch several per fire)
- [ ] swiftui-window-defaultsize → add `[[swiftui-window-offscreen-restore-fix]]`; add "CPU 정상" discriminator to its description.
- [ ] swiftui-menubarextra-no-timelineview → add `[[swiftui-window-defaultsize]]` (genuine 0×0, not CPU-loop).
- [ ] swiftui-texteditor-vs-textfield-macos → add back-link to `[[swiftui-inline-textfield-vs-sheet]]`.
- [ ] macos-nspanel-screensaver-overlay → add back-link to `[[macos-nspanel-blocking-dismiss]]`.
- [ ] swift6-appintent-static-let → reciprocal see-also to swift6-sending-non-sendable-apple-types.
- [ ] geometric-folding → "See also" fabrication + mit-ocw-vault; mit-ocw-vault → Don't-use-for-active-modeling line.
- [ ] obsidian-knowledge → Don't-line routing study-Qs to mit-ocw-vault; link obsidian-daily.
- [ ] cloudflare-family → reciprocal see-also lines (durable-objects, agents-sdk, sandbox-sdk, email-service, wrangler).
- [ ] turnstile-spin → fix references/*.md substitution step-numbers (Step4→8, Step5→9) + README.md anchor.

### P5 — housekeeping
- [ ] Re-tag/note `docs-toc-shards-style` as a project-docs skill (NOT an obsidian/vault skill — zero PARA refs).

## State
- **Iteration:** 1 DONE (map + P1.1 wrangler). → next fire: P1.2 cloudflare (274→~165).
- **Merges performed:** 0 (none warranted — see Headline).
- **Tokens saved so far:** wrangler SKILL.md −603 lines (818→215); info moved to on-demand shards.

## Log (newest first)
- **Iter 1 (2026-06-19):** Mapped 69 skills in 13 clusters (18 agents). Verdict: 0 merges; redundancy
  is internal-bloat + cross-skill dup + cross-link gaps. Wrote this queue. Executed P1.1: wrangler
  818→215 (16 command shards, 0 commands lost). Committed. Next: P1.2 cloudflare.

## Doctrine (don't relitigate)
- Merge only TRUE near-duplicate skills (same root problem, overlapping bodies). None exist here.
- Token-trim by EXTRACTING to references/ shards (docs-toc-shards-style), not deleting info.
- Cross-link, don't merge, for related-but-distinct sibling skills.
- One action per fire; commit atomically; keep this file current for resume.
