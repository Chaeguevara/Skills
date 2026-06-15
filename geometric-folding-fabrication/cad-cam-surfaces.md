# CAD/CAM Surfaces: Shape Interrogation for Fabrication

Distilled from MIT 2.158J (Patrikalakis & Maekawa, *Shape Interrogation for CAD/CAM*). The
**surface side** of fabrication: the curve/surface geometry your CAD kernel (Rhino, NURBS)
actually manipulates, and how to interrogate it for manufacturability — offsets (toolpath /
thickness / kerf), developability (flat-sheet panels), curvature (fairing, where offsets
break), intersection robustness, and the measure-vs-model inspection loop. The folding files
cut *flat sheet into folds*; this file covers *designing and machining the surfaces
themselves*. Citations: (2.158 LNN) = lecture, (concepts/... or courses/2.158j-...) = vault note.

## Offsets — the most fabrication-critical operation (memorize the cusp rule)

An offset is the locus at signed normal distance $d$: $\mathbf{r}_d=\mathbf{r}+d\,\mathbf{n}$
(curve), $\mathbf{r}_d=\mathbf{r}+d\,\mathbf{N}$ (surface) (2.158 L13). This **is** your
toolpath (ball-endmill center rides the surface offset by tool radius), your **thickness**
(shell/membrane gap), and your **kerf** allowance. Two hard facts every fabricator hits:

- **Cusp / self-intersection at $\kappa = -1/d$.** A planar offset pinches to a cusp exactly
  where the progenitor curvature reaches $\kappa=-1/d$ — i.e. the offset distance equals the
  local radius of curvature on the **concave** side. For surfaces, the offset degenerates
  where $d = -1/\kappa_1$ or $-1/\kappa_2$ (a principal radius, see Curvature below). **A
  concave feature tighter than the tool/thickness radius gouges.** Toolpath rule: tool radius
  $r$ must be **smaller than the smallest concave radius of curvature** of the part, or the
  endmill cannot reach without overcutting.
- **Self-intersections are global, not local.** Detecting cusps locally ($\kappa=-1/d$) is not
  enough — a concave bay narrower than $2|d|$ folds the offset over itself far from any cusp.
  You must **intersect the offset with itself** and trim the loops (2.158 L13). Naive
  `offset_curve` output is *raw*; always self-intersect-and-trim before cutting.

