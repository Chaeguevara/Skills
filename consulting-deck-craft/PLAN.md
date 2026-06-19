# PLAN — consulting-deck-craft (living build state)

> Hourly `/loop` (cron `7 * * * *`, job `b11dbcf0`) refines this skill.
> **On resume:** read this file → find the first `[ ]` in §Backlog → do it → check it off → log it.
> Each iteration: pick 1–2 backlog items, do real work, run the ReAct gate, update §State + §Log.

## State (update every iteration)

- **Iteration:** 5 (DONE). **Core skill is feature-complete** — all 3 modes executable + validated, all gates have scored rubrics, one end-to-end demo at 5/5/5, definition-of-done met.
- **Phase:** maintenance / polish. Future iterations = breadth (more worked examples, real client templates if provided), depth (more logic-error patterns), or trims.
- **What exists:** SPEC.md, PLAN.md, SKILL.md router, **9 references/ shards** (incl. worked-example.md; all cross-links resolve), 2 tested CLIs. Gates 1/2/3 all proven end-to-end.
- **What's next (optional backlog):** (a) more worked examples in other verticals; (b) expand logic-errors.md with more non-sequitur/MECE patterns; (c) if a real client template/.pptx appears, calibrate Mode B fidelity against it; (d) shard trims if any exceed 6KB.
- **ReAct last score:** end-to-end demo (SaaS churn) **Gate 1 = 5 / Gate 2 = 5 / Gate 3 = 5** (`references/worked-example.md`). iter 1 self-audit 5/5/4; iter 3 gates 1+2 proven on a real .pptx; iter 4 added gate-3 scorecard.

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

### Iteration 4 — persuasion + 논술 ✅ DONE
- [x] story-noonsul.md worked 서론·본론·결론 storylines + "go with this person" close — 2 present (EN retailer + KO 제조사) from iter 1; 5-part close anatomy validated.
- [x] Added the **Gate-3 "compelling vs competent" scorecard** to react-loop.md — 6 scored elements (owned pick, client-specific proof, reframe, pre-empted risk, traceable claims, datable step); biggest lever = the reframe (#3) + conviction (#1).
- [x] Cross-link sweep: all 8 `references/*.md` mentions resolve (verified). Shard sizes 4.7–6.6KB (thick gate/recipe shards slightly over the soft 2–5KB target — acceptable, content is load-bearing; trimming would lose recipes).

### Iteration 5 — canonical end-to-end demo ✅ DONE
- [x] Built one situation (SaaS NRR 112→98) through ADVISE→BUILD→REVIEW for real (build_deck + review_deck in venv); titles-only read stands alone as the argument. Wrote `references/worked-example.md`, scored **5/5/5**. Linked from SKILL.md reference map.

### Definition-of-done ✅
- [x] SKILL.md description has concrete EN+KO trigger phrases (since iter 1).
- [x] All three gates pass on an end-to-end worked example (advise→build→review) — `references/worked-example.md`, 5/5/5.
- [x] Atomic commit per iteration (Tim Pope style) — every iter 1–5 committed separately.

## Log (newest first)

- **Iter 5 done (2026-06-19):** canonical end-to-end demo. Ran one situation (mid-market SaaS, NRR
  112→98) through ADVISE→BUILD→REVIEW for real (build_deck.py → 5 editable slides; review_deck.py →
  titles-only read that stands alone as the argument). Wrote `references/worked-example.md` (SCQA +
  서론·본론·결론 + the reframe "churn is activation not product" + 5-part close + the 3-gate scorecard),
  scored **5/5/5**. Linked from SKILL.md reference map. **Definition-of-done met — core skill complete.**
- **Iter 4 done (2026-06-19):** gate-3 (persuasion) deepening. Added a **"compelling vs competent"
  scorecard** to react-loop.md: 6 scored elements (one owned recommendation · client-specific proof ·
  reframe/non-obvious insight · pre-empted risk 반론재반박 · earned traceable claims · datable first step),
  with the reframe (#3) + conviction (#1) called out as the levers that turn a competent deck into the
  one the client picks. Verified all 8 references/ cross-links resolve; shard sizes 4.7–6.6KB (acceptable).
  story-noonsul already carries 2 worked EN/KO storylines from iter 1. Committed.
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
