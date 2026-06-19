---
name: consulting-deck-craft
description: Does three consulting deck jobs. REVIEW an existing PowerPoint for logical errors (Minto Pyramid, SCQA, MECE, action-title / so-what tests). BUILD a new deck's core components from a provided template's style as an editable .pptx. ADVISE on making the proposal story viable and compelling (논술-style). Trigger phrases EN+KO — "review this deck / find the logic errors / 논리 오류 찾아줘", "make slides from this template / 이 템플릿으로 장표 만들어줘", "제안서 스토리 / make the story compelling / 논술". Routes to the right reference shard and runs a 3-gate ReAct check.
argument-hint: [review|build|advise] [path to .pptx/template, or the situation]
allowed-tools: Read, Glob, Grep, Bash, Write, Edit
---

# consulting-deck-craft — review, build, advise

Three consulting deck jobs from one Minto/SCQA engine: **REVIEW** audits a deck's logic, **BUILD** renders a deck from a template's style, **ADVISE** writes the proposal story.
Answer / build / audit from the `references/` shards + the provided material (the deck, the template, the situation) — **not from memory**. The shards are ground truth; the user's file is the other.

## When to use / Trigger

- **Mode A — REVIEW** (audit an existing deck's logic): "review this deck", "find the logic errors", "is this argument MECE?", "check the storyline / so-what", "논리 오류 찾아줘", "이 장표 검토해줘", "스토리라인 점검". `$ARGUMENTS` carries a path to a `.pptx`.
- **Mode B — BUILD** (emit editable slides matching a template): "make slides from this template", "build the deck from this style", "draft the core slides", "이 템플릿으로 장표 만들어줘", "이 스타일로 슬라이드 뽑아줘". `$ARGUMENTS` carries a path to a template `.pptx`/`.potx` (+ the topic/material).
- **Mode C — ADVISE** (make the proposal story viable + compelling): "make the story compelling", "제안서 스토리", "논술", "이 제안 어떻게 설득력 있게", "서론 본론 결론으로 짜줘". `$ARGUMENTS` carries the situation / draft argument.
- Pick the mode from the verb: *review/검토/오류* → A; *make slides/장표/템플릿* → B; *story/제안서/논술/설득* → C. If ambiguous, ask one question. Output language follows the input material (Korean material → Korean output).

## Modes

### Mode A — REVIEW (audit LOGIC only, never facts)

1. **Extract the outline.** Run `assets/review_deck.py <deck.pptx> [--format md]` → `{slide#, layout, title, body[], notes}` + a titles-only read, as JSON/MD (recipe behind it: `references/pptx-tooling.md` §Mode A). Needs python-pptx; if it's absent the script tells you to install it — the logic checks need only the text, so you can also read titles/bodies by hand.
2. **Run the checklist.** Apply `references/logic-errors.md` end to end: per-slide (action-title present? data–title match? so-what answered?) then deck-level (governing thought answer-first? SCQA resolves? titles-only read stands alone? horizontal logic consistent? MECE? non-sequitur? noun consistency?). Cross-ref `references/minto-pyramid.md`, `references/scqa.md`, `references/mece.md`, `references/deck-anatomy.md` as each test points to them.
3. **Audit LOGIC, never facts.** You have no ground truth for the numbers — inventing one is worse than the bug. Quote the deck's own titles and labels; judge structure/argument only (SPEC §4).
4. **Emit the severity-tagged report** in the format from `references/logic-errors.md`: one line per finding `S<n> · <BLOCKER|MAJOR|MINOR> · <test> · <problem> · <fix>`, sorted BLOCKER → MAJOR → MINOR, ending with one `DECK · titles-only read: PASS|FAIL · governing thought: <quote or MISSING>` line.

### Mode B — BUILD (editable-first, template-faithful)

1. **Extract the template style FIRST (gate-1 fidelity).** Before generating anything, read the template's fingerprint via `references/pptx-tooling.md` (§Mode B — style extraction): layouts by index+name, major/minor theme fonts, the `<a:clrScheme>` hex colors, per-placeholder geometry+idx. Never guess fonts/colors — read them. Record the fingerprint.
2. **Draft the storyline.** Write the governing thought + key lines + action titles as a Minto/SCQA argument BEFORE building exhibits (ghost-deck): `references/minto-pyramid.md` (apex + vertical/horizontal logic), `references/scqa.md` (the SCQA intro/exec summary), `references/deck-anatomy.md` (action titles, slide taxonomy, pyramid→pages). Run the titles-only read on the draft.
3. **Emit editable core components** via `assets/build_deck.py build <template.pptx> <storyline.json> -o out.pptx` (use `assets/build_deck.py fingerprint <template.pptx>` for step 1's style read; recipe: `references/pptx-tooling.md` §Mode B): build ON the template so slides inherit master/theme; choose layouts by index; fill **real placeholders by idx** (title = the action-title sentence, body = leveled bullets, notes = real notes slide). One action title per slide.
4. **NEVER images-of-text.** Text lives in real placeholders so a human opens and edits it normally; an image-of-text kills editability and gate-1 fidelity. Don't hardcode fonts/colors that diverge from the fingerprint.
5. **Graceful degradation.** If python-pptx is unavailable and can't be installed, **degrade — do not fail**: emit a Markdown storyline + speaker-note outline (one `##` action title + leveled bullets + `>` note per slide, per `references/pptx-tooling.md` §degradation), and tell the user it degraded and why.

### Mode C — ADVISE (make the story viable + compelling)

1. **Build the viable storyline.** Frame the problem and write the thesis (governing thought, answer-first) using SCQA → Answer (`references/scqa.md`) on a Minto pyramid (`references/minto-pyramid.md`); the 본론 supports must be one MECE inductive group (`references/mece.md`). The narrative engine + worked EN/KO storylines: `references/story-noonsul.md`.
2. **Structure 서론·본론·결론.** 서론 = problem framing + thesis up front; 본론 = MECE arguments, each carrying **반론 수용·재반박** (steelman the strongest objection, grant what's true, then defeat it); 결론 = the close (`references/story-noonsul.md`).
3. **Land the "go with this person" close.** Audit 결론 against the 5-part winning-close anatomy: one pick (not a menu), client-specific numbers, explicit risk-handling, earned credibility, a datable first step — so the client thinks *"I have to go with this person / 이 사람과 가야겠다."*
4. **Kill the anti-patterns:** hedging, option-menu with no pick, generic benefits, buried recommendation (`references/story-noonsul.md`).

## ReAct gate

Every output is scored on three gates, 1–5 each; cite `references/react-loop.md` for the full scorecard + worked trace.

1. **Gate 1 — FIDELITY** — matches the provided template/material (B: fonts/colors/layouts/title style; A: speaks the source deck's own vocabulary). Owned by `references/deck-anatomy.md`, `references/pptx-tooling.md`.
2. **Gate 2 — VIABILITY** — vertical + horizontal logic hold, MECE, no non-sequitur, SCQA resolves — not self-contradicting. Owned by `references/logic-errors.md`.
3. **Gate 3 — PERSUASION** — answer-first, sharp governing thought, earned credibility, the "go with this person" close. Owned by `references/story-noonsul.md`.

**Loop (ReAct):** draft → score gate 1/2/3 → if `min ≥ 4` STOP; else **Act on the single lowest axis only** (ties → lowest gate number) → re-score all three (a fix can regress a neighbor) → repeat. Target: every gate ≥ 4. One axis per Act; never broad-edit. Full algorithm + a 3-round worked trace: `references/react-loop.md`.

## Reference map

| Shard | Use when |
|---|---|
| `references/minto-pyramid.md` | Building/auditing the argument tree: governing thought (answer-first), vertical Q&A, horizontal deductive-vs-inductive logic. |
| `references/scqa.md` | Writing the intro/exec summary that lands on the apex: Situation→Complication→Question→Answer, the 4 orderings. |
| `references/mece.md` | Testing any grouped list for overlap/gap; the horizontal-logic check; canonical scaffolds + non-MECE→MECE fix. |
| `references/logic-errors.md` | Mode A engine — the per-slide + deck-level review checklist and the severity-tagged report format. |
| `references/deck-anatomy.md` | Action titles, ghost-deck workflow, titles-only read, slide taxonomy, mapping a pyramid to pages. |
| `references/pptx-tooling.md` | The python-pptx I/O: template style extraction, editable build, review-outline extraction, degradation. |
| `references/story-noonsul.md` | Mode C engine — 논술 → recommendation, 서론·본론·결론, 반론 재반박, the 5-part "go with this person" close. |
| `references/react-loop.md` | The 3-gate scorecard (1–5), per-gate failure tells, the ReAct draft→score→revise loop, resume/log into PLAN.md. |
| `references/worked-example.md` | The canonical end-to-end demo (ADVISE→BUILD→REVIEW, SaaS-churn) scored 5/5/5 — what "done" looks like; copy its shape. |

## Notes

- **python-pptx**: `pip install python-pptx`. Always probe first (`import pptx`); if absent and uninstallable, **degrade — don't fail**: emit the Markdown storyline + speaker-note outline (`references/pptx-tooling.md`). It was NOT installed on this machine at iter 1.
- **Assets**: `assets/review_deck.py` (Mode A outline extractor → JSON/MD) and `assets/build_deck.py` (`fingerprint` template style + `build` editable deck from a storyline.json, with Markdown degradation when python-pptx is absent). Both take `--help`; recipes behind them: `references/pptx-tooling.md`. Tested roundtrip: build → review reads the titles back.
- **Iterated by an hourly loop** tracked in `PLAN.md` (build state, backlog, log) + `SPEC.md` (purpose, gates, architecture). On resume read `PLAN.md` → first unchecked `[ ]` → do it → log scores. Don't relitigate `PLAN.md` §Design decisions without a logged reason.
- **Output language follows the input material** — Korean deck/template/situation → Korean output; 논술 content stays Korean-capable.
- One skill, three modes, shared engine: **C writes the storyline, B renders it, A audits it.** Editable-first, no fabricated facts, template fidelity before generation (SPEC §4).
