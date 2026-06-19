# Worked example — ADVISE → BUILD → REVIEW, end to end

The skill's canonical demo: one situation carried through all three modes and scored on all three
gates (≥4 each). Use it as the template for what "done" looks like. Engine shards:
`references/scqa.md`, `references/minto-pyramid.md`, `references/mece.md`, `references/story-noonsul.md`,
`references/react-loop.md`.

## Situation

Mid-market B2B SaaS. **Net revenue retention fell 112% → 98%** over four quarters. The exec team
assumes a feature gap and wants to greenlight a new module. Engagement: tell them what to do.

## Mode C — ADVISE (the viable, compelling storyline)

**SCQA →** S: NRR led the category at 112%. C: it fell to 98% in a year. Q: why, and what do we do?
A (governing thought, answer-first): **NRR fell because new accounts never reach first value —
rebuild activation, not the roadmap.** ← the *reframe*: churn is an activation problem, not a product gap.

**서론** — thesis up front (the A above).
**본론** — three MECE supports, each with 반론 수용·재반박 (all one type: *reasons the problem is activation*):
1. *Churn concentrates in never-activated accounts.* 82% of lost ARR never hit first value.
   **반론** "It's a feature gap." **재반박** activated accounts retain at 95% across every tier.
2. *Activation is an onboarding problem, not a product problem.* Right-fit accounts stall at the same
   setup step; median time-to-first-value is 41 days vs a 7-day target. **반론** "Sales over-promised."
   **재반박** even right-fit accounts stall at that step.
3. *The fix is cheap and reversible vs a roadmap bet.* Onboarding rebuild = 1 squad-quarter; the new
   module = 3, unproven on churn. **반론** "We need the module." **재반박** sequence it after activation proves out.
**결론** — the close: **approve the activation squad this sprint to reach 7-day first value.**
Risk = CS bandwidth → mitigate by templatizing the top-3 use cases first. First step = *approve the
squad now; I bring the funnel teardown Friday.*

## Mode B — BUILD (storyline → editable deck)

Feed the storyline to `assets/build_deck.py` as `storyline.json` (action titles = the so-what sentences):

```json
{"title":"Rebuild activation, not the roadmap","slides":[
  {"layout":"Title Slide","title":"NRR fell because new accounts never reach first value — rebuild activation, not the roadmap"},
  {"layout":"Title and Content","title":"Churn concentrates in accounts that never activated","bullets":[{"text":"82% of lost ARR never hit first value","level":0},{"text":"Activated accounts retain at 95% across every tier","level":1}]},
  {"layout":"Title and Content","title":"Activation is an onboarding problem, not a product problem","bullets":[{"text":"Right-fit accounts stall at the same setup step","level":0}]},
  {"layout":"Title and Content","title":"Reworking onboarding costs one squad-quarter; the roadmap bet costs three"},
  {"layout":"Title and Content","title":"Approve the activation squad this sprint to reach 7-day first value","bullets":[{"text":"Risk: CS bandwidth → templatize the top-3 use cases first","level":0}]}
]}
```

`build_deck.py build template.pptx storyline.json -o out.pptx` → 5 editable slides, text in real
placeholders, built ON the template (inherits its theme — gate-1 fidelity, verified by fingerprint
equality in `PLAN.md` iter-3).

## Mode A — REVIEW (audit the built deck)

`review_deck.py out.pptx --format md` → the **titles-only read** (the argument, verbatim from the run):

```
1. NRR fell because new accounts never reach first value — rebuild activation, not the roadmap
2. Churn concentrates in accounts that never activated
3. Activation is an onboarding problem, not a product problem
4. Reworking onboarding costs one squad-quarter; the roadmap bet costs three
5. Approve the activation squad this sprint to reach 7-day first value
```

Audit (per `references/logic-errors.md`): every title is a full-sentence assertion (no labels);
the titles-only read stands alone as the exec summary; 2–4 are one MECE inductive group ("reasons it's
activation"); answer-first; SCQA resolves; no non-sequitur. **No findings.**

## The 3-gate scorecard (per references/react-loop.md)

| Gate | Score | Why |
|---|---|---|
| **1 FIDELITY** | 5 | built on the template; fonts/colors/layouts inherited (fingerprint equality), titles are assertions like the template's. |
| **2 VIABILITY** | 5 | titles-only read is the complete argument; supports MECE + one type; answer-first; SCQA resolves; zero non-sequitur. |
| **3 PERSUASION** | 5 | all six elements present — one owned pick · client numbers (112→98, 82%, 41d) · **the reframe** (activation ≠ product) · pre-empted risk + mitigation · traceable claims · datable first step. |

`min = 5` → **STOP.** This is the bar: a deck a partner ships unchanged, that makes the client think
*"I have to go with this person"* — because of the reframe (#3) plus the conviction of one owned pick (#1).
