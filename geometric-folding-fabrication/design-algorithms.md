# Origami Design Algorithms for Fabrication

Distilled from MIT 6.849 (Demaine). What a designer needs: which design problems are
tractable, which are NP-hard, and the universality constructions that are correct by
construction. Citations: (LNN) = 6.849 Fall 2012 lecture, (concepts/...) = vault note.

## Vocabulary and the two-layer model

A **crease pattern (CP)** is the planar graph of fold lines; it records *where* paper folds, not *which way* (concepts/crease-pattern). The **mountain–valley (MV) assignment** labels each crease M or V; flipping the sheet swaps M↔V (L02). A CP can be foldable under one MV assignment and impossible under another — design tools must output both. CP + MV still says nothing about **layer order**, and layer order is where all the computational hardness lives (concepts/flat-foldability-np-hardness).

## Simple folds — the machine-foldable subset

A **simple fold** folds along one straight line by exactly ±180° (one-layer / some-layers / all-layers variants). This is what a brake press or folding machine can do — the fabrication-relevant fold model (concepts/simple-fold, L02).

- **1D strip (parallel creases):** every crease *pattern* flat-folds (accordion), but not every *MV pattern*. Exact characterization: an MV pattern flat-folds iff reducible by **crimps** (adjacent M+V pair with the segment between ≤ both neighbors) and **end folds** (end segment ≤ neighbor). Linear-time decidable (L02). Machine strategy: greedily crimp local minima; stuck ⇒ unfoldable.
- **2D map folding (m×n grid, axis-parallel):** simple-foldability decidable in **O(mn)** — a foldable map always presents a uniform all-M or all-V full line; peel as a sequence of 1D problems (L02). General (non-simple) flat-foldability of an MV map is **open even for 2×n** (concepts/map-folding).
- **Hardness boundary:** add 45° diagonals, or use non-rectangular orthogonal paper, and simple-foldability becomes (weakly) NP-hard via Partition (L07). **Design rule: keep machine-folded patterns orthogonal on rectangular stock — stay in the linear-time regime.**

## Single-vertex flat-foldability — the checkable conditions

For an interior vertex with consecutive angles $\theta_1,\dots,\theta_{2n}$ (concepts/single-vertex-flat-foldability, L03):

1. **Even degree** required.
2. **Kawasaki–Justin:** flat-foldable as CP iff $\theta_1 - \theta_2 + \theta_3 - \cdots = 0$ (alternating angles each sum to 180°) (concepts/kawasaki-theorem). Degree-4 with angles $\alpha,\beta,\alpha,\beta$, $\alpha+\beta = 180°$: automatic.
3. **Maekawa:** any valid MV assignment has $\#M - \#V = \pm 2$, so degree $2n$ ⇒ $(n{+}1, n{-}1)$ split (concepts/maekawa-theorem).
4. **Big–Little–Big:** the two creases bounding a strict local-minimum angle get **opposite** MV labels (concepts/big-little-big-lemma). Algorithm: repeatedly crimp a local-min angle and recurse; with Hull's equal-angle rule the full single-vertex test is **linear time** (L03).

Bern & Hayes also give a linear-time consistent MV assignment making *every* vertex locally foldable (L03). Trap: local-everywhere does **not** imply a global folding.

## The NP-hardness boundary — avoid solving, design by construction

- **Global flat-foldability of a CP is strongly NP-hard**; even given a flat-foldable MV pattern, **constructing a valid layer order is strongly NP-hard** (Bern & Hayes 1996; NAE-3-SAT reduction via pleat "wires" + "overtwist" clauses) (L07, concepts/flat-foldability-np-hardness).
- **Optimal tree-method disk packing is NP-hard** (3-Partition, strongly) (L07).
- Even "does some subset of one vertex's creases flat-fold" is NP-hard (Partition scaled to 360°) (L07).

**Practical consequence:** never write a solver deciding foldability of an arbitrary CP. Design inside **universality constructions correct by construction** — tree method, box pleating, Origamizer, fold-and-cut, maze folding. They output a CP *with* a known folded state, sidestepping the decision problem.

## Tree method pipeline (TreeMaker)

Target: fold a square into a **uniaxial base** — all flaps perpendicular to one axis; the shadow projection equals your metric stick-figure tree (concepts/uniaxial-base, L04). Pipeline (concepts/tree-method, concepts/universal-molecule):

