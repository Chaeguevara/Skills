# SPEC — consulting-deck-craft

> Living spec. Thin index; substance lives in `references/` shards (2–5KB each).
> Build state + iteration log: `PLAN.md`. This loop refines both hourly.

## 1. Purpose

One skill family that does a strategy consultant's three core deck jobs:

- **Mode A — REVIEW**: read an existing PowerPoint, find *logical* errors from a
  consulting perspective (Minto Pyramid, SCQA, MECE, action-title / so-what tests).
- **Mode B — BUILD**: read the *style* of a provided template `.pptx/.potx`, then
  emit the core components of a new deck as a real, human-editable `.pptx`.
- **Mode C — ADVISE**: make the *story* viable — a non-self-contradicting argument
  (논술-style: thesis → 서론·본론·결론 → counter → close) that makes the client feel
  **"I have to go with this person."**

The three share one engine: a Minto/SCQA storyline. C writes it, B renders it, A audits it.

## 2. ReAct rubric (the loop's reasoning checks)

Every iteration, and every skill invocation, the output is judged on three questions
(from the user). These are the acceptance gates — see `references/react-loop.md`.

1. **Fidelity** — Is the output similar to the provided template / material?
   (B: matches template fonts/colors/layouts/title style. A: speaks the source deck's own terms.)
2. **Viability** — Is the logic viable, at least not self-contradicting?
   (Vertical + horizontal logic hold; MECE; no non-sequitur; SCQA resolves.)
3. **Persuasion** — Does the proposal story make the client think *"I must go with this person"*?
   (Answer-first, sharp governing thought, earned credibility, crisp close.)

Reason → Act: draft, score against 1–3, revise the lowest-scoring axis, repeat.

## 3. Architecture

```
consulting-deck-craft/
  SKILL.md                 # router: pick Mode A/B/C, run its loop, cite shards
  SPEC.md                  # this file
  PLAN.md                  # iteration log + resume state
  references/
    minto-pyramid.md       # governing thought, vertical/horizontal logic, induction/deduction
    scqa.md                # Situation-Complication-Question-Answer; exec-summary patterns
    mece.md                # MECE tests, common non-MECE buckets, grouping fixes
    logic-errors.md        # REVIEW checklist: action-title, so-what, non-sequitur, ghost-cards
    deck-anatomy.md        # action titles, ghost deck, storyline, slide taxonomy
    pptx-tooling.md        # python-pptx recipes: style extraction + editable component build
    story-noonsul.md       # 논술 → consulting narrative; the "go with this person" close
    react-loop.md          # the 3-gate scoring rubric + worked reason/act example
  assets/
    build_deck.py          # CLI: extract template style + emit editable component deck
    review_deck.py         # CLI: extract pptx outline/titles for logic audit
```

## 4. Hard requirements

- **Editable output** (Mode B): text lives in real placeholders, never images-of-text;
  built on the provided template's master/layouts so a human opens and edits normally.
- **No fabrication** (Mode A): audit *logic/structure*, not facts; quote the deck's own titles.
- **Template fidelity first** (gate 1): extract theme (fonts, colors, layout geometry) before generating.
- **Tooling**: `python-pptx` (documented install). Graceful degradation to a Markdown storyline
  + speaker-note outline when python-pptx is unavailable.
- **Resumable**: every iteration updates `PLAN.md` so a killed session resumes cleanly.

## 5. Out of scope

- Visual design polish / animation / chart aesthetics (this is logic + structure + editability).
- Generating fake data or citations.
- Replacing human judgment on the final narrative — the skill drafts and audits, human approves.

## 6. Open questions (resolve across iterations)

- Single skill w/ 3 modes vs 3 sibling skills? → start as 1 skill, 3 modes (DRY shared references).
- Sample template to calibrate Mode B fidelity against? (none on disk yet — design template-agnostic.)
- Korean vs English output: follow the input/material language (논술 content stays Korean-capable).