**Offsets are generally not polynomial** — the unit normal carries a $1/|\dot{\mathbf r}|$, so
the exact offset of a NURBS curve is not NURBS; Rhino/CAD stores an **approximation within
tolerance**. Carry that tolerance into kerf/fit budgets. (This is the continuous parent of the
folding skill's panel-thickness/kerf accommodation — same math, smooth case.)
Vault: courses/2.158j-computational-geometry/L13-offsets.

## Developable surfaces — the flat-sheet manufacturability test (K = 0)

A surface is **developable** iff its **Gaussian curvature $K\equiv 0$** everywhere — exactly
the surfaces that **flatten to a plane without stretching or tearing** (2.158 L20). This is the
surface analog of the folding skill's "unroll": Rhino's `unroll_surface` succeeds iff the
surface is developable; failure ("not developable") *is* the $K\ne 0$ test. Equivalent
characterizations to recognize on sight:

- **Ruled + single tangent plane along each ruling** ⇒ developable: **cylinders, cones,
  tangent-developables** (the only smooth developables). A general ruled/lofted surface is
  *not* automatically developable — only when consecutive rulings share a tangent plane.
- $K=\kappa_1\kappa_2=0$ ⇒ **one principal curvature is zero** at every point.

**Manufacturing payoff:** developable panels are made by **rolling/bending flat stock** — no
stretch-forming dies, low labor, cheap tooling, easy repair (ship plating, car body panels,
HVAC ducting, sheet-metal enclosures). The flattening **is the cut pattern**. So:

- Smooth doubly-curved target ($K\ne0$, e.g. a sphere — impossible to flatten by Gauss's
  *Theorema Egregium*) → approximate by a **strip model of developable pieces** (`loft_curves(
  loft_type="straight")` per strip), or accept stretch-forming. Map a sphere flat and it
  *must* distort — same theorem that forbids a perfect world map.
- Faceted target → planar panels (trivially $K=0$ per facet).

Cross-link: this is the smooth twin of polyhedra-unfolding.md (a developable is a "smooth net");
6.849 curved-crease sculptures are developable patches meeting along curved seams.
Vault: courses/2.158j-computational-geometry/L20-geodesics-developables-umbilics.

## Curvature — the dial behind fairing, offsets, and developability

Local surface geometry compresses into two $2\times2$ forms (2.158 L3):

- **First fundamental form** $\mathrm{I}=E\,du^2+2F\,du\,dv+G\,dv^2$ ($E=\mathbf r_u\!\cdot\!
  \mathbf r_u$, etc.) — the **intrinsic metric**: lengths, angles, area $dA=\sqrt{EG-F^2}\,du\,dv$,
  geodesics. Positive definite ($EG-F^2=|\mathbf r_u\times\mathbf r_v|^2>0$).
- **Second fundamental form** $\mathrm{II}=L\,du^2+2M\,du\,dv+N\,dv^2$ — the **bending**.
- **Normal curvature** in a direction = $\mathrm{II}/\mathrm{I}$; its extremes are the
  **principal curvatures** $\kappa_{\max,\min}=H\pm\sqrt{H^2-K}$ along orthogonal principal
  directions.
- **Gaussian $K=\dfrac{LN-M^2}{EG-F^2}=\kappa_1\kappa_2$** (intrinsic — Theorema Egregium);
  **mean $H=\dfrac{EN+GL-2FM}{2(EG-F^2)}=\tfrac12(\kappa_1+\kappa_2)$** (extrinsic).
  $K>0$ elliptic (dome), $K<0$ hyperbolic (saddle), **$K=0$ developable** (cylinder/cone).

Fabrication uses:
- **Developability test**: $K=0$ everywhere (above).
- **Offset feasibility**: smallest concave principal radius $\min(1/|\kappa_i|)$ bounds tool
  radius / shell thickness (offset degenerates at $d=-1/\kappa_i$).
- **Fairing**: a surface/curve is *fair* when **curvature-continuous ($C^2$) with curvature
  almost piecewise-linear, fewest monotone spans** — judged on a **curvature / porcupine plot,
  not the rendered shape** (2.158 L8). Screen renders hide defects; curvature plots expose
  them. Flipping the normal flips $H$ and each $\kappa_i$ but **not $K$** (product of two flips).
Vault: courses/2.158j-computational-geometry/L03-differential-geometry-of-surfaces, L08-fitting-fairing-generalized-cylinders.

## NURBS / B-splines — what your CAD curves and surfaces *are*

Rhino, IGES/STEP, and CNC controllers all store **NURBS**; know the dials (2.158 L6):

- **B-spline**: $\mathbf P(u)=\sum \mathbf R_i N_{i,k}(u)$, basis from **Cox–de Boor** recursion
  over a **knot vector** $T$ (length = #control points + order $k$). Properties: partition of
  unity + positivity ⇒ **convex hull**; **local support** (a control point moves only $k$
  spans — *local editing*); continuity $C^{k-2}$ at a simple knot, dropping to $C^{k-\rho-1}$ at
  a knot of multiplicity $\rho$ — so **knot multiplicity is a continuity dial** (bump to
  $\rho=k-1$ for a deliberate crease/corner).
- **NURBS** = rational: $\mathbf R(u)=\dfrac{\sum w_i\mathbf R_i N_{i,k}(u)}{\sum w_i N_{i,k}(u)}$,
  weights $w_i>0$. Represents **exact conics** (circle, ellipse) that polynomials can't;
  $w_i\equiv1$ recovers the polynomial case. **Negative/zero weights destroy the convex-hull
  guarantee** — keep $w_i>0$.
- Evaluate/refine with the **de Boor algorithm** (stable convex combinations); **knot insertion**
  adds control without changing the curve (finer local edits, subdivision for intersection).
- Surfaces are **tensor products** $\sum_i\sum_j \mathbf R_{ij}N_{i,k}(u)N_{j,l}(v)$ — same dials
  in two directions.

Bézier (the degree-$n$ special case) evaluates by **de Casteljau** (repeated linear interp) —
robust and gives **subdivision for free** (2.158 L4). Design in geometric bases (Bézier/Hermite
control points), never the power/monomial basis (meaningless coefficients, ill-conditioned).
Vault: courses/2.158j-computational-geometry/L04-spline-curves, L06-b-splines-and-nurbs.

## Surface intersection & robustness — the reality behind every trim/Boolean

Trimming, Boolean (B-rep boundary evaluation), blend rails, and offset self-intersection all
reduce to **surface×surface intersection** (2.158 L10) — and floating point makes "do they
meet?" genuinely **decision-unstable**. Method by degree:

- **Analytic (implicitize + solve)** — best for low degree ($\le3$); resultant degree and
  conditioning explode beyond.
- **Subdivision (projected-polyhedron / bounding boxes)** — best for high degree; recursively
  box each piece (convex-hull property), discard non-overlapping pairs. **Root existence is
  *guaranteed* in interval/rational arithmetic** — the only way to *not miss* an intersection.
- **Marching** — trace the intersection curve along tangent
  $\mathbf t=(\mathbf R_{1u}\times\mathbf R_{1v})\times(\mathbf R_{2s}\times\mathbf R_{2t})$
  (cross of the two surface normals), **Newton-correcting** back onto both surfaces. Fast once
  started; must find a start on **every branch** and fight straying/looping/singularities.

Practical recipe: **bounding-box + subdivision to isolate, then Newton/marching to polish.**
The three robustness demons — **missed roots** (kill with guaranteed subdivision),
**straying/looping** (step + Newton + loop detection), **tangential singularities** (Jacobian
rank-deficient, Newton stalls → use minimization $\min(f^2+g^2)$ + exact arithmetic). When
correctness (not a picture) matters near tangencies, **use interval/rational arithmetic**.
Vault: courses/2.158j-computational-geometry/L10-intersections-nonlinear-solvers-robustness.

## Geodesics — shortest seams, tape-laying, and unfold paths

A **geodesic** is a locally shortest surface path — **geodesic curvature $\kappa_g=0$** (all
bending is normal to the surface) (2.158 L20). Solved as a 2nd-order ODE boundary-value problem
in surface parameters. Fabrication uses: **plate/panel seams** along geodesics minimize material
and distortion; **filament/tape winding** and composite layup follow geodesics; **robot/CNC
surface paths**. On a developable, geodesics unroll to **straight lines** (e.g. cylinder
geodesics are helices — unroll flat, draw the straight line, roll back). This is the smooth
cousin of 6.849 source-unfolding shortest paths. Caution: geodesics are only *locally* shortest;
multiple can join two points (sphere) — the BVP can have several solutions.

## Solid modeling — when you need a watertight, classifiable solid

For volume, mass properties, interference, and meshing you need a **solid**, not a surface (only
a solid answers "is this point in/on/out?") (2.158 L1, L14):

- **CSG**: tree of **regularized Booleans** ($\cup^*,\cap^*,-^*$ — closure of interior, no
  dangling debris) on primitives. Always valid, compact, easy point-membership (per-primitive
  implicit tests). **No explicit faces** → must **boundary-evaluate** (= surface intersection,
  L10) to render/mesh/machine.
- **B-rep**: explicit faces/edges/vertices + topology. Query-friendly but validity must be
  maintained via **Euler operators**; any valid 2-manifold satisfies the **Euler–Poincaré
  formula $V-E+F-L_i=2(1-G)$** ($G$ = genus / through-holes; $L_i$ = interior face loops) — a
  cheap integrity check (a torus gives $0$, a cube gives $2$). Compare 6.849 polyhedra Euler
  relation.
- **Mass properties** (volume, centroid, inertia) compute **exactly via the divergence theorem**
  — turn the volume integral into a sum of boundary-face integrals: volume
  $=\tfrac13\iint_{\partial V}\mathbf r\!\cdot\!\mathbf N\,dA$ (2.158 L19). Sign depends on the
  **outward** normal. Voxel/octree decomposition is the approximate alternative (memory
  $O(1/h^3)$ uniform; octree is adaptive).
Vault: courses/2.158j-computational-geometry/L14-csg-and-brep, L19-...

## Inspection loop — registering a scan to the model (ICP)

Closing the manufacturing loop: align measured/scanned points to the CAD model to check
tolerances (2.158 L21). **Coarse**: align principal axes / inertia moments (PCA). **Fine**:
**ICP (Iterative Closest Point)** — alternate (1) closest-point correspondence (foot-point: the
data→surface vector is along the normal, a $2\times2$ Newton, sped up with an octree) and (2)
the **optimal rigid transform in closed form via SVD** of the cross-covariance
$H=\sum(\mathbf p_i-\bar{\mathbf p})(\mathbf q_i-\bar{\mathbf q})^{\top}=U\Sigma V^{\top}$ ⇒
$R=VU^{\top}$ (flip a column if $\det R=-1$ to force a proper rotation), $\mathbf t=\bar{\mathbf
q}-R\bar{\mathbf p}$ — the orthogonal-Procrustes solution. Iterate. **Needs a good initial pose**
(it finds the *nearest* local minimum) and **outlier rejection**. The residual deviation map is
the tolerance report. (This is the same SVD machinery as linear-algebra-toolkit.md — best rigid
fit = SVD of the covariance.) Vault: courses/2.158j-computational-geometry/L21-object-matching.

## Meshing — discretizing the solid for analysis (FEA/BEM)

Turning the B-rep into elements for simulation (2.158 L23): quality = **well-shaped elements
(no sharp/flat slivers — they wreck FE conditioning), moderate count, mesh homeomorphic to the
domain**. **Delaunay triangulation** (= dual of the Voronoi diagram; **empty-circumcircle**;
**maximizes the minimum angle** globally) is the quality backbone in 2-D — but **3-D Delaunay
does not prevent slivers** (flat tets pass the empty-circumsphere test), needing separate sliver
removal. Alternatives: **advancing front** (march elements in from the boundary — best
boundary-layer quality) and **octree-based** (refine spatial cells near the boundary — robust,
automatic, needs boundary cleanup). Delaunay/Voronoi are computational geometry
(algorithmic-foundations.md). Vault: courses/2.158j-computational-geometry/L23-fe-be-meshing.

## Quick decision table

| Question | Answer / tool |
|---|---|
| Can this surface be cut from flat stock? | Developable ⇔ $K=0$ ⇔ `unroll_surface` succeeds. Else strip-panelize or stretch-form. |
| Will my tool/thickness gouge? | Tool radius < smallest **concave** radius of curvature ($1/|\kappa_i|$); offset cusps at $d=-1/\kappa$. |
| Is my offset/toolpath valid? | Self-intersect-and-trim (global), not just local cusp check; carry the offset's tolerance. |
| Is the curve fair? | $C^2$ + nearly piecewise-linear curvature on a **curvature plot** (not the render). |
| Will the trim/Boolean be robust? | Subdivision + interval arithmetic near tangencies; bounding-box-then-Newton. |
| Shortest seam / layup path? | Geodesic ($\kappa_g=0$); on developables it's a straight line when unrolled. |
| Need volume/mass/interference? | Solid model (CSG/B-rep); volume via divergence-theorem boundary integral. |
| Does the part match the model? | ICP: PCA coarse → SVD-Procrustes fine; deviation map = tolerance. |

## Don't (CAD/CAM fabrication)

- **Never** set tool radius / shell thickness larger than the smallest concave radius of
  curvature — the offset gouges (cusp at $\kappa=-1/d$).
- **Never** cut a raw offset — self-intersections are global; self-intersect-and-trim first.
- **Don't** assume a lofted/ruled surface is developable — only ruled-with-shared-tangent-plane
  ($K=0$) unrolls; check, don't hope.
- **Don't** force a doubly-curved ($K\ne0$) surface onto flat sheet — Theorema Egregium forbids
  it; strip-panelize into developables instead.
- **Don't** judge curve/surface quality by the render — read a curvature plot.
- **Don't** trust floating-point intersection near tangencies — use interval/rational arithmetic
  when correctness matters.
- **Don't** run ICP from a cold pose — seed with PCA/moments, reject outliers.
- **Don't** use NURBS weights $\le 0$ — convex-hull guarantee dies.
