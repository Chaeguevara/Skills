---
name: geometric-folding
description: Reference knowledge base for geometric folding theory. Use when the user asks about origami math, crease patterns, flat-foldability, Maekawa's theorem, Kawasaki's theorem, local foldability conditions, mountain-valley assignments, or any computational/mathematical origami topic.
argument-hint: [specific theorem, concept, or folding problem]
allowed-tools: Read
---

# Geometric Folding — Knowledge Reference

Authoritative knowledge base for mathematical and computational origami.

## Trigger
Load whenever the session touches folding theory, crease patterns, or origami algorithms: "origami math", "crease pattern", "flat-foldable/flat-foldability", "Maekawa", "Kawasaki", "local foldability", "MV / mountain-valley assignment", "rigid origami", "degree-4 vertex".

## Steps
1. Classify the question and answer from the matching Notes section below:
   - Term definition → Core Vocabulary table.
   - Theorem statement / why it holds → quote the exact theorem block (Maekawa, Kawasaki) including formula and proof sketch.
   - "Is this vertex flat-foldable?" → run the algorithm in step 2.
   - MV assignment reasoning → Local Foldability Graph + Big-Little-Big Angle Pattern.
   - Whole crease pattern → Global Flat-Foldability (state NP-hardness, Bern & Hayes 1996).
   - Rigid folding / degree-4 → Degree-4 Vertex section.
2. Single-vertex flat-foldability algorithm — execute exactly:
   ```
   Input: angles α₁…α₂ₙ around a vertex
   1. Check degree is even. If odd → NOT foldable.
   2. Check Kawasaki: Σ odd angles = Σ even angles = 180°. If not → NOT foldable.
   3. Enumerate MV assignments satisfying Maekawa (|M-V|=2).
   4. For each candidate: check layer ordering (no penetration).
   5. Any valid assignment found → vertex IS locally flat-foldable.
   ```
3. For extended proofs, worked examples, and algorithm pseudocode: Read **[theorems-deep.md](theorems-deep.md)**.

## Expected result
Answer names the theorem used and shows its exact condition with the user's numbers plugged in: degree parity, both alternating angle sums (= 180° each), MV counts with `|M − V| = 2`. A foldability verdict states which check failed, or exhibits a valid MV assignment.

## Failure table
| Symptom | Cause | Fix |
|---|---|---|
| Odd-degree vertex judged foldable | even-degree check skipped | odd number of creases → never flat-foldable |
| Maekawa holds but vertex still won't fold | Maekawa is necessary, not sufficient on its own | also check Kawasaki + layer ordering |
| Kawasaki holds but paper self-penetrates | layer ordering ignored | enumerate MV candidates; reject any where paper passes through paper |
| "Fast algorithm" claimed for a whole CP | global flat-foldability is NP-hard (Bern & Hayes 1996) | only per-vertex checks + global consistency reasoning exist |

## Don't
- Don't claim Maekawa or Kawasaki alone proves flat-foldability — both (plus even degree) must hold simultaneously for local; layer ordering on top for global.
- Don't apply the single-vertex conditions to boundary vertices — they hold at **interior** vertices only.
- Don't conflate flat-foldable with rigidly foldable (see Degree-4 Vertex).
- Don't answer deep-proof questions from memory when [theorems-deep.md](theorems-deep.md) exists — Read it.

## Notes

### Core Vocabulary
| Term | Definition |
|------|-----------|
| **Crease pattern (CP)** | Flat diagram showing all fold lines on the unfolded sheet |
| **Mountain fold (M)** | Fold away from you; ridge faces up |
| **Valley fold (V)** | Fold toward you; groove faces up |
| **MV assignment** | Labeling of every crease as M or V |
| **Interior vertex** | A vertex strictly inside the sheet (not on boundary) |
| **Flat-foldable** | A CP that can fold into a flat (zero-thickness) state |
| **Simple vertex** | A single interior vertex with `2n` creases emanating from it |
| **Developable surface** | A surface that can be unrolled flat without distortion |

### Maekawa's Theorem (combinatorial / MV)
> **At every interior vertex of a flat-foldable crease pattern, the number of mountain folds and valley folds differ by exactly 2.**

