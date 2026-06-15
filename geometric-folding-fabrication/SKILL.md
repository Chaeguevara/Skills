---
name: geometric-folding-fabrication
description: Geometric fabrication — folding design theory (MIT 6.849), CAD/CAM surface interrogation (MIT 2.158J — NURBS, curvature, offsets/toolpaths, developable surfaces, intersection robustness, meshing, inspection), the linear-algebra machinery (MIT 18.06 rigidity/stiffness/SVD), algorithmic foundations, and rhino-mcp-driven modeling. Use for origami-inspired modeling, foldable/deployable structures, rigidity/DOF analysis, panelization, unfolding to flat cut patterns, NURBS/curvature/offset/developability questions, CNC toolpath or sheet-metal geometry, 3D-print design (FDM: grounding/no-floating-geometry, supports, orientation, toolpaths), modular/repeated-part assembly, or modeling under material limits (minimum panel size, sheet size, kerf, thickness). Works with or without rhino-mcp (theory + analysis stand alone). Quick flat-foldability theorem lookups → geometric-folding skill.
argument-hint: [target form, material, machine, or folding pattern]
---

# Geometric Folding Fabrication (Rhino MCP)

Drive Rhino through the **rhino-mcp** tools to turn a design intent into a *fabricatable* folded object: 3D folded state + flat cut/score pattern that respects the material.

## Trigger
- Origami-inspired modeling, foldable/deployable structures, rigidity/DOF analysis, panelization, unfolding to flat cut patterns, or modeling under material limits (min panel size, sheet size, kerf, thickness).
- Works with or without rhino-mcp (theory + analysis stand alone).
- Quick flat-foldability theorem lookups (Maekawa, Kawasaki, flat-foldability, MV assignment) → use the **geometric-folding** skill instead.

## Steps

### Step 1 — Read before designing
1. Deep fabrication notes live on the MCP server: call `knowledge_list`, then `knowledge_get(...)` for the relevant note(s). Read before committing to a strategy; don't re-derive constants from memory.
   - **`design-intent` — read first.** How to decode a loose direction into a fab spec *without* interrogating the user (infer defaults: mm, profile-first, no floating geometry, repeated parts; state assumptions; proceed), and how to verify against the live model (measured numbers, not renders).
   - `folding-fabrication`, `material-constraints`, `panelization` — the cut-from-sheet core.
   - `mechanisms` — moving parts / hinges / joints.
   - `printing-design` — **FDM: grounding, supports, orientation, toolpaths — whenever the output is 3D-printed, not cut**.
   - `modularity-assembly` — repeated parts/joints, DfMA/DfD — when the object is multi-part or assembled.
2. Read the matching reference file (distilled from MIT 6.849 (Demaine), 2.158J (Patrikalakis & Maekawa), 18.06 (Strang), 6.006/6.046J/6.042J — vault-sourced, with lecture/concept citations inline):

| File | When to read |
|---|---|
| [design-algorithms.md](design-algorithms.md) | Designing a crease pattern: simple/machine folds, flat-foldability conditions, NP-hard boundaries, tree method, box pleating, fold-and-one-cut, Origamizer, architectural origami |
| [cad-cam-surfaces.md](cad-cam-surfaces.md) | The *surface* you model/machine (not a crease pattern): NURBS/B-spline dials, curvature (K/H/principal), **offsets = toolpath/thickness/kerf** (gouge/cusp at κ=−1/d), **developable test** (K=0 ⇔ unrollable), intersection robustness, geodesic seams, solid modeling (B-rep/CSG, Euler–Poincaré, mass properties), ICP inspection, FEA meshing |
| [rigidity-linkages.md](rigidity-linkages.md) | "Will it move (only) as intended": rigid origami, Laman/pebble game, infinitesimal rigidity, tensegrity/prestress, carpenter's rule vs locked linkages, pseudotriangulation mechanisms, hinged dissections |
| [polyhedra-unfolding.md](polyhedra-unfolding.md) | 3D surface → flat nets and back: edge/general/vertex unfolding decision table, source/star unfolding, Cauchy + Alexandrov, gluing trees, D-forms, hypar/curved-crease trap, Dehn invariant |
| [linear-algebra-toolkit.md](linear-algebra-toolkit.md) | Computing: rigidity matrix & four subspaces (DOF, self-stresses), mechanism modes, plane fitting/least squares, rotation frames, stiffness/positive definiteness, SVD/pseudoinverse, CP↔folded coordinates |
| [algorithmic-foundations.md](algorithmic-foundations.md) | Problem classification (P vs NP-hard escapes), graph thinking (spanning tree = unfolding choice, topo sort = fold order), sweep/hull/closest-pair checks, DP/greedy/flow patterns, invariant-based verification |

