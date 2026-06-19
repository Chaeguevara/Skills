# react-loop.md — the 3-gate scorecard + ReAct self-improvement loop

How the skill grades its own output and how the hourly `/loop` decides what to fix next. The loop is
**ReAct**: Reason (score) → Act (one targeted revision) → re-Reason (re-score) → stop. Never broad-edit;
fix the single lowest axis, re-score, repeat. Resume state lives in `PLAN.md`.

---

## The three gates (score each 1–5)

| Gate | Name | Asks | Owned by |
|---|---|---|---|
| **1** | FIDELITY | Output matches the provided template/material — fonts, colors, layouts, the source deck's own vocabulary. | `references/deck-anatomy.md`, `references/pptx-tooling.md` |
| **2** | VIABILITY | Vertical + horizontal logic hold, MECE, no non-sequitur, SCQA resolves — not self-contradicting. | `references/logic-errors.md` |
| **3** | PERSUASION | Answer-first, sharp governing thought, earned credibility, the "go with this person" close. | `references/story-noonsul.md` |

### Scale (same for every gate)

- **5** — would survive a partner review unchanged.
- **4** — ships; one cosmetic nit. **(target: every gate ≥4)**
- **3** — holds but visibly weak; a sharp client would push back.
- **2** — one real break (a non-MECE group, a neutral-label title, a theme mismatch).
- **1** — fundamentally wrong (mystery-novel deck, wrong template, story self-contradicts).

### Per-gate failure tells (what drops the score)

- **Gate 1 FIDELITY** — fail if: a font/hex/layout the template doesn't use appears; title style diverges
  (template uses action titles, you emit noun labels); you invent jargon the source deck never uses. Test:
  diff your theme dict against the extracted template theme — any new key is a deduction.
- **Gate 2 VIABILITY** — fail if: titles-only read doesn't stand alone, a group isn't MECE, horizontal logic
  mixes deductive+inductive under one parent, the Question is never Answered, a conclusion is a non-sequitur.
  Run `references/logic-errors.md` end to end; each BLOCKER caps this gate at 2.
- **Gate 3 PERSUASION** — fail if: answer is buried (not answer-first), governing thought is a topic not a
  stance ("Three issues affect Europe"), no earned credibility (claims without proof beneath them), the close
  doesn't make the client feel *"I must go with this person."* See `references/story-noonsul.md`.

### Gate 3 deep-dive — the "compelling vs competent" scorecard

Gates 1–2 buy *competent* (correct, complete, MECE). Gate 3 is what makes the client pick **you**.
Score by how many of these six are present (6→5 · 5→4 · 3–4→3 · 1–2→2 · 0→1):

| # | Element | Competent (absent) | Compelling (present) |
|---|---|---|---|
| 1 | **One owned recommendation** | a menu of A/B/C, "you decide" | a single pick, stated first, defended |
| 2 | **Client-specific proof** | generic benefits ("drives growth") | their numbers, their org, their words |
| 3 | **A reframe / non-obvious insight** | restates what they already know | one "so what" they wouldn't have seen |
| 4 | **Pre-empted risk** (반론 재반박) | risks ignored or hand-waved | strongest objection named, then defeated |
| 5 | **Earned, traceable claims** | asserted ("we believe…") | each claim derives from the evidence below it |
| 6 | **Datable first step** | "let's align" | "approve X this week; I bring Y Friday" |

Biggest lever = **#3 (the reframe)**: a deck that only summarizes is competent; one that makes the client
think *"I wouldn't have seen that"* is the one they go with. Pair it with **#1 (conviction — one owned pick)**.
Competence is table stakes; **insight + conviction win the room.** #1/2/4/6 are the 5-part close in
`references/story-noonsul.md`; #3 and #5 are the "why this person" multipliers. If gate 3 sits at 3 once
gates 1–2 pass, the missing element is almost always **#3 or #1** — add the reframe, or commit to one pick.

---

## ReAct loop (the algorithm)

```
draft storyline/deck
loop:
  Reason: score gate 1, 2, 3  (1–5 each)
  if min(g1,g2,g3) >= 4: STOP            # all gates pass
  Act: pick the LOWEST gate (ties → lowest gate number)
       make ONE targeted revision on that axis ONLY
  Reason: re-score                       # confirm it moved, no regression elsewhere
record scores + the one change in PLAN.md §Log
```

Rules: one axis per Act — never refactor everything. Re-score *all three* after each Act (a fix can regress
a neighbor). If a gate won't move after 2 Acts, log it as blocking in `PLAN.md` and move on.

---

## Worked Reason→Act trace

**Draft (Apparel-Co, losing share):** governing thought *"Three issues affect the European retail business"*;
3 supports = [pricing] [a new discounter] [improve forecasting]; template uses Calibri + navy action titles,
draft emits Arial noun-label titles.

**Reason — round 0:**
- Gate 1 FIDELITY = **2** — Arial ≠ template Calibri; titles are noun labels, template uses assertions.
- Gate 2 VIABILITY = **2** — supports aren't MECE/one type: [pricing] is a lever, [discounter] is a cause,
  [forecasting] is unrelated → mixed types, non-MECE (see `references/logic-errors.md`).
- Gate 3 PERSUASION = **2** — "Three issues affect…" is a topic, not an answer; not answer-first, no stance.

Lowest = three-way tie at 2 → take Gate 1 (lowest number) first. *Act:* swap theme to Calibri/navy, rewrite
the 3 titles as full-sentence assertions. **Re-score:** G1 **4**, G2 2, G3 2 (logic untouched, as intended).

**Act — round 1 (lowest now Gate 2):** re-cut supports to one type — all *reasons to reprice the core*:
[discounter undercut the most-shopped SKUs] [our entry tier carries the value gap] [exits fund the move].
Now MECE, all inductive "reasons." **Re-score:** G1 4, G2 **4**, G3 2.

**Act — round 2 (lowest now Gate 3):** rewrite the apex as an answer-first stance with the close —
*"Reprice the entry tier to close the value gap before the discounter compounds — it defends the core, costs
nothing net, and is the one move only we can make at our scale."* (governing thought + earned credibility +
"go with this person"). **Re-score:** G1 4, G2 4, G3 **4**.

`min = 4` → **STOP.** Three Acts, each on one axis. Log: `iter N · g1 4 g2 4 g3 4 · acts: theme→title, re-MECE supports, answer-first close.`

---

## State & resume (PLAN.md)

The loop is killable mid-iteration; nothing lives in memory.

- **On resume:** read `PLAN.md` → §Backlog → do the **first unchecked `[ ]` item** → check it off → append to §Log.
- After every Act, write the gate scores + the one change to `PLAN.md` §Log (newest first) and update §State
  (`ReAct last score:`).
- A finished item is `[x]` with its scores; an unfinished one stays `[ ]` so the next session re-picks it.
- Never relitigate `PLAN.md` §Design decisions without a logged reason.

Cross-refs: gate 2 mechanics → `references/logic-errors.md`; gate 3 narrative + close → `references/story-noonsul.md`;
the storyline being scored → `references/minto-pyramid.md`, `references/scqa.md`, `references/mece.md`.
