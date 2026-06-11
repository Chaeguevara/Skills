# Algorithmic Foundations for Folding & Fabrication

Distilled from MIT 6.006 / 6.046J / 6.042J, filtered through one question: what does this
tool do for crease patterns, unfoldings, linkages, fabrication workflows? Citations:
(concepts/...) = vault note. [bridge] = inferred connection, not stated in cited note.

## 1. Problem classification first

**Name the computational problem before designing.** "Fold this shape" hides several distinct problems — decide foldability, construct a CP, find a folding motion, order the folds — each with its own complexity (concepts/computational-problem). Compare costs asymptotically (concepts/asymptotic-notation).

**P / NP / NP-hard triage.** NP-hardness tells you when to stop hunting for a fast exact algorithm and pivot to approximation, heuristics, or restricted inputs (concepts/complexity-classes, concepts/np-completeness). Global flat-foldability is NP-hard even with MV given — local single-vertex is easy; reconciling layer orders across vertices is the hard part (concepts/flat-foldability-np-hardness). Certificate asymmetry: a *valid folded state* is checkable in poly time, so a design tool can always verify a candidate even when it can't search exhaustively [bridge].

Sanctioned escapes:
- **Restrict the input family.** Box pleating (45°/90° grid) → one universal hinge pattern folds any polycube (concepts/box-pleating). 1D map folding linear-time; structure = tractability (concepts/map-folding).
- **Approximate with a guarantee.** α-approximation: poly time, within factor α on *every* input; proof = compare against a relaxation/lower bound on OPT (concepts/approximation-algorithms). Use when minimizing paper waste / cut length under hardness [bridge].
- **Heuristics where verification is cheap.** Edge-unfoldability of orthogonal polyhedra NP-complete, yet Pepakura heuristics work decently — heuristic + cheap overlap check beats worst-case pessimism (concepts/edge-unfolding).

**Pseudopolynomial nuance.** O(nT) DP is polynomial in the *value* T, exponential in its bit-length (concepts/pseudopolynomial). When numeric parameters are small integers (grid resolution, panel counts, sheet units), pseudopolynomial DP is simply fast — general NP-hardness is not the binding constraint [bridge].

## 2. Graph thinking for folding objects

**Crease patterns, linkages, polyhedral surfaces ARE graphs**: crease intersections + segments; faces + shared creases (face dual); panels + hinges [bridge]. Basics, handshake lemma: (concepts/graphs-basics).

- **Representation:** adjacency lists O(V+E), the default — CPs are planar hence sparse, E = O(V) (concepts/graph-representation, concepts/planar-graphs).
- **Planarity:** Euler v − e + f = 2 forces e ≤ 3v − 6; free sanity checks on CP counts; guarantees O(V+E) ≈ linear (concepts/planar-graphs).
- **BFS/DFS, O(V+E):** BFS = shortest move sequence in state graphs → shortest fold sequence search [bridge]; BFS on face dual propagates fold angles/layer assignments outward panel by panel; DFS finds cycles/components/topological order (concepts/breadth-first-search, concepts/depth-first-search). Face cycles around interior vertices = where layer choices must reconcile = locus of Bern–Hayes hardness [bridge].
- **Spanning trees = the skeleton of unfolding.** In an edge unfolding, cut edges form a spanning tree of the polyhedron's edge graph; remaining edges become fold lines (concepts/edge-unfolding). Dually: kept (fold) edges form a spanning tree of the face dual — *choosing an unfolding IS choosing a spanning tree*; searching nets = searching spanning trees [bridge] (concepts/trees-and-spanning-trees).
- **MST + cut property:** weight dual edges by hinge desirability (length, strength, overlap risk), run Prim/Kruskal O(E log V) to pick a good fold tree — minimize total cut length as a principled net-selection heuristic [bridge] (concepts/minimum-spanning-tree).
- **Union-find, O(α(n)) amortized:** as cuts/tabs are committed, answers "are these panels already connected?" instantly; detects when a hinge would close a cycle (over-constrained net) (concepts/union-find) [bridge].
- **Topological sort:** model fold-order constraints ("A before B", "X stacked under Y") as a digraph; topo sort emits a valid fold/assembly sequence; a detected cycle is a *proof* no sequence exists (concepts/topological-sort) [bridge].

## 3. Shortest paths + computational geometry

