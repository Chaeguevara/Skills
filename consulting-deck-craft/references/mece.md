# MECE

How to cut a problem into buckets that don't overlap and don't leak. The horizontal-logic test for every grouped list in a deck (see references/minto-pyramid.md).

## The two halves, each with a test

**ME — Mutually Exclusive.** No item belongs in two buckets.
- Test: pick any two buckets, ask "could one real case land in both?" If yes, they overlap → not ME.
- Smell: buckets phrased on different axes ("by region" mixed with "by product"). A single case has a region *and* a product, so it fits two.

**CE — Collectively Exhaustive.** Every possible case lands in some bucket.
- Test: invent an edge case, ask "which bucket holds it?" If none, there's a gap → not CE.
- Smell: the list reads like a few things someone happened to think of (a grab-bag), with no closing "...and everything else" or defined boundary.

A cut is MECE only when **both** pass. ME without CE = clean buckets that miss cases. CE without ME = covers everything but double-counts.

## Canonical scaffolds (memorize, then earn the right to deviate)

- **Profit = Revenue − Cost.** Then Revenue = price × volume; Cost = fixed + variable. The arithmetic *guarantees* MECE — every dollar is in exactly one branch.
- **Fixed vs Variable** (costs). Every cost is one or the other.
- **Existing vs New** (customers, revenue, products). Binary, exhaustive.
- **3C — Company / Customer / Competitor.** Market-structure cut.
- **Internal vs External** (causes, factors). Binary; good for root-cause.
- **People / Process / Technology**; **Acquire / Retain / Grow** (customer lifecycle); **Buy / Build / Partner** (sourcing).

**These are scaffolds, not crutches.** A forced framework that doesn't fit the problem reads as lazy. A *bespoke* cut that mirrors the actual structure of this client's situation beats "let's apply 3C." Reach for a scaffold to start the cut, then bend it to the problem — or throw it out for one you derive.

Prefer cuts where MECE is *structural* (arithmetic, time-sequence, binary) over cuts that are merely *plausible* — structural cuts can't leak.

## Worked fix: non-MECE → MECE

Slicing "why are sales down?":

- ✗ **Pricing** · **Online channel** · **New customers** · **The economy**
  - Overlap (not ME): an *online* sale to a *new* customer at the wrong *price* sits in three buckets.
  - Gap (not CE): existing-customer churn in physical stores fits *none*.

- ✓ Cut on one axis — **where the lost revenue comes from**:
  **Existing customers** (buying less / churning) · **New customers** (fewer acquired).
  Then split each by **price per unit** vs **units sold**.
  - ME: a given lost dollar is either existing or new, and either a price effect or a volume effect — never both.
  - CE: price × volume × (existing + new) spans *all* revenue. Nothing escapes.

Overlap repaired by picking a single axis; gap closed by an exhaustive split.

## Granularity

- **3–5 buckets** per group. Two is usually a false binary hiding a third option; six-plus means you haven't found the real grouping (combine into a parent level — see the pyramid in references/minto-pyramid.md).
- One axis per level. If buckets answer different questions, you've split on two axes at once — that's where overlaps breed.

## The "real structure vs grab-bag" smell test

Before shipping a grouped list, ask:

1. **Same axis?** Do all buckets answer one question (all "by cause"? all "by stage"?)? Mixed axes → overlap.
2. **Parallel?** Same grammatical shape, same altitude? A misfit usually marks a leaked or missing bucket.
3. **The leftover test.** Could a smart skeptic name a case that fits nothing? If yes → not CE.
4. **The both test.** Could a case fit two? If yes → not ME.
5. **Order.** Do the buckets have a natural sequence (time, size, priority)? Real structure tends to; a grab-bag is arbitrary.

If a group survives 1–5 it's MECE *and* it's an **inductive** group — items of one kind summed by a single "so-what" (vs deductive premise→conclusion; see references/minto-pyramid.md). Buckets you can't sum into one statement aren't really one group.

## Good vs bad — one cut

**Bad** (non-MECE) — three "customer" buckets on mixed axes:
`online customers · mobile customers · young customers`
A young person on a phone fits all three → not ME; an offline older buyer fits none → not CE.

**Good** (MECE) — re-cut on a *single* axis (channel), exhaustive:
`in-store · web · app` — every purchase happens in exactly one. If you then need age, add it as a
*second level*, never a second item in the same list.

Rule: **name the axis out loud before you list.** If you can't name one axis, it's a grab-bag, not a cut.

Run every grouped list through the full MECE check in the REVIEW audit — it's the horizontal-logic failure most decks ship with (see references/logic-errors.md).
