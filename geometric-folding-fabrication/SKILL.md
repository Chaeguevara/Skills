---
name: geometric-folding-fabrication
description: Geometric fabrication — folding design theory (MIT 6.849), the linear-algebra machinery (MIT 18.06 rigidity/stiffness/SVD), algorithmic foundations, and rhino-mcp-driven modeling. Use for origami-inspired modeling, foldable/deployable structures, rigidity/DOF analysis, panelization, unfolding to flat cut patterns, or modeling under material limits (minimum panel size, sheet size, kerf, thickness). Works with or without rhino-mcp (theory + analysis stand alone). Quick flat-foldability theorem lookups → geometric-folding skill.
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
1. Deep fabrication notes live on the MCP server: call `knowledge_list`, then `knowledge_get("folding-fabrication" | "material-constraints" | "panelization")`. Read the relevant note before committing to a strategy; don't re-derive constants from memory.
2. Read the matching reference file (distilled from MIT 6.849 (Demaine), 18.06 (Strang), 6.006/6.046J/6.042J — vault-sourced, with lecture/concept citations inline):

| File | When to read |
|---|---|
| [design-algorithms.md](design-algorithms.md) | Designing a crease pattern: simple/machine folds, flat-foldability conditions, NP-hard boundaries, tree method, box pleating, fold-and-one-cut, Origamizer, architectural origami |
| [rigidity-linkages.md](rigidity-linkages.md) | "Will it move (only) as intended": rigid origami, Laman/pebble game, infinitesimal rigidity, tensegrity/prestress, carpenter's rule vs locked linkages, pseudotriangulation mechanisms, hinged dissections |
| [polyhedra-unfolding.md](polyhedra-unfolding.md) | 3D surface → flat nets and back: edge/general/vertex unfolding decision table, source/star unfolding, Cauchy + Alexandrov, gluing trees, D-forms, hypar/curved-crease trap, Dehn invariant |
| [linear-algebra-toolkit.md](linear-algebra-toolkit.md) | Computing: rigidity matrix & four subspaces (DOF, self-stresses), mechanism modes, plane fitting/least squares, rotation frames, stiffness/positive definiteness, SVD/pseudoinverse, CP↔folded coordinates |
| [algorithmic-foundations.md](algorithmic-foundations.md) | Problem classification (P vs NP-hard escapes), graph thinking (spanning tree = unfolding choice, topo sort = fold order), sweep/hull/closest-pair checks, DP/greedy/flow patterns, invariant-based verification |

### Step 2 — Pin the constraints
Never start modeling before these are known (ask; defaults in the `material-constraints` note):

| Constraint | Why it shapes the design |
|---|---|
| Material + thickness | hinge style, min panel size, thickness accommodation |
| Sheet / machine bed size | max panel and max one-piece pattern |
| Cutter (laser/CNC/plotter) | kerf, whether score depth can vary (M vs V) |
| Min feature size & min tab | lower bound on panelization density |
| Fold intent | static sculpture vs deployable (deployable ⇒ rigid-foldable CP required) |
| Model units | check `get_document_info` — mm expected; confirm tolerance |

### Step 3 — Choose the structure
- Smooth doubly-curved target → **developable strips** (`loft_curves(loft_type="straight")`).
- Faceted target → **planar quads / triangles** as planar polyline panels.
- Deployable / texture / stiffness → **fold tessellation** (Miura, Yoshimura, waterbomb, Resch).
- Quick volume study → sections/waffle.

Details + selection table: `knowledge_get("panelization")`.

### Step 4 — Build dual representations (always both)
- **CP (flat)** in world XY on layers `CP::cut`, `CP::crease-mountain`, `CP::crease-valley`, `CP::labels`.
- **Folded state** built by rotating panels about crease lines:
  `transform_object(id, rotate={"angle_degrees": ρ, "axis": creaseVector, "center": creaseStart})`.
  Group each fold-subtree (`group_objects`) and fold leaves-first.
- Mountain/valley = sign of ρ. Flat-folded ρ = ±180°, unfolded ρ = 0; model intermediate states for deployables to check clearances.
- At every interior CP vertex verify: even degree, Kawasaki (alternating angles = 180°), Maekawa (|M−V| = 2) — use `get_curve_points` to read crease endpoints and compute angles yourself. Reject/repair before folding.

