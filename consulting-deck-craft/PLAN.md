# PLAN — consulting-deck-craft (living build state)

> Hourly `/loop` (cron `7 * * * *`, job `b11dbcf0`) refines this skill.
> **On resume:** read this file → find the first `[ ]` in §Backlog → do it → check it off → log it.
> Each iteration: pick 1–2 backlog items, do real work, run the ReAct gate, update §State + §Log.

## State (update every iteration)

- **Iteration:** 3 (DONE) → 4 (next)
- **Phase:** gates 1+2 validated end-to-end on real .pptx → next: persuasion (gate 3) + 논술 depth (iter 4)
- **What exists:** SPEC.md, PLAN.md, SKILL.md router, 8 references/ shards, 2 tested CLIs. Gate-1/2 proven on a built deck.
- **What's next:** iteration 4 — story-noonsul.md 2 more worked 서론·본론·결론 storylines, react-loop.md "story scorecard" (gate 3), [[wiki-link]] cross-link sweep + trim shards to 2–5KB.
- **Blocking/unknowns:** no real sample template on disk → custom-theme synthetic via zip edit works for fidelity tests; python-pptx 1.0.2 in venv.
- **ReAct last score:** iter 1 self-audit 5/5/4. iter 3 END-TO-END: **Gate 1 (fidelity) PASS** (template==output fingerprint, custom font carried), **Gate 2 (viability) PASS** (audit caught all planted flaws). Gate 3 (persuasion) is iter 4's focus.

## Backlog (ordered; check off as done)

### Iteration 1 — skeleton + content draft ✅ DONE
- [x] `references/minto-pyramid.md`
- [x] `references/scqa.md`
- [x] `references/mece.md`
- [x] `references/logic-errors.md`
- [x] `references/deck-anatomy.md`
- [x] `references/pptx-tooling.md`
- [x] `references/story-noonsul.md`
- [x] `references/react-loop.md`
- [x] `SKILL.md` router (3 modes, trigger, deterministic steps, cite shards)
- [x] self-audit gate (5/5/4) + 4 MINOR fixes applied

### Iteration 2 — make it executable ✅ DONE
- [x] `assets/review_deck.py` — outline + titles-only read → JSON/MD; argparse; install-guard
- [x] `assets/build_deck.py` — `fingerprint` (layouts/fonts/colors/geometry) + `build` (editable deck from storyline.json, layout-by-name w/ fallback warn, Markdown degradation)
- [x] python-pptx install + degradation path documented (pptx-tooling.md §Scripts updated to present tense)
- [x] Dry-run in temp venv (python-pptx 1.0.2): fingerprint ✓, build 3 slides ✓ (fallback warn fired), review roundtrip read titles back ✓, degradation via system python ✓. SKILL.md caveats dropped.

### Iteration 3 — fidelity + viability hardening ✅ DONE
- [x] Synthetic custom-theme template (Verdana injected via zip edit) → Mode B build → fingerprint diff: fonts/colors/layouts template==output, custom font carried. **Gate 1 PASS.**
- [x] Mode A audit on a deliberately-flawed deck (label titles, hedge, non-MECE) via review_deck.py + checklist: all planted flaws caught, no false-clean. **Gate 2 PASS.**
- [x] Added good-vs-bad MECE cut (single-axis re-cut) to mece.md + non-sequitur worked example (weaken-claim-or-add-bridge) to logic-errors.md

### Iteration 4 — persuasion + 논술
- [ ] story-noonsul.md: 2 worked storylines (서론·본론·결론) with the "go with this person" close
- [ ] Add a "story scorecard" to react-loop.md (gate 3) — what separates compelling from competent
- [ ] Cross-link shards with [[wiki-links]]; verify all resolve; trim each shard to 2–5KB

### Ongoing / definition-of-done
- [ ] SKILL.md description has concrete trigger phrases (review deck, find logic errors, make slides from template, 제안서, 논술)
- [ ] All three gates pass on at least one end-to-end worked example (advise → build → review)
- [ ] `git add` + atomic commit per meaningful iteration (Tim Pope style; see git-commit-message-quality skill)

## Log (newest first)

- **Iter 3 done (2026-06-19):** end-to-end gate validation on a real built .pptx. Injected a non-default
  theme (Verdana) into a template via zip edit; Mode B `build` → `fingerprint` of template vs output:
  fonts/colors/layouts all equal + custom font carried ⇒ **Gate 1 fidelity PASS**. Ran Mode A
  (`review_deck.py` + the logic-errors checklist) on a deliberately-flawed deck (label titles
  "Growth"/"Revenue", hedge title, non-MECE customer buckets): every planted flaw flagged, no
  false-clean ⇒ **Gate 2 viability PASS**. Added a good-vs-bad single-axis MECE cut to mece.md and a
  non-sequitur worked example (weaken-claim-or-add-bridge) to logic-errors.md. Committed.
- **Iter 2 done (2026-06-19):** wrote both CLIs. `review_deck.py` (outline + titles-only read,
  argparse, install-guard on missing python-pptx). `build_deck.py` (`fingerprint` reads
  layouts/major-minor-fonts/clrScheme-colors/placeholder-geometry; `build` fills real placeholders
  by idx, picks layout by name with fallback-warn, degrades to Markdown storyline when pptx absent).
  Tested in temp venv (python-pptx 1.0.2) against the default template: fingerprint ✓, build 3 slides
  ✓, **review roundtrip read the 3 action titles back ✓** (proves editable placeholders), degradation
  via system python ✓. Dropped the "lands iter 2 / fallback-first" caveats from SKILL.md + pptx-tooling.md. Committed.
- **Iter 1 done (2026-06-19):** workflow drafted all 8 shards + SKILL.md router (10 agents, ~340k tok).
  Self-audit: Fidelity 5 / Viability 5 / Persuasion 4 — load-bearing defs (MECE, action title, SCQA
  Answer=apex, deductive-vs-inductive, 3-gate rubric) defined once + cross-referenced identically, no
  shard contradicts another, all cross-links resolve. Applied 4 MINOR fixes: stray `9>` in
  story-noonsul KO close; dead `theme_fonts` helper in pptx-tooling; hardcoded `slide_layouts[1]` →
  name-driven `layout_by_name()`; SKILL.md Mode A/B asset calls made fallback-first. Committed.
  Next (iter 2): write the two assets/*.py CLIs so the modes run end-to-end.
- **Iter 1 start (2026-06-19):** greenfield — no prior skill, no pptx on disk, python-pptx absent.
  Created dir, SPEC.md, PLAN.md. Launched workflow. Set hourly cron `b11dbcf0`.

## Design decisions (don't relitigate without reason)

- 1 skill, 3 modes (not 3 skills) — shared Minto/SCQA engine, DRY references. (SPEC §6)
- Editable-first: real placeholders, build on template master, never images-of-text. (SPEC §4)
- Template-agnostic Mode B until a real sample template appears to calibrate against.
- Graceful degradation: no python-pptx → emit Markdown storyline + speaker-note outline.