**Pick by structure:** DAG → relax in topo order O(V+E); nonnegative weights → Dijkstra O(E + V log V); negative → Bellman-Ford O(VE) (concepts/weighted-shortest-paths). Geometric weights are nonnegative ⇒ Dijkstra default (concepts/dijkstra).

**Continuous analogue powers unfolding.** Source unfolding cuts the ridge tree (points with ≥2 shortest paths to source); star unfolding cuts shortest paths to every vertex (concepts/general-unfolding). This is Dijkstra's settle-by-increasing-distance wavefront made continuous (continuous Dijkstra / MMP geodesic algorithms) [bridge].

**Geometry primitives** (concepts/computational-geometry):
- **Sweep line** O((n+k) log n) segment intersection → CP integrity check (creases meet only at vertices); net-overlap detection in sheet layout [bridge].
- **Convex hull** O(n log n) → part bounding for nesting on stock [bridge].
- **Closest pair** O(n log n) divide-and-conquer → minimum-feature-size check vs kerf / min panel [bridge].
- Meta-lesson: exploit spatial order (sweep, coordinate D&C) before brute-forcing all-pairs checks. Robust orientation/CCW predicates: required background, not in vault [bridge].

## 4. Optimization patterns

- **DP (SRTBOT):** Subproblems, Relate, Topo order, Base, Original, Time (concepts/dynamic-programming). Fits 1D strip problems (1D map folding linear (concepts/map-folding)), interval/prefix crease problems, sheet-length packing via subset-sum O(nT) [bridge].
- **Greedy + exchange argument:** validity must be *proven* (swap optimal's choice for greedy's without loss); matroids = exactly when greedy optimal (concepts/greedy-algorithms). Warning transfers: greedy MV or layer assignment easily violates global consistency — that's the NP-hard part [bridge].
- **Divide & conquer:** master theorem on T(n) = aT(n/b) + f(n) (concepts/divide-and-conquer-recurrences); the closest-pair pattern is the cost model for recursive sheet/surface subdivision [bridge].
- **Flow / matching:** max-flow = min-cut; bipartite matching with Hall's condition (every S has |N(S)| ≥ |S|) (concepts/network-flow, concepts/bipartite-matching). Flaps→tree-features, parts→sheets, tabs→slots are bipartite assignments; Hall failure = *certificate of infeasibility* (k parts compete for < k slots), not a mere failed search [bridge].
- **Randomization:** random perturbation breaks degeneracies (collinear creases, coincident sweep events); Monte Carlo sampling = cheap probabilistic overlap check before exact verification; matches the "perturb then rank-test" rigidity recipe (concepts/randomized-algorithms) [bridge].

## 5. Proof / verification thinking

- **Induction = correctness engine** for recursive constructions; strong induction for varying-size splits (concepts/induction, concepts/strong-induction). Folds built crease-by-crease along a spanning tree → claims proved by induction on construction [bridge].
- **Invariants / state machines = fold-sequence verification.** Invariant true initially + preserved by every transition ⇒ holds in every reachable state (concepts/invariants-and-state-machines). Model a fold sequence as a state machine; candidate invariants: per-panel isometry/developability (intrinsic metric never changes), total area, per-vertex angle conditions. Violation pinpoints the offending step — a *debugging discipline* for fold simulators [bridge]. Model instance: total angle defect = 4π (Gauss–Bonnet) is why nets can't contain negative-defect vertices (concepts/polyhedron-unfolding).
- **Pigeonhole:** finitely many layers/slots vs more demands forces a stacking conflict — existence proofs without construction (concepts/pigeonhole-principle) [bridge].
- **Proof methods as debugging:** by-cases = degenerate-configuration analysis (collinear? coincident? boundary?); contradiction = impossibility results (assume a valid flat folding exists, derive violated invariant) (concepts/proof-methods). A failed proof attempt localizes a bug or a missing hypothesis [bridge].

## Synthesis

Classify the problem first (P? NP-hard? pseudopolynomial-friendly?); if hard, restrict the family or approximate with guarantees. Model the artifact as a graph (planar CP, face dual, hinge graph), then spend the cheap O(V+E) toolkit: BFS/DFS traverse, spanning trees unfold, MST/union-find choose and track cuts, topo sort orders folds. Dijkstra wavefront intuition for geodesic/source unfoldings; sweep/hull/closest-pair as geometric integrity checks. DP on sequential structure, greedy only with exchange argument, flow/matching for assignments. Verify with invariants preserved per fold step, proved by induction.