### Step 2 — Pin the constraints
Pin these before modeling — infer from the brief and the `design-intent` / `material-constraints` defaults, **state your assumptions in one line**, and proceed; ask only when an assumption is both load-bearing AND irreversible (per `design-intent`):

| Constraint | Why it shapes the design |
|---|---|
| **Fabrication process** | **cut-from-sheet** (laser/CNC: kerf, nesting, flat patterns) vs **3D-print** (FDM: grounding, support, orientation, layer anisotropy — `printing-design`). Decides the whole output — infer from the brief's words (`design-intent` decode table), state it; ask only if genuinely ambiguous and the choice forks the geometry. |
| Material + thickness | hinge style, min panel size, thickness accommodation |
| Sheet / machine bed size | max panel and max one-piece pattern (print bed = build volume) |
| Cutter (laser/CNC/plotter) | kerf, whether score depth can vary (M vs V) |
| Min feature size & min tab | lower bound on panelization density |
| Fold intent | static sculpture vs deployable (deployable ⇒ rigid-foldable CP required) |
| Model units | check `get_document_info` — mm expected; confirm tolerance |

### Step 3 — Choose the structure
- Smooth doubly-curved target → **developable strips** (`loft_curves(loft_type="straight")`). A surface is flat-cuttable iff **Gaussian curvature K = 0** (developable); $K\ne0$ (sphere-like) *cannot* flatten without distortion (Theorema Egregium) — strip-panelize into developables. See cad-cam-surfaces.md.
- Faceted target → **planar quads / triangles** as planar polyline panels.
- Deployable / texture / stiffness → **fold tessellation** (Miura, Yoshimura, waterbomb, Resch).
- Quick volume study → sections/waffle.
- Seam/rib/toolpath placement on a curved surface → **geodesics** (shortest, least distortion); on a developable they unroll to straight lines (cad-cam-surfaces.md).
- **Multi-part / assembled target → minimize distinct part-*types*, not part count.** Find the repeating unit (tessellation cell, identical polyhedron face, repeated strip, symmetry), pick ONE reusable joint family, model one unit + one joint and `array_object` it. `knowledge_get("modularity-assembly")`. Audit reuse with `examples/asmcheck.py` `assembly_report(parts)` — distinct part-types, reuse ratio, and handed (mirror) pairs that secretly double the type count (pure Python, no Rhino).

Details + selection table: `knowledge_get("panelization")`.

### Step 4 — Build dual representations (always both)
- **CP (flat)** in world XY on layers `CP::cut`, `CP::crease-mountain`, `CP::crease-valley`, `CP::labels`.
- **Folded state** built by rotating panels about crease lines:
  `transform_object(id, rotate={"angle_degrees": ρ, "axis": creaseVector, "center": creaseStart})`.
  Group each fold-subtree (`group_objects`) and fold leaves-first.
- Mountain/valley = sign of ρ. Flat-folded ρ = ±180°, unfolded ρ = 0; model intermediate states for deployables to check clearances.
- At every interior CP vertex verify: even degree, Kawasaki (alternating angles = 180°), Maekawa (|M−V| = 2) — use `get_curve_points` to read crease endpoints and compute angles yourself, or run the standalone, dependency-free checker `examples/foldcheck.py` (pure Python, no Rhino — verify the CP *before* modeling): `check_cp(vertices, creases)` validates **any** user-described pattern, `flat_foldable_vertex(dirs, mv)` one vertex, `miura_cp(...)` generates + self-verifies a Miura. Reject/repair before folding. (Necessary, not sufficient — still simulate for layer collisions + rigid foldability.)

