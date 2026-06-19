# PLAN — consulting-deck-craft (living build state)

> Hourly `/loop` (cron `7 * * * *`, job `b11dbcf0`) refines this skill.
> **On resume:** read this file → find the first `[ ]` in §Backlog → do it → check it off → log it.
> Each iteration: pick 1–2 backlog items, do real work, run the ReAct gate, update §State + §Log.

## State (update every iteration)

- **Iteration:** 1 (DONE) → 2 (next)
- **Phase:** content draft complete + self-audit fixed → next: make it executable (python scripts)
- **What exists:** SPEC.md, PLAN.md, SKILL.md router, all 8 references/ shards. assets/ still empty.
- **What's next:** iteration 2 — `assets/review_deck.py` + `assets/build_deck.py`, then dry-run.
- **Blocking/unknowns:** no sample template on disk → Mode B template-agnostic; python-pptx not installed (degradation path documented).
- **ReAct last score:** Fidelity 5 / Viability 5 / Persuasion 4 (self-audit, iter 1). 4 MINOR findings all fixed; 0 BLOCKER/MAJOR. All cross-refs resolve except the 2 iter-2 assets (expected).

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

### Iteration 2 — make it executable
- [ ] `assets/review_deck.py` — extract outline (slide #, layout, title, body text, notes) from a .pptx → JSON/MD
- [ ] `assets/build_deck.py` — extract template theme (fonts, colors, layouts, placeholder geometry) + emit editable component deck
- [ ] Document `python-pptx` install + graceful-degradation path in pptx-tooling.md
- [ ] Dry-run review_deck.py on a self-generated test .pptx; capture issues

### Iteration 3 — fidelity + viability hardening
- [ ] Build a synthetic template, run Mode B, diff output theme vs template (gate 1: fidelity)
- [ ] Logic-audit the synthetic output with Mode A (gate 2: viability — catch our own contradictions)
- [ ] Add MECE/non-sequitur worked examples (good vs bad) to logic-errors.md & mece.md

### Iteration 4 — persuasion + 논술
- [ ] story-noonsul.md: 2 worked storylines (서론·본론·결론) with the "go with this person" close
- [ ] Add a "story scorecard" to react-loop.md (gate 3) — what separates compelling from competent
- [ ] Cross-link shards with [[wiki-links]]; verify all resolve; trim each shard to 2–5KB

### Ongoing / definition-of-done
- [ ] SKILL.md description has concrete trigger phrases (review deck, find logic errors, make slides from template, 제안서, 논술)
- [ ] All three gates pass on at least one end-to-end worked example (advise → build → review)
- [ ] `git add` + atomic commit per meaningful iteration (Tim Pope style; see git-commit-message-quality skill)

## Log (newest first)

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
