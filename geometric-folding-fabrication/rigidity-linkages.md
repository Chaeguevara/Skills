# Rigidity, Linkages, Tensegrities — Will It Move (Only) As Intended?

Distilled from MIT 6.849 (Demaine). The deployable-structure questions: is it rigid, does
it deploy, does it jam. Citations: (LNN) = 6.849 Fall 2012 lecture, (concepts/...) = vault note.
Linear-algebra machinery (rigidity matrix, stiffness, SVD): see linear-algebra-toolkit.md.

## Rigid origami — the model for stiff materials

In **rigid origami**, faces are rigid panels; only creases rotate (concepts/rigid-origami). Use whenever the sheet is metal, acrylic, plywood, PCB, thick plastic.

- **Flat-foldable ≠ rigidly foldable.** A pattern can have a flat folded state with no rigid motion reaching it. Canonical failure: the **shopping bag** CP with height > w/2 has exactly two rigid states (open, flat) and **no rigid motion between them** — paper bags fold only because faces bend (L10). Simulate (Rigid Origami Simulator) before cutting.
- **Degree-4 vertices are the workhorse.** A flat-foldable degree-4 vertex (angles $\alpha, \beta, 180°-\alpha, 180°-\beta$) is a spherical 4-bar with **one DOF** (concepts/rigid-origami). Miura-ori-style all-degree-4 patterns give 1-DOF synchronized deployment — default choice for stiff deployables.
- **Single-vertex patterns are safe:** every folded state of a single-vertex CP is reachable rigidly (Streinu & Whiteley 2001), via the spherical Carpenter's Rule Theorem (L13). Trouble starts with multiple interacting vertices.

## Rigidity theory — testing whether a structure moves

A configuration is **rigid** if its only motions are global translations/rotations. Rigidity depends on the configuration, not just the graph; testing a *specific* configuration is **coNP-hard** (L11). Escape hatches, in order of use:

1. **Generic rigidity (combinatorial).** For generic vertex placements, rigidity is a property of the **graph alone** (L11, concepts/rigidity). Minimally generically rigid in $d$D: exactly $dn - \binom{d+1}{2}$ edges ($2n-3$ in 2D, $3n-6$ in 3D).
2. **Laman's theorem (2D answer).** Minimally generically rigid in 2D iff $2n-3$ edges **and** every $k$-vertex subset induces ≤ $2k-3$ edges — no over-braced subgraph stealing constraints (concepts/laman-theorem). Checkable by the **pebble game** in $O(nm)$: 2 pebbles per vertex; an edge is independent iff 4 copies can all be pebbled (L11). **Henneberg construction** (grow by degree-2 vertex additions / edge-split + degree-3) both characterizes and *builds* rigid 2D frameworks (L11).
3. **3D warning:** the $3n-6$ count is necessary but **not sufficient** — the "double banana" satisfies it and flexes. **No combinatorial characterization of 3D generic rigidity is known** (L11). In 3D you must use the rigidity matrix.
4. **Infinitesimal rigidity (any dimension).** Per bar $(v,w)$: $[C(v)-C(w)]\cdot[d(v)-d(w)] = 0$ on joint velocities $d$. Rows form the **rigidity matrix** $R$ ($|E|$ rows, $dn$ cols); infinitesimal motions $= \ker R$. **Infinitesimally rigid ⟺ $\operatorname{rank} R = dn - \binom{d+1}{2}$** (L12, concepts/infinitesimal-rigidity). Inf. rigid ⇒ rigid; flexible ⇒ inf. flexible; converses fail — a rigid config can carry an infinitesimal flex ("shaky" framework, bad engineering even though it doesn't move finitely). At generic configurations rigid = inf. rigid = generically rigid ⇒ **randomized poly test: perturb coordinates randomly, compute rank of $R$** (L12).

**Designer's recipe:** count edges (fast reject) → pebble game in 2D → in 3D or at symmetric geometry (which is exactly *non*-generic) build $R$ numerically at as-designed coordinates, check rank **and** conditioning. Symmetric deployables sit on the degenerate locus where generic results don't apply — always check actual coordinates.

## Tensegrities — cables, struts, prestress

A **tensegrity** has **bars** (fixed length), **cables** (only shorten), **struts** (only lengthen) (L12, concepts/tensegrity). Constraints: $=0$ bars, $\le 0$ cables, $\ge 0$ struts — motion space is a polyhedral cone, so infinitesimal rigidity is testable by **linear programming** (L12).

- **Equilibrium stress:** $s: E \to \mathbb{R}$, $s \ge 0$ on cables, $\le 0$ on struts, $\sum_w s(vw)[C(v)-C(w)] = 0$ at every joint.
- **Roth–Whiteley duality:** tensegrity infinitesimally rigid iff every cable/strut carries nonzero stress in some equilibrium stress **and** the all-bar version is rigid (L12).
- **Spiderwebs** (everywhere-positive equilibrium stress, boundary pinned) are infinitesimally rigid (Connelly). An origami tessellation rigid-folds (shrink-rotate) **iff its pattern is a spiderweb** (Lang & Bateman) — direct design test for tessellated deployables (L12).
- **Maxwell–Cremona:** equilibrium stresses on a planar framework ↔ **polyhedral liftings** (positive stress = mountain, negative = valley, zero = flat) — the bridge between prestress and 3D form (L12).

## Carpenter's rule vs locked linkages — will the mechanism deploy?

- **2D chains never lock:** every planar open chain straightens, every simple polygon convexifies, by a noncrossing motion; moreover an **expansive** motion exists (no inter-vertex distance ever decreases — expansion itself forbids crossing) (Connelly–Demaine–Rote; L12, concepts/carpenters-rule-theorem). A flat scissor/ruler mechanism cannot jam against itself.
- **2D trees CAN lock** (≥ 8 edges needed for locked trees) (L13). Branching planar mechanisms can jam — keep deployment paths chain-like or verify explicitly.
- **3D chains CAN lock:** **knitting needles** — 5-bar chain with both end bars longer than the sum of the middle bars is locked (L13, concepts/locked-linkage). Rule of thumb: avoid long-end/short-middle proportions; best known locked ratio 1 : 3+ε.
- **4D+ never locks.** Multiple short 3D chains can **interlock** (three 3-chains suffice; 2-chains never interlock) (L21).
- **Reachability is hard:** "fold configuration A to B" is **PSPACE-complete** for 2D trees and 3D chains (L13, L21). Don't solve it — design mechanisms with certifiable connectivity (2D chains, slender-adorned chains, 1-DOF rigid origami).

## Pseudotriangulations — constructive 1-DOF expansive mechanisms

A **pointed pseudotriangulation** (every face has exactly 3 convex corners; every vertex pointed) is minimally generically rigid; **remove one convex-hull edge ⇒ a mechanism with exactly one DOF whose motion is expansive** (Streinu) (L13, concepts/pseudotriangulation). Constructive recipe for planar deployment mechanisms guaranteed not to self-collide. Three chain-unfolding algorithms: ODE on the canonical expansive flex; pseudotriangulation steps ($n^{O(1)}$ steps, each 1-DOF); energy descent ($E = \sum_{vw}\sum_u 1/d(u,vw)$, crossing-avoiding since $E \to \infty$ on contact) (L13).

## Hinged dissections and adorned chains — shape-shifting hardware

Rigid panels hung on a chain ("adornments") can lock (three near-equilateral triangles do; apex angle < 90° has a locked stretch) — but **slender** adornments (every inward boundary normal hits the base segment) **never lock**: expansive motions of the underlying chain preserve non-intersection (L14). Triangles with apex ≥ 90° opposite the base are safe. **Universal hinged dissection exists:** one chain of hinged polygons refolds collision-free into **any finite set of equal-area polygons** (Bolyai–Gerwien dissection → hinge → subdivide → refine to slender) (L14, concepts/hinged-dissection). Takeaway: keep hinged panels slender and continuous reconfiguration comes for free.

## Kempe universality — mechanisms that draw

Any bounded piece of an algebraic curve is exactly the trajectory of one joint of some linkage ("sign your name") — contraparallelogram gadgets (multiplicator, additor, translator) + Peaucellier straight-line linkage; $\Theta(n^d)$ bars for degree $n$ (L10, concepts/kempe-universality-theorem). Kempe's 1876 proof had a parallelogram-flip bug; fixed by bracing (Kapovich–Millson, Abbott–Barton). Fabrication caveats: constructions allow bar crossings (planar non-crossing version **open**) and gadget counts explode — proof-of-concept only (Watt approximate vs Peaucellier exact straight line, L01).