### Step 5 — Verify like a fabricator
Run all five mechanical checks after modeling:
1. `analyze_geometry` per panel — planar? `min_edge_length` ≥ material minimum? area preserved between CP and folded state (rigid origami invariant)?
2. Panel bbox ≤ sheet/bed. Whole nested pattern inside the stock `RECTANGLE`.
3. Round-trip: `unroll_surface` the folded/joined geometry (pass crease curves via `curves=`) and overlay on the CP — mismatch ⇒ a non-rigid transform corrupted a panel.
4. `capture_viewport` from 2–3 angles for collision/penetration review.
5. Thickness: t > ~0.5 mm ⇒ apply an accommodation scheme (membrane gap 2t at 180° folds is the easy default) — `knowledge_get("material-constraints")`.

### Step 6 — Output for fabrication
1. `explode_object` shells → `unroll_surface` each part (use `translate=` to land flats beside the model) → nest with `transform_object` / `array_object`, gap ≥ 2×kerf + 3 mm.
2. Kerf/tab/thickness allowances via `offset_curve` on **cut** geometry only — never offset creases.
3. One-sided scoring: score all creases as mountains; `mirror_object` valley-majority panels on the flat so the scored side faces the right way.
4. Label every panel + mating edge (`create_object` TEXT not available — use small engraved `POLYLINE`/`CURVE` codes or named objects + a written legend), then `group_objects` per part (cut + score + labels).
5. Final layer scheme `FAB::cut / FAB::score / FAB::engrave / FAB::sheet` — see `knowledge_get("panelization")`.

## Expected result
- Every panel passes step-5 check 1 (planar, `min_edge_length` ≥ material minimum, CP↔folded area preserved).
- Panel bboxes fit the sheet/bed; nested pattern sits inside the stock `RECTANGLE`.
- `unroll_surface` round-trip overlays the CP with no mismatch.
- `capture_viewport` from 2–3 angles shows no collisions/penetrations.
- Deliverables: 3D folded state + flat cut/score pattern on the `FAB::` layers, labeled and grouped per part.

## Failure table
| Symptom | Likely cause | First move |
|---|---|---|
| unroll fails "not developable" | doubly-curved patch | re-loft straight / panelize finer |
| pattern self-overlaps | CP not flat-foldable | check Maekawa/Kawasaki per vertex |
| folded panels collide | MV/layer-order bad | flip an MV assignment, refold |
| parts don't fit at assembly | thickness/kerf ignored | accommodation + kerf offsets |
| sliver panels | over-dense panelization | merge below min feature size |

## Don't
Hard-won decision rules:
- Never solve arbitrary-CP foldability (NP-hard) — design inside universality constructions.
- Don't assume flat-foldable ⇒ rigidly foldable (shopping-bag failure) — simulate before cutting.
- Don't trust 3D edge counting for rigidity — it is insufficient; build the rigidity matrix.
- Don't expect straight creases to curve — straight creases stay straight (hypars need triangulation or curved creases).
- Never skip the overlap check on edge unfoldings.
- Never run `offset_curve` on creases — offsets go on cut geometry only.
- Eyeballing the viewport is not verification — run the step-5 checks.

## Notes — tool map (rhino-mcp)
| Need | Tool |
|---|---|
| fold a panel | `transform_object` (rotate about crease axis) |
| measure / fab-check | `analyze_geometry`, `get_curve_points` |
| flat pattern | `unroll_surface` (fails on doubly-curved = your developability test) |
| ruled/developable surf | `loft_curves(loft_type="straight")` |
| tabs, kerf, thickness offsets | `offset_curve` |
| split shell → panels | `explode_object`; reassemble curves `join_curves` |
| symmetry / tessellation | `mirror_object`, `array_object` (linear & polar) |
| organize | `create_layer`, `group_objects`, `set_object_attributes` |
| inspect visually | `capture_viewport`, `zoom_extents` |
| API details | `docs_search` / `docs_get` (RhinoCommon index) |
| fabrication knowledge | `knowledge_list` / `knowledge_get` |