For a vertex with `M` mountain and `V` valley folds: `|M - V| = 2`. Equivalently:
- `M - V = +2` or `M - V = -2`
- Total creases at the vertex = `M + V = 2n` (always even)
- Valid combinations for `2n` creases: `(n+1, n-1)` or `(n-1, n+1)`

Consequences:
- A vertex with an **odd** number of creases cannot be flat-foldable.
- The parity of M and V is always different (one odd, one even) — unless `2n` allows it.
- Maekawa is a **necessary** condition for flat-foldability, not sufficient on its own.

Proof sketch: traverse around the vertex; each M contributes +1 and each V contributes -1 to a winding argument. For the paper to close flat, the net signed count must equal ±2 (one full ±180° turn excess).

### Kawasaki's Theorem (geometric)
> **A single interior vertex with 2n creases is flat-foldable iff the alternating sum of consecutive angles equals 180°.**

For angles `α₁, α₂, …, α₂ₙ` around the vertex:
```
α₁ - α₂ + α₃ - α₄ + … + α₂ₙ₋₁ - α₂ₙ = 0
```
equivalently `α₁ + α₃ + α₅ + … = α₂ + α₄ + α₆ + … = 180°` (odd-indexed angles sum to 180°; even-indexed angles also sum to 180°).

Key points: Kawasaki is **geometric**, Maekawa is **combinatorial (MV)**; both must hold simultaneously for local flat-foldability. For `2n = 4` creases (degree-4 vertex): exactly one angle condition — simplest case.

### Local Foldability
**Local flat-foldability** asks: can a single interior vertex fold flat, ignoring the rest of the sheet? Necessary & sufficient conditions (single vertex): (1) **even degree** `2n`; (2) **Kawasaki**; (3) **Maekawa**. All three must hold; together they are sufficient for a **single vertex** in isolation.

**Local Foldability Graph (LFG)** — tool for reasoning about valid MV assignments at a vertex:
- **Nodes** = possible MV assignment sequences around the vertex.
- **Edges** = valid transitions (assignments consistent with foldability rules).
- Encodes all 2^(2n) MV combos, pruned by Maekawa and layer ordering constraints.
- Degree-4 vertex (`n=2`): 16 total → 6 satisfy Maekawa → further reduced by layer conditions.

**Layer ordering constraint**: when two layers of paper overlap after folding, their stacking order must be consistent (no paper passing through paper). This is the hardest part of global foldability.

### Global Flat-Foldability
Global flat-foldability (entire CP, not just one vertex) is **NP-hard** in general (Bern & Hayes 1996). Global conditions:
- Every interior vertex satisfies Kawasaki and Maekawa locally.
- MV assignments are **globally consistent** — no paper-penetration anywhere.
- **Justin's non-crossing condition**: crease lines from different vertices must not cause paper layers to intersect.

Simple foldability: **simple folds** (one straight crease across the whole sheet) are always foldable; complexity arises with multiple intersecting creases.

### Degree-4 Vertex — Key Special Case
Most common in origami design. Four creases, angles `α, β, α, β` where `α + β = 180°` (Kawasaki auto-satisfied when opposite angles are equal). MV assignments satisfying Maekawa: `3M1V` or `1M3V`. **Rigid foldability** of a degree-4 vertex requires one crease to bisect the angle between the other two (the "ruling" crease) — enables rigid origami (no face bending).

### Big-Little-Big Angle Pattern
At any flat-foldable vertex, the creases can be ordered so there is always a "small" angle sandwiched between two larger angles. The fold direction of the bisected crease is forced: the single crease inside the smallest sector **must differ** in MV from the two creases bounding that sector. This gives a local forcing rule used in MV assignment algorithms.

### Key Theorems Summary
| Theorem | Statement | Type |
|---------|-----------|------|
| Maekawa | `|M−V|=2` at every interior vertex | Combinatorial (MV) |
| Kawasaki | Alternating angles = 180° | Geometric |
| Bern-Hayes | Global flat-foldability is NP-hard | Complexity |
| Justin | Non-crossing condition for global consistency | Global |
