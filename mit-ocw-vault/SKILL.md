---
name: mit-ocw-vault
description: Answer a study question from the local MIT OpenCourseWare Obsidian vault (6.006 algorithms, 6.046J advanced algorithms, 18.06 linear algebra, 6.042J math for CS, 6.849 geometric folding, 2.158J computational geometry / CAD-CAM, 18.065 matrix methods for data/signals/ML). Use when the user asks to explain, define, derive, or work through a topic from any of these courses, or names a course code, or asks "what is X / how does X work / why is X true" for algorithms, linear algebra, discrete math, origami math, NURBS/curvature/CAD geometry, or the linear algebra of machine learning (PCA, SVD low-rank, randomized LA, gradient descent/SGD, neural nets/backprop). Routes to the right note and cites it. NOT for the PARA vault (that is obsidian-knowledge) and NOT for saving new notes.
argument-hint: [the question, optionally with course code]
allowed-tools: Read, Glob, Grep
---

# MIT OCW Vault — answer & cite

Vault root: `/Users/heejinchae/Documents/Dev/Obsidian/MIT prep`
Answer from the notes, never from memory. If a note exists, its wording is ground truth.

## Trigger

- User asks to explain / define / derive / prove / work through a topic from MIT **6.006, 6.046J, 18.06, 6.042J, 6.849, 2.158J, or 18.065**, or names one of those codes.
- "What is X?", "How does X work?", "Why is X true?", "Teach me lecture N", "worked example of X" where X is: sorting/hashing/trees/heaps/graphs/shortest-paths/dynamic-programming/P-NP, greedy/MST/max-flow/randomized/approximation, matrices/eigenvalues/SVD/least-squares/subspaces, induction/number-theory/counting/probability, origami/crease-patterns/flat-foldability/Maekawa/Kawasaki/linkages/unfolding, NURBS/curvature/offsets/developable-surfaces/CAD-CAM.
- Korean question on any of the above → answer in Korean from the `.ko` note.
- `$ARGUMENTS` carries the question (and maybe a course code).

## Steps

1. **Read the router first:** open `ANSWERING.md` at the vault root. It has the course table, the 4-layer guide, and the keyword→map routing table. (This skill is the short form of that file.)
2. **Name the course** from the question using this table:

   | Topic keywords | Map file | Course |
   |---|---|---|
   | sorting, hashing, BST, AVL, heap, BFS, DFS, shortest path, dynamic programming, P/NP | `maps/algorithms.md` | 6.006 |
   | greedy, divide & conquer, MST, max-flow, randomized, NP-hard, approximation, amortized | `maps/advanced-algorithms.md` | 6.046J |
   | matrix, Ax=b, subspace, eigenvalue, SVD, orthogonal, least squares, determinant | `maps/linear-algebra.md` | 18.06 |
   | proof, induction, number theory, graph theory, counting, probability | `maps/math-for-cs.md` | 6.042J |
   | origami, crease pattern, flat-foldable, Maekawa, Kawasaki, linkage, polyhedron, unfolding | `maps/geometric-folding.md` | 6.849 |
   | NURBS, curvature, offset, developable, CAD/CAM, intersection robustness, meshing | `maps/cad-cam-geometry.md` | 2.158J |
   | PCA, SVD low-rank/Eckart–Young, randomized LA, matrix norms, circulant/convolution/Toeplitz, Kronecker, graph Laplacian, spectral clustering, compressed sensing, covariance/Gaussian, gradient descent/SGD/ADAM, neural nets/backprop (the linear algebra of ML) | `maps/matrix-methods-data.md` | 18.065 |

3. **Find the slug:** open the chosen `maps/<domain>.md`. Each line is `[[slug|Title]] · _summary_ (Lk)`. Pick the line whose summary matches the question.
4. **Open the note:** Read `concepts/<slug>.md` (English) or `concepts/<slug>.ko.md` (Korean question/request). Pull `summary` (one-line answer), `## Idea` / `## Details` (substance), `prereqs`/`related` (adjacent notes if the question is broader).
5. **Go deeper only for "teach me / full derivation / worked example":** open the lecture note named in the concept's `source:` field, e.g. `[[L13-dijkstra]]` → `courses/6.006-intro-to-algorithms/L13-dijkstra.md`. 2.158J concepts live in `maps/cad-cam-geometry.md` and each links its lecture note in `courses/2.158j-computational-geometry/`.
6. **Match depth to the user's level:**
   - Beginner: `summary` + `## Idea` in plain words, no proofs.
   - Default: `summary` + `## Idea` + `## Details` (complexity/conditions/the one gotcha) + key formula.
   - Advanced: add the derivation/proof sketch from the lecture note's `## Core` / `## 핵심` section + `prereqs`/`related`.
7. **Cite the file(s) used**, on the last line:
   ```
   출처: [[dijkstra]] · [[L13-dijkstra]]
   ```

## Expected result

- Answer is grounded in a real note that exists in the vault (you opened it in step 4 or 5).
- Depth matches the user's stated/implied level.
- Korean question → Korean answer from the `.ko` note, English terms kept in parentheses ("고유값(eigenvalue)").
- Last line cites the note(s): bare slug for concepts, `L<NN>-` name for lectures.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| Cited a note that doesn't exist | guessed a slug | re-pick the slug from the map's actual lines (step 3); if none match, say what *is* covered |
| Korean question got an English answer | opened `.md` not `.ko.md` | re-open `concepts/<slug>.ko.md` |
| Answer contradicts the user's textbook | answered from memory, not the note | open the note; vault uses Strang's bracket-matrix convention (18.06), SRTBOT for DP (6.006) — the note wins |
| Dumped a whole lecture for a one-line question | skipped the concept layer | lead with concept `summary`; expand only on request |
| No matching note found | topic not yet a node | answer from the nearest note, name the gap, don't fabricate a file |
| 2.158J topic not found | looked in the wrong map | 2.158J concepts are in `maps/cad-cam-geometry.md` (CAD/CAM: NURBS, curvature, offsets, meshing…) |

## Don't

- Don't answer from memory when a note exists — open it; its notation/definition wins.
- Don't invent a slug or a file path. If the map has no matching line, say so.
- Don't dump a full lecture note for a one-line question.
- Don't edit any note — answering is read-only. Filing a good answer back is a separate, user-initiated step.
- Don't confuse this with `obsidian-knowledge` (PARA vault, for *saving* knowledge) — this is the MIT-prep vault, for *answering*.

## Notes

- Layers: `concepts/<slug>.md` (atomic, English) + `<slug>.ko.md` (Korean pair) · `courses/<code>/L<NN>-*.md` (full lecture study notes) · `maps/<domain>.md` (the index/router) · `commute/` (Korean narrative essays for relaxed reading).
- 203 concepts (×2 languages), 124 lecture study notes, 9 maps (7 course concept-maps + geometric-fabrication + choosing-between-similar-concepts), 7 courses. All wiki-links resolve; lint-clean.
- Full router with examples and citation rules: `ANSWERING.md` at the vault root. Schema/conventions: `CLAUDE.md`.
- **"X vs Y" questions** (BFS vs Dijkstra, NP-hard vs NP-complete, eigenvalues vs singular values, permutation vs combination, flat- vs rigidly-foldable…): answer from `maps/choosing-between-similar-concepts.md` — decision rules + comparison tables, then cite the atomic notes.
