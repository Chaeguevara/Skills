# Deck Anatomy

The structural skeleton of a consulting deck: action titles, the ghost-deck workflow,
slide taxonomy, and how a Minto pyramid maps to pages. Structure only — not visual polish.
Cross-links: `references/minto-pyramid.md` (the argument tree), `references/logic-errors.md`
(the audit), `references/scqa.md` (the executive summary pattern).

## Action titles (the load-bearing element)

The title of a content slide is the slide's **conclusion**, written as a full declarative
sentence. It is the *so-what*, not the topic. Tests it must pass:

- **Sentence, not label.** Has subject + verb. ❌ "Revenue trends" → ✅ "Revenue fell 12% in 2025, driven entirely by the SMB segment."
- **One idea.** If it has an "and" joining two claims, split the slide.
- **≤2 lines** (~10–14 words). If it spills, the thought isn't sharp enough yet.
- **Defensible by the exhibit below it.** The chart/table on the slide must *prove this exact claim* — nothing more, nothing less (the so-what test, see logic-errors.md).
- **Reads as an assertion you'd defend out loud**, not a description of what's on screen.

Label vs. action title:

| Topic label (bad) | Action title (good) |
|---|---|
| "Customer churn" | "Churn is concentrated: 80% of lost revenue comes from 60 enterprise accounts." |
| "Market sizing" | "The serviceable market is $1.2B and growing 9% p.a. — large enough to justify entry." |
| "Cost structure" | "Logistics, not labor, is the cost problem — it's 40% of COGS and rising." |

## Ghost deck / storyline-first workflow

Write the entire argument as titles **before** building a single exhibit. Order:

1. **Draft the governing thought** (the single answer — see minto-pyramid.md).
2. **Write every action title** as one line each in an outline (the "ghost deck": titles only, bodies empty / placeholder boxes).
3. **Read the titles top to bottom.** Do they form a logical, sufficient argument for the governing thought? Fix the *story* here — cheaply, in text.
4. **Only then** build exhibits to prove each title.

Why: re-ordering or killing a slide costs seconds in an outline and an hour once it's a polished chart. The ghost deck forces logic before labor.

## Titles-only read test

Extract just the action titles in page order. That stack **is** the executive summary.
If reading only the titles does not deliver a complete, self-standing argument, the deck is
broken — even if every individual slide is beautiful. This is the single fastest review pass
(see logic-errors.md for the full checklist).

Worked example — titles-only read of a 4-slide body:

```
1. Entering the EU market is attractive: the segment is $1.2B and growing 9% p.a.
2. We can win it: our unit economics beat incumbents by 18% at scale.
3. The one real risk — regulatory approval — is manageable on a 9-month path.
4. Therefore: enter via Germany in Q1, capturing first-mover advantage.
```

Reads as a coherent case with no exhibits. That's the bar.

## Slide taxonomy

- **Cover** — title, client, date, "prepared by." No argument.
- **Executive summary** — the whole answer on one page, SCQA-shaped (Situation → Complication → Question → **Answer = governing thought + key lines**). The reader can stop here and still get it. (see scqa.md)
- **Section divider** — names the next key line; orients the reader. Often itself an action title.
- **Argument / content slide** — action title (the claim) + a supporting exhibit (the proof). The workhorse; one claim per page.
- **Data / exhibit slide** — a chart or table whose action title states what the data *means*, never just what it shows.
- **Lead / lead-in page** — a section's opening slide that states that section's sub-conclusion and previews its supporting slides; bridges divider → arguments.
- **Appendix** — backup detail, methodology, source data. Out of the main spine; nothing the argument *depends on* lives only here.

## Mapping a Minto pyramid to pages

The pyramid (see minto-pyramid.md) projects onto the page sequence one-to-one:

- **Governing thought** → the executive-summary slide (and echoed on the closing slide).
- **Each key line** (the horizontal layer under the governing thought) → one **section** (its divider + lead-in).
- **Each support** under a key line → one **argument slide** (action title = that support).

Tiny example:

```
Governing thought → Exec summary:  "Enter the EU market now via Germany."
  Key line A      → Section 1:     "The market is attractive."
     support A1   → Slide:         "Segment is $1.2B, growing 9% p.a."
     support A2   → Slide:         "Margins hold at scale."
  Key line B      → Section 2:     "We can win it."
     ...
```

Inversion check: read any argument slide's title and ask "so what?" — the answer should be
its parent key line. Read a key line and ask "why / how?" — the answers should be exactly its
child slides. If that round-trip breaks, the pyramid (not the slide) is wrong.

## Scope guard

This shard governs **structure** — what goes on a page and in what order. It says nothing
about fonts, color, chart type, or alignment. Get the storyline right here first; render it
later (pptx-tooling.md). A logically sound ugly deck beats a polished incoherent one.
