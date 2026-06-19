# logic-errors.md — the REVIEW-MODE checklist (Mode A engine)

Audit an existing deck for *logical/structural* faults from a consultant's eye. **Never audit
facts** — you have no ground truth and inventing one is worse than the bug. Quote the deck's own
titles and body labels. Two levels: per-slide, then deck-wide. Cross-ref `references/deck-anatomy.md`
(action title, ghost deck), `references/minto-pyramid.md` (vertical/horizontal logic, deduction vs
induction), `references/mece.md` (groupings), `references/scqa.md` (intro spine).

---

## PER-SLIDE tests (run on every content slide)

1. **Action title present?** The title must be a full-sentence *assertion* that carries the
   "so what", with a verb. A noun label is a fail.
   - FAIL: "Revenue" / "Customer Churn" / "2024 Results" / "Market Overview"
   - PASS: "Revenue fell 12% as enterprise renewals slipped"
   - Test: could this title be the top of a competitor's opposite-conclusion slide? If yes (it's
     neutral), it's a label, not an assertion.

2. **Data–title match?** Does the title's claim actually follow from the body/exhibit *on this
   slide*? Chart shows a flat line but title says "growth accelerated" → mismatch. Check
   direction, magnitude, time frame, and units. The exhibit must be the proof of the title.

3. **"So what?" answered?** The slide must state the *implication*, not just display data. "Costs
   are $4M in logistics, $3M in labor" is data shown. "Logistics is the largest cost lever, so
   target it first" answers so-what. If you can ask "...and therefore?" and the slide is silent,
   fail.

---

## DECK-LEVEL tests (run once, top to bottom)

4. **Governing thought explicit + answer-first?** Is the single top-line answer stated up front
   (exec summary / first slide), before the supporting detail? If the answer only emerges at the
   end, it's a mystery-novel deck → fail (see `references/minto-pyramid.md`).

5. **SCQA intro present and resolved?** Situation→Complication→Question stated early, and the
   Question explicitly Answered by the governing thought? A dangling Q or missing C is a fail
   (see `references/scqa.md`).

6. **Titles-only read test.** Read *only* the action titles, top to bottom, ignoring all bodies.
   Do they alone form the complete, self-standing argument? Gaps, jumps, or a title that needs its
   body to make sense → fail. This is the single highest-yield deck test.

7. **Horizontal logic consistent within each group?** Within one group of sibling slides/points,
   the linkage is *either* all deductive (premise→premise→conclusion) *or* all inductive (parallel
   items of one kind). Mixing them inside a group is a fail (see `references/minto-pyramid.md`).

8. **MECE groupings?** Each group is Mutually Exclusive (no overlap) and Collectively Exhaustive
   (no gap). Overlapping or incomplete buckets → fail (see `references/mece.md`).

9. **Non-sequitur?** The conclusion is not actually supported by the points beneath it — the
   supports are true but don't add up to the claim. Fail.

10. **Inductive-label noun consistency.** Under a plural label, every item must be the same *type*
    of thing the noun names. Label "Three risks:" → all three must be risks, not "two risks and an
    opportunity". A type-mismatched item is a fail.

---

## REPORT FORMAT (what Mode A emits)

One line per finding, severity-tagged, sorted BLOCKER → MAJOR → MINOR:

```
S<slide#> · <BLOCKER|MAJOR|MINOR> · <test that failed> · <the specific problem> · <the fix>
```

- **BLOCKER** — argument breaks: non-sequitur, governing thought absent, titles-only read fails,
  not answer-first.
- **MAJOR** — argument holds but weak: data–title mismatch, non-MECE group, missing so-what,
  mixed horizontal logic.
- **MINOR** — local polish: label-not-assertion title, noun inconsistency, weak verb.

End with one DECK line: `DECK · titles-only read: PASS|FAIL · governing thought: <quote or MISSING>`.

### Worked example

Slide 4 title "Operations" over a chart of rising defect rates; slide is one of three under the
label "Two cost drivers and our growth story".

```
S4 · MINOR · action-title · "Operations" is a label, no claim/verb · retitle "Defect rate doubled, driving rework cost up 8%"
S4 · MAJOR · so-what · chart shown, implication absent · add "→ quality, not volume, is the cost problem"
S2 · MAJOR · noun-consistency · label says "Two cost drivers" but lists 2 drivers + 1 growth item · split growth out or relabel "Two cost drivers + one upside"
DECK · titles-only read: FAIL (S4 reads as a noun) · governing thought: MISSING (no answer-first summary slide)
```

### Non-sequitur — worked example

The title claims more than its exhibit shows. Slide title "Cutting price 10% will grow profit" over
a chart showing only that *volume* rose after a past promo.

```
S5 · BLOCKER · non-sequitur · title asserts PROFIT; exhibit shows VOLUME only — the margin effect is unproven · either weaken the title to what the data carries ("a 10% cut lifted volume 18% in the Q2 pilot") OR add the margin bridge from volume to profit
```

A non-sequitur has exactly two fixes: **weaken the claim** to what the evidence supports, or **add
the missing link**. More of the *same* evidence never fixes it — that's the tell.

### Two more high-frequency tells

- **Correlation dressed as causation.** Title "Adding live chat raised conversion 9%" over a time
  series where chat launched the same quarter as a price cut. → name the confound or downgrade the
  verb to "coincided with"; only a holdout / A-B test earns a causal claim.
- **Framework-forcing.** A 2×2 or a borrowed 3C / 5-forces grid whose axes aren't the real drivers —
  boxes half-empty or items jammed to fit. → drop the framework; group on the axis the *data* splits
  on (`references/mece.md`, "name the axis"). A framework is a ladder, not the building.

If python-pptx is unavailable, run these tests against the Markdown outline from
`assets/review_deck.py` (slide #, title, body, notes) — the logic checks need only the text.
