# Polyhedra: Unfolding & Folding for Sheet Fabrication

Distilled from MIT 6.849 (Demaine). Cutting 3D surfaces into flat one-piece nets, and the
reverse — gluing flat blanks into 3D shapes. Citations: (LNN) = 6.849 Fall 2012 lecture,
(concepts/...) = vault note.

## The decision table (memorize this)

Unfold a polyhedron's surface to one flat **non-overlapping** piece (a net):

| | edge unfolding | general unfolding |
|---|---|---|
| **convex** | **OPEN** (Dürer 1525) — no counterexample, no proven algorithm | **ALWAYS works** (source/star) |
| **nonconvex** | **NOT always** — counterexamples exist | **OPEN** (genus 0); orthogonal solved |

## Edge unfolding — what CAD "unfold along edges" actually risks

Cuts restricted to edges; cut edges form a spanning tree of the edge graph (concepts/edge-unfolding). For convex solids no counterexample known, but **random spanning-tree unfoldings frequently self-overlap** (observed 13–42 overlaps on test solids) and every proposed algorithm has a failing case (Lucier 2006) (L15). For **nonconvex** solids edge unfolding can be **impossible**: spiked-tetrahedron families where *every* edge unfolding overlaps (Bern et al. 2003), even with triangulated faces (L15). Deciding edge-unfoldability of orthogonal polyhedra is **NP-complete** (concepts/edge-unfolding).

**Practical rule:** treat edge unfolding as heuristic search (Pepakura-style works decently); always run an overlap check; on failure fall back to general/vertex unfolding or split into multiple nets.

## General unfolding — guaranteed nets for convex shapes

Allow cuts across face interiors ⇒ **every convex polyhedron unfolds without overlap** (L15, concepts/general-unfolding):