1. **Abstract** the model as a metric tree (leaf = flap, internal edge = body segment).
2. **Pack:** place leaf $i$ at paper point $p_i$ maximizing scale $\lambda$ s.t. $d(p_i,p_j) \ge \lambda\, d_{tree}(i,j)$ (paper distance ≥ tree distance, always). Geometrically: leaves = **circles** of radius flap-length, internal edges = constant-width **rivers**. Optimal packing NP-hard (L07) — use Lang's nonlinear optimizer or hand-pack.
3. **Active paths:** taut pairs (distance exactly $\lambda d_{tree}$) become ridge creases, partitioning the paper into polygons.
4. **Fill molecules:** each convex polygon gets Lang's **universal molecule** (straight-skeleton-like inward shrink, bisectors + perpendiculars, **gusset** inserted when a new active path appears; rabbit-ear for triangles) (L04). Result: CP guaranteed to fold to the uniaxial base.
5. **Shape** the base into the model (artistic step — no algorithm; L05).

Scale intuition: $n\times n$ grid of unit flaps costs paper side $\Theta(n)$ but flattened perimeter $\Theta(n^2)$ (Margulis napkin, L04) — many long flaps are exponentially expensive; thick flaps cost circle area.

## Box pleating + universal hinge patterns — CNC/robotic fabrication

**Box pleating** restricts creases to a square grid + 45° diagonals (concepts/box-pleating). Payoff: one fixed $n\times n$ box-pleat **universal hinge pattern** contains foldings of **any polycube of $O(n)$ cubes** — one manufactured hinge layout, many shapes ("origami transformers", programmable matter) (L07). A **cube gadget** consumes $O(1)$ rows/columns per cube; build any polycube by post-order spanning-tree traversal; $\Theta(n)$ cubes from $n\times n$ sheet is worst-case optimal. **Maze folding:** any orthogonal maze extruded from a square folds at **constant scale factor 3** — near-zero waste (L07). For self-folding sheets with prefab hinges, box pleating is the canonical hinge layout.

## Fold-and-one-cut — single-pass cutting of arbitrary outlines

**Theorem:** any planar graph of straight segments (polygons, letters, nested shapes) can be flat-folded onto one line so **one straight cut** produces it (L08, concepts/fold-and-one-cut).

- **Straight-skeleton method** (practical): compute the straight skeleton; skeleton edges bisect adjacent cut edges ⇒ folding on them aligns cuts; add **perpendiculars** from skeleton vertices (reflecting off skeleton edges) to satisfy Kawasaki. MV: skeleton edge M if bisecting a convex angle, V if reflex; cut edges V; perpendiculars alternate (L08). Failure mode: perpendiculars can spiral (finite on finite paper); dense only at irrational angle ratios — conjectured probability-0.
- **Disk-packing method** (always works, pseudopolynomial, impractical): thicken cuts ±ε, pack disks, triangle/quad decomposition, rabbit-ear/gusset molecules, sink the excess (L08).
- **Simple-fold variant:** all-layers simple folds suffice in poly time for polygons with margin; all-layers-foldable *convex* polygon needs a line of symmetry (L08).

## Efficiency, Origamizer, architectural origami

- **Universality vs efficiency:** anything folds — any silhouette/polyhedron from a big enough bicolor square via strip folding, area = surface area + ε with absurdly thin strips (L02). Efficiency is the real design problem. Checkerboard benchmark: classic methods need perimeter ≥ 2n; 2009 square-visiting method achieves $n^2 + O(n)$ perimeter, wins for n > 16 (L04).
- **Origamizer** (Tachi; Demaine & Tachi): practical algorithm folding **any polyhedral surface, seamless and watertight**; faces placed on paper, excess hidden in **tuck-proxy** tabs along edge bisectors; scale optimization heuristic (L04). Production tool for freeform paneled surfaces.
- **Architectural / rigid-aware tools** (L06): Tachi's **Rigid Origami Simulator**, **Freeform Origami** (deform a pattern preserving developability/flat-foldability), cylindrical origami, **thick origami** (hinge offsets for panel thickness). For deployables the binding constraint is rigid foldability (see rigidity-linkages.md), not flat foldability. Self-folding sheets (PC-MEMS, Hawkes et al. 2010) actuate a universal hinge pattern (L01, L06).