### Step 5 — Verify like a fabricator
Run the mechanical checks after modeling — **1–5 always; 6 for curved-surface/CNC; 7 for 3D-print**:
1. `analyze_geometry` per panel — planar? `min_edge_length` ≥ material minimum? area preserved between CP and folded state (rigid origami invariant)? (Automatable: feed the panel polygon + material to `examples/fabcheck.py` `panel_report(poly, material)` — min-edge, bed-fit incl. 90° rotation, min-corner-angle/sliver; pure Python, no Rhino.)
2. Panel bbox ≤ sheet/bed. Whole nested pattern inside the stock `RECTANGLE`.
3. Round-trip: `unroll_surface` the folded/joined geometry (pass crease curves via `curves=`) and overlay on the CP — mismatch ⇒ a non-rigid transform corrupted a panel.
4. `capture_viewport` from 2–3 angles for collision/penetration review.
5. Thickness: t > ~0.5 mm ⇒ apply an accommodation scheme (membrane gap 2t at 180° folds is the easy default) — `knowledge_get("material-constraints")`.
6. **(curved-surface / CNC work)** Developability: `unroll_surface` succeeds ⇔ K = 0; on failure the patch is doubly-curved — strip-panelize. **Offset/tool feasibility**: tool radius (or shell thickness) must be **smaller than the smallest concave radius of curvature**, else the offset cusps/gouges (κ = −1/d) — `offset_curve` output near a tight concave feature must be **self-intersected and trimmed**, not used raw. Fairness: read a curvature plot, not the render. See cad-cam-surfaces.md.
7. **(3D-print)** Grounding + orientation + layer strength (`printing-design`): `capture_viewport` from the side/below — every feature must rest on the bed or on material directly below it (**no floating geometry**); confirm no face overhangs > 45° from vertical (chamfer downward faces, or reorient); if the part bears load, orient/split so stress runs in-plane (XY), never pulling layers apart in Z. `analyze_geometry`: build height ≤ build volume, thin walls ≥ ~0.8 mm (2 perimeters). Accept support only after the geometry is grounded. **Automatable**: export/read the mesh and run `examples/groundcheck.py` `report(verts, faces)` — flags not-grounded, floating islands, and overhang faces (pure Python, no Rhino).

### Step 6 — Output for fabrication (process-specific)

**6a — Cut-from-sheet (laser/CNC/plotter):**
1. `explode_object` shells → `unroll_surface` each part (use `translate=` to land flats beside the model) → nest with `transform_object` / `array_object`, gap ≥ 2×kerf + 3 mm.
2. Kerf/tab/thickness allowances via `offset_curve` on **cut** geometry only — never offset creases. Near tight concave corners, **self-intersect-and-trim** the offset (global loops form when a bay is narrower than 2×offset). HOW: `execute_python` → `Rhino.Geometry.Intersect.Intersection.CurveCurve(off, off, tol, tol)` to find self-intersection params, `Curve.Split` at them, keep the outer closed loop (correct orientation / largest area), discard the inner self-crossing lobes — cad-cam-surfaces.md.
3. One-sided scoring: score all creases as mountains; `mirror_object` valley-majority panels on the flat so the scored side faces the right way.
4. Label every panel + mating edge (`create_object` TEXT not available — use small engraved `POLYLINE`/`CURVE` codes or named objects + a written legend), then `group_objects` per part (cut + score + labels).
5. Final layer scheme `FAB::cut / FAB::score / FAB::engrave / FAB::sheet` — see `knowledge_get("panelization")`.

**6b — 3D-print (FDM):** there is no `unroll`/kerf/scoring — the deliverable is grounded solids, not a flat pattern. See `printing-design` + `modularity-assembly`.
1. **Print panels flat (the usual case).** Each panel/unit is a profile-first extruded solid; lay it on its largest face on the bed (`transform_object` to z ≥ 0), integrate its hinge knuckles/joints into that flat solid, and `array_object` the repeated unit. Don't print the assembled folded pose — that floats.
2. **Verify per part with Step-5 check 7** (grounding, ≤45° overhang, in-plane load, wall ≥ 0.8 mm, bbox ≤ build volume).
3. **If a feature can't be grounded**, reorient the whole part, chamfer downward faces to ≤45°, or **split along a geometry boundary and assemble** with a repeated joint (`modularity-assembly`) — accept support only as last resort.
4. `group_objects` per printable part; report bill of materials as **part-types × count** (e.g. `panel ×9, pin ×12`), nesting/build-plate footprint, and which faces sit on the bed. Pins/shafts print lying down (layer-line shear).

## Expected result
- Every panel passes step-5 check 1 (planar, `min_edge_length` ≥ material minimum, CP↔folded area preserved).
- Panel bboxes fit the sheet/bed; nested pattern sits inside the stock `RECTANGLE`.
- `unroll_surface` round-trip overlays the CP with no mismatch.
- `capture_viewport` from 2–3 angles shows no collisions/penetrations.
- Deliverables, per process: **cut-from-sheet** → 3D folded state + flat cut/score pattern on the `FAB::` layers, labeled and grouped per part. **3D-print** → grounded, oriented printable solids (Step-5 check 7 passed: no floating geometry, ≤45° overhangs), grouped per part, with a part-types × count bill of materials ready to slice.