- **Source unfolding:** pick source $x$; cut the **ridge tree** (cut locus — points with ≥ 2 shortest paths to $x$); every point unfolds along its unique shortest path. Provably non-overlapping (Sharir–Schorr; Mitchell–Mount–Papadimitriou). Net is star-shaped about $x$ — compact, nests well.
- **Star unfolding:** cut shortest paths from $x$ to **every vertex**; also provably non-overlapping (Aronov & O'Rourke 1992). Spikier net, different seam placement.

Cost: cuts cross faces, so panels split mid-face — fine for laser-cut sheet with score lines, ugly for prefab panels. Curvature bookkeeping: total angle defect $= 4\pi$ (Gauss–Bonnet); a net cannot contain a negative-defect vertex in its interior — that's the overlap engine (concepts/polyhedron-unfolding).

## Vertex unfolding and orthogonal polyhedra

- **Vertex unfolding:** cuts on edges but the net may connect through **single vertices** (hinged-chain of faces). **Every triangulated manifold (even nonconvex) has one, computable in linear time** — build a **facet path** visiting each facet once via vertex adjacencies, lay facets in a vertical slab strip (L16, concepts/vertex-unfolding). Triangulate the mesh ⇒ a point-connected one-piece layout always exists; physical joints at shared points need tabs. Not universal beyond triangulations (truncated cube has no facet path; topologically convex counterexample, Abel–Demaine 2011).
- **Orthogonal polyhedra:** genus-0 orthogonal polyhedra **always generally unfold** (Damian–Flatland–O'Rourke 2007) — slice with planes through every vertex into **bands**, unfold the band tree by DFS in a spiraling strip (L16). Catch: general algorithm needs exponential grid refinement; practical classes are cheap — orthotubes, orthoterrains, well-separated orthotrees 1×1; orthostacks 2×1; Manhattan towers 5×4. **Grid unfolding** of general orthogonal polyhedra: open. For machine enclosures / voxel-like housings: orthostack/orthotube decompositions give certified one-piece nets.

## Folding direction: Cauchy + Alexandrov — flat blank → unique convex solid

- **Cauchy's rigidity theorem (1813):** convex polyhedra with congruent faces glued the same way are congruent; a convex polyhedron with rigid faces **cannot flex** — true even with creased faces (Alexandrov 1958) (L16, concepts/cauchy-rigidity-theorem). Consequence: a closed convex shell is automatically rigid once its faces are — no bracing needed. **Convexity essential:** flexible nonconvex polyhedra exist (Connelly); the **Bellows theorem** says their volume stays constant while flexing (L11). Strictly convex triangulated skeletons are infinitesimally rigid (Dehn 1916) — a geodesic dome of triangles is stiff as a bar framework (L11).
- **Alexandrov's theorem (1941):** every **convex polyhedral metric** on a sphere (locally flat except finitely many cone points each ≤ 360°, total curvature $4\pi$) is realized by a **unique** convex polyhedron (L17, concepts/alexandrov-theorem). Fabrication form: glue a flat polygon's boundary to itself with (a) noncrossing sphere-forming gluing, (b) **≤ 360° of material at every point** — an **Alexandrov gluing** — and exactly one convex 3D shape results. *Certify the shape exists before computing it.*
- **Computing the shape:** Alexandrov's proof nonconstructive; Bobenko–Izmestiev (2006) constructive (ODE driving curvatures → 0 from the geodesic Delaunay triangulation), pseudopolynomial with absurd exponents (L17). In practice: run it as numerical optimization, or fold physically; uniqueness guarantees the result.

## Gluing trees — searching the space of foldings

A **gluing tree** is the combinatorial seam structure of a self-gluing (concepts/gluing-tree). Pruning facts (L17): each leaf is a "zipped" vertex or a **fold point** (boundary point with ≥ 180° on each side); total curvature 720° ⇒ **≤ 4 fold points**; **rolling belts** are the only source of infinitely many gluings, ≥ 4 belts impossible.

Complexity (L18): general gluings $2^{\Theta(n)}$, poly-time decision **open**; **edge-to-edge** gluings decidable in **$O(n^3)$** by DP over chains; **bounded sharpness** (all angles ≤ 360°−ε, e.g. convex polygons) ⇒ only $n^{O(1)}$ gluings, poly enumeration. **Every convex polygon folds** via **perimeter halving** (continuum of convex solids as the split point varies); **ungluable polygons exist** (a reflex vertex with < 90° free kills all gluings) (L17). Showpiece: Latin cross → 5 edge-to-edge gluings, 85 general, **23 distinct convex polyhedra** incl. the cube (L18).

**Designer's path:** restrict to edge-to-edge gluings (poly DP) → realize via Alexandrov.

## D-forms — doubly-curved shells without dies

Glue two flat **convex** blanks of equal perimeter rim-to-rim: smooth Alexandrov (Pogorelov 1973) guarantees a unique convex **D-form**; one blank with perimeter halved gives a **pita form** (L17, L19, concepts/d-form). Provable: surface is **crease-free except at the seam** and equals the **convex hull of its seam curve** (Demaine & Price 2009). Recipe: cut two equal-perimeter convex blanks (sheet/fabric/steel), weld/sew the rims — a rigid doubly-curved shell with no forming dies. Mark matching arc-length tics before joining.

> **Smooth-side bridge:** a *developable* surface (Gaussian curvature K = 0) is the smooth analog of a flat net — it unrolls without distortion (cylinders, cones, tangent surfaces). A doubly-curved (K ≠ 0) target cannot flatten (Theorema Egregium) — strip-panelize into developables or use a D-form. The CAD/CAM machinery for K, developability, geodesic seams, and offset/toolpath lives in **cad-cam-surfaces.md** (MIT 2.158J).

## Pleats, hypars, curved creases — the straight-crease trap

**Nonexistence theorem (L09, concepts/hypar-pleat-folding):** with flat faces, an uncreased flat region stays flat and a **straight crease stays straight**. Hence the concentric-square **hypar** CP has **no folded state with flat faces** — the famous model "exists" only because paper bends between creases (Demaine, Demaine, Hart, Price, Tachi 2009/10).

Implications: (1) a hypar in stiff material needs **extra diagonal creases per trapezoidal ring** (triangulate — then it genuinely folds) or **curved creases**; (2) any rigid-quad simulation of a hypar-like pleat pattern is solving an infeasible system — triangulate first; (3) for intentional curved surfaces use **curved creases**: each side is a developable ruled surface, rulings reflecting across the crease (Huffman; circular pleats give the curved hypar analogue) (L09). Every orientable polyhedral surface *has* a flat-folded state (via disk-packing fold-and-cut), but a *continuous* flattening motion is the hard/open part (L08).

## Dehn invariant — why 3D "recut" fabrication fails

2D: any two equal-area polygons are scissors-congruent (Bolyai–Gerwien), even hinge-able (L14). 3D: equal volume **not** enough — the **Dehn invariant** $\sum_e \ell(e) \otimes \theta(e) \in \mathbb{R}\otimes_{\mathbb{Q}}(\mathbb{R}/\pi\mathbb{Q})$ must also match: cube vs regular tetrahedron differ (Hilbert's 3rd problem); volume + Dehn invariant together sufficient (Sydler) (concepts/dehn-invariant, L14).

Consequence: "cut solid stock, reassemble into another solid" is generally **impossible in 3D** — check the Dehn invariant before promising material reuse. **Surface refolding** is the workable alternative: a regular tetrahedron and a $1\times1\times(\sqrt3-\tfrac12)$ box share a common unfolding; infinitely many box pairs refold into each other (L19) — one flat blank, two different boxes.