## Failure table
| Symptom | Likely cause | First move |
|---|---|---|
| unroll fails "not developable" | doubly-curved patch (K ≠ 0) | re-loft straight / strip-panelize into developables (cad-cam-surfaces.md) |
| pattern self-overlaps | CP not flat-foldable | check Maekawa/Kawasaki per vertex |
| folded panels collide | MV/layer-order bad | flip an MV assignment, refold |
| parts don't fit at assembly | thickness/kerf ignored | accommodation + kerf offsets |
| sliver panels | over-dense panelization | merge below min feature size |
| toolpath/offset gouges a concave area | tool/thickness radius > local concave radius (κ = −1/d) | smaller tool, or trim the offset loop (cad-cam-surfaces.md) |
| offset curve self-crosses | concave bay narrower than 2×offset (global) | self-intersect-and-trim, not just local cusp check |
| scan won't align to model | ICP from cold pose / outliers | PCA-seed the pose, reject outliers (cad-cam-surfaces.md) |
| (print) detail droops / fails in mid-air | floating geometry or overhang > 45° | ground it, chamfer to ≤45°, reorient, or split (`printing-design`) |
| (print) part snaps clean under load | load pulls layers apart in Z (anisotropy) | reorient so load runs in-plane / split + assemble (`printing-design`) |

## Don't
Hard-won decision rules:
- Never solve arbitrary-CP foldability (NP-hard) — design inside universality constructions.
- Don't assume flat-foldable ⇒ rigidly foldable (shopping-bag failure) — simulate before cutting.
- Don't trust 3D edge counting for rigidity — it is insufficient; build the rigidity matrix. Run `examples/rigidcheck.py` `analyze(points, bars)` (2D/3D, pure Python, no Rhino) for internal DOF + self-stresses — a single-DOF deployable should report internal_dof = 1; 0 = rigid (won't fold), > 1 = floppy. (Infinitesimal test — simulate higher-order/shaky mechanisms.)
- Don't expect straight creases to curve — straight creases stay straight (hypars need triangulation or curved creases).
- Never skip the overlap check on edge unfoldings.
- Never run `offset_curve` on creases — offsets go on cut geometry only.
- Eyeballing the viewport is not verification — run the step-5 checks.
- Don't interrogate the user when a direction is loose — infer the defaults (`design-intent`: mm, profile-first, no floating geometry, repeated parts), state the assumptions in one line, build, and report measured numbers. Ask only when an assumption is both load-bearing and irreversible.
- Don't trust the command echo or a render for what got built — `get_object_info` / `analyze_geometry` read the model back; report numbers in mm, not adjectives (`design-intent`).
- Never set tool radius / shell thickness larger than the smallest **concave** radius of curvature — the offset gouges (cusp at κ = −1/d); and never cut a raw offset — self-intersections are global, trim first (cad-cam-surfaces.md).
- Don't assume a lofted/ruled surface is developable — only K = 0 (ruled + shared tangent plane) unrolls; don't force a doubly-curved (K ≠ 0) surface onto flat sheet (Theorema Egregium forbids it) — strip-panelize.
- Don't judge curve/surface quality by the render — read a curvature plot. Don't use NURBS weights ≤ 0 (convex-hull guarantee dies).
- **(3D-print) Never float geometry off the build surface.** Nothing prints in mid-air — every feature must rest on the bed or on material directly below it. Floating bosses/details/whole-folded-poses are bad design: ground them, chamfer downward faces to ≤45°, reorient, or split-and-assemble before accepting support material (`printing-design`).
- (3D-print) Don't orient a load-bearing part so the load pulls layers apart in Z — FDM is ~2× weaker across layers; lay it down so stress runs in-plane.
- Prefer many identical parts + one reused joint family over bespoke pieces — model one unit, `array_object` it; minimize distinct part-*types*, not part count. Watch handedness (a mirrored part is a 2nd type) and per-loop tolerance accumulation (`modularity-assembly`).

## Notes — tool map (rhino-mcp)
| Need | Tool |
|---|---|
| fold a panel | `transform_object` (rotate about crease axis) |
| measure / fab-check | `analyze_geometry`, `get_curve_points` |
| flat pattern | `unroll_surface` (fails on doubly-curved = your K=0 developability test) |
| ruled/developable surf | `loft_curves(loft_type="straight")` |
| tabs, kerf, thickness offsets | `offset_curve` (self-intersect-and-trim near tight concave; never > local concave radius) |
| curvature / fairing / developability check | `analyze_geometry` curvature; read curvature plot, not render (cad-cam-surfaces.md) |
| split shell → panels | `explode_object`; reassemble curves `join_curves` |
| symmetry / tessellation | `mirror_object`, `array_object` (linear & polar) |
| organize | `create_layer`, `group_objects`, `set_object_attributes` |
| inspect visually | `capture_viewport`, `zoom_extents` |
| print-readiness (FDM) | `analyze_geometry` (build height/bbox, thin-wall via min_edge_length) + side `capture_viewport` for overhang/floating check — no slicer in MCP, reason from geometry (`printing-design`) |
| API details | `docs_search` / `docs_get` (RhinoCommon index) |
| fabrication knowledge | `knowledge_list` / `knowledge_get` |
