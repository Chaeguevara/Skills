# Linear Algebra Toolkit for Geometric Fabrication

Distilled from MIT 18.06 (Strang). The connective tissue: **a bar-joint framework or a
triangulated fold simulation is a linear-algebra object.** Bars/creases impose linear
constraints on joint velocities; the constraint matrix's four fundamental subspaces *are*
the mechanics — motions, mechanisms, self-stresses, and stiffness all read off rank,
nullspace, eigenvalues, and SVD. Vault backing: `concepts/` notes cited inline; rigidity
applications layered on top are standard rigidity theory (marked [bridge] where not in 18.06 itself).

---

## 1. The rigidity matrix as Ax = b machinery

**Math.** A framework has $n$ joints $p_i \in \mathbb{R}^d$ ($d=2$ or $3$) and $m$ bars. A bar $\{i,j\}$ of fixed length imposes $\|p_i - p_j\|^2 = \text{const}$; differentiating gives the linear constraint on joint velocities $v$:
$$(p_i - p_j)^T(v_i - v_j) = 0.$$
Stacking one such row per bar gives the **rigidity matrix** $R(p)$: $m$ rows (bars), $dn$ columns (velocity components). The bar row has $(p_i-p_j)^T$ in joint $i$'s column block and $-(p_i-p_j)^T$ in joint $j$'s.

**The four fundamental subspaces of $R$ are the mechanics.** For any $m \times N$ matrix of rank $r$, the four subspaces $C(R), N(R), C(R^T), N(R^T)$ have dimensions $r,\ N-r,\ r,\ m-r$, and pair as orthogonal complements: $C(R^T)\perp N(R)$, $C(R)\perp N(R^T)$ (concepts/four-fundamental-subspaces). Applied to $R$ with $N = dn$:

- **Nullspace $N(R)$ = infinitesimal motions.** $Rv = 0$ means every bar's length is instantaneously preserved. $\dim N(R) = dn - r$ by rank–nullity (concepts/rank). Rigid-body motions always satisfy this: dimension $3$ in 2D (2 translations + 1 rotation), $6$ in 3D.
- **Infinitesimal rigidity = rank condition.** Framework infinitesimally rigid iff $N(R)$ contains *only* trivial motions, i.e. $\operatorname{rank} R = 2n - 3$ (2D) or $3n - 6$ (3D). **Mechanism DOF** $= \dim N(R) - 3$ (2D) — pure nullity counting.
- **Left nullspace $N(R^T)$ = self-stresses.** $\omega^T R = 0$ means scalar stresses $\omega_e$ (tension/compression per bar) put zero net force on every joint — an internal equilibrium stress. This is the basis of **tensegrity** design: a prestress lives in $N(R^T)$. Index identity gives Maxwell-style counting: (self-stresses) − (nontrivial motions) $= m - dn + \binom{d+1}{2}$.
- **Row/column space.** $C(R)$ is the set of bar-elongation vectors $e$ realizable as $Rv = e$ — solvable iff $e \in C(R)$ (concepts/column-space). Actuation targets outside $C(R)$ are infeasible; use least squares (§4) or pseudoinverse (§7).

**Fabrication use.** Before cutting a deployable: assemble $R$ at the design configuration, compute rank. Rank-deficient beyond trivial count ⇒ mechanism (good for deployment, bad for stiff final state). $N(R^T) \neq \{0\}$ ⇒ you can prestress (cable-strut tensegrity, taut membranes).

## 2. Incidence matrix: the combinatorial skeleton

**Math.** Incidence matrix $A$ of a directed graph: one row per edge, one column per node; $-1$ at edge start, $+1$ at end, so $Ax$ computes potential differences (concepts/incidence-matrix). Key facts:
- $\operatorname{rank} A = \#\text{nodes} - 1$ for a connected graph.
- $N(A)$ = constant potentials (all-ones vector), $\dim = 1$.
- $N(A^T)$ = independent **loops**; Euler's formula (nodes − edges + loops = 1) falls out of the four-subspace dimension count.

**Relation to rigidity matrix.** [bridge] $R$ is a "geometrized" incidence matrix: replace each $\pm 1$ in the $d$-fold-inflated incidence pattern by $\pm(p_i - p_j)^T$. Connectivity and loop structure of a crease graph are detectable from $A$ before any geometry exists; the loop space $N(A^T)$ of the crease graph indexes the closure constraints in a folding (each independent loop contributes a "go around and come back consistent" condition).

**Fabrication use.** Crease patterns and bar networks are graphs first. Use $A$ to verify connectivity ($\dim N(A) = 1$), count independent loops $m - (n-1)$ (= closure constraints in a kinematic loop linkage), and pick a spanning tree as the "free" coordinates when parameterizing a fold.

## 3. Solving Ax = 0: mechanism modes explicitly

**Math.** Row-reduce $R$ to RREF; free columns ⇒ free variables; each free variable set to 1 yields a **special solution**; the $n-r$ special solutions are a basis of $N(R)$ (concepts/solving-ax-0).

**Fabrication use.** [bridge] Each special solution of $Rv = 0$ is a **mechanism mode** — an explicit velocity field you can animate. Workflow: (1) nullspace basis via SVD (§7, numerically safer than RREF); (2) project out trivial rigid-body motions (§4 projector); (3) remainder = deployment modes. A well-designed deployable has exactly **one** nontrivial mode (single-DOF deployment, Miura-ori style); extra modes are floppiness to brace away — each added bar kills at most one nullspace dimension.

For prescribed actuator velocities, use complete-solution structure: every solution is $x_p + x_n$, solvable iff $b \in C(A)$ (concepts/complete-solution-ax-b). Leftover nullspace after actuation = under-constrained actuation.

## 4. Projection + least squares: overdetermined constraints

**Math.** Projection onto $C(A)$: $P = A(A^TA)^{-1}A^T$, $p = Pb$, error $b-p$ orthogonal to subspace (concepts/projection). No exact solution ⇒ minimize $\|Ax-b\|^2$ via **normal equations** $A^TA\hat{x} = A^Tb$ (concepts/least-squares). $A^TA$ invertible iff columns independent; then symmetric positive definite. Numerically solve via QR ($R\hat{x} = Q^Tb$), not by forming $A^TA$ (squares the condition number).

**Fabrication use.** [bridge]
1. **Plane-fitting near-planar panels.** Thick-material folding needs flat panels; fit $z = c_0 + c_1x + c_2y$ to panel vertices (or SVD on centered points, §7). Residual norm = non-planarity → compare against material tolerance before committing to rigid panels.
2. **Overdetermined closure.** With thickness offsets, loop-closure constraints outnumber DOFs; least-squares fold state minimizes total constraint violation.
3. **Removing rigid-body drift.** In iterative fold simulation, project each velocity update with $I - P_{\text{triv}}$ to stop the model translating/spinning.

## 5. Orthogonal matrices, Gram–Schmidt, QR: rotations and frames

**Math.** $Q^TQ = I \Rightarrow Q^{-1} = Q^T$, $\|Qx\| = \|x\|$; $\det Q = \pm 1$; products of orthogonal matrices orthogonal (concepts/orthogonal-matrix). Gram–Schmidt: $q_k = (a_k - \sum_{j<k}(q_j^Ta_k)q_j)/\|\cdot\|$; packaged as $A = QR$ (concepts/qr-factorization).

**Fabrication use.** [bridge] **Rotations = orthogonal matrices with $\det = +1$** ($\det = -1$ is a reflection — a physically impossible flip of a panel; check the sign). Rigid transforms $x \mapsto Qx + t$ preserve all lengths/angles — the algebraic definition of moving a rigid panel.
- **Local frames on panels:** Gram–Schmidt two edge vectors → in-plane $(q_1, q_2)$, normal $q_3 = q_1 \times q_2$ — right-handed frame for dihedral-angle measurement and mapping flat-pattern artwork onto folded panels.
- **Re-orthonormalization:** composed incremental rotations drift ($Q^TQ \neq I$ creeps in); periodically snap to nearest orthogonal matrix (QR or polar/SVD step).

## 6. Symmetric + positive definite: stiffness and stability

**Math.** Symmetric $A = Q\Lambda Q^T$, real eigenvalues, orthonormal eigenvectors (concepts/symmetric-matrix). Positive definite iff $x^TAx > 0\ \forall x \neq 0$ ⟺ all eigenvalues > 0 ⟺ all pivots > 0 ⟺ all leading minors > 0 ⟺ $A = R^TR$ with independent columns (concepts/positive-definite). $A^TA$ always symmetric positive semidefinite.

**Fabrication use.** [bridge] Stiffness matrix $K = R^T\operatorname{diag}(k_e)R$ — exactly the $R^TR$ form, so automatically symmetric PSD. Elastic energy $= \tfrac12 x^TKx$:
- **Zero eigenvalue of $K$ ⇔ mechanism.** $Kx = 0 \iff Rx = 0$, so $N(K) = N(R)$. After quotienting trivial motions: $K \succ 0 \iff$ infinitesimally rigid.
- **Eigenvalues = stiffness modes.** Eigenvectors are deformation mode shapes; smallest nonzero $\lambda$ = softest mode — the number to maximize when bracing a deployed state. Positive pivots in elimination = cheap definiteness check without eigensolves.
- **Prestress stability.** A framework with mechanisms can still be stable if a self-stress $\omega \in N(R^T)$ stiffens them: form the stress (geometric stiffness) matrix, test positive definiteness *restricted to mechanism modes*.

## 7. SVD + pseudoinverse: the master tools

**Math.** $A = U\Sigma V^T$; $\sigma_i = \sqrt{\lambda_i(A^TA)}$; columns of $U,V$ give **orthonormal bases for all four subspaces**; rank = #nonzero $\sigma$ (concepts/singular-value-decomposition). Truncation to top-$k$ = best rank-$k$ approximation (Eckart–Young). Pseudoinverse $A^+ = V\Sigma^+U^T$: least-squares solution (tall $A$), **minimum-norm** solution (wide $A$) (concepts/pseudoinverse).

**Fabrication use.** [bridge]
- **Numerical rigidity analysis.** SVD of $R$: last columns of $V$ = mechanism modes, last columns of $U$ = self-stresses; *near-zero* singular values diagnose "almost-mechanisms" — rigid on paper, floppy in practice. Rank decisions on floating-point $R$ go through $\sigma$'s, never elimination.
- **Plane fitting.** Center panel vertices, SVD: top-2 right singular vectors span best-fit plane, $\sigma_3$ *is* the flatness defect — Eckart–Young as fabrication tolerance check.
- **Procrustes rigid registration.** Rotation aligning flat panel to scanned/folded pose: SVD the cross-covariance $H = \sum \tilde{p}_i\tilde{q}_i^T$, take $Q = UV^T$ (fix sign so $\det Q = +1$).
- **Minimum-norm actuation.** Under-actuated deployable driven by $A^+b$ moves with least total joint motion achieving the target.

## 8. Change of basis: flat ↔ folded coordinates

**Math.** Matrix of a linear map depends on chosen bases; change of basis $M$ transforms the map by similarity $B = M^{-1}AM$; rank, eigenvalues, trace, det are basis-invariant (concepts/change-of-basis, concepts/linear-transformation). SVD diagonalizes any $A$ with *two* orthonormal bases.

**Fabrication use.** [bridge] A folding is, per panel, an **isometry**: CP (flat 2D) coordinates → folded (3D) coordinates by $x \mapsto Q_Fx + t_F$ per face $F$, $Q_F$ orthogonal $\det +1$; only dihedral angles between panels change.
- **Per-panel frames** compose along the crease graph's spanning tree (§2); closure: composition around any loop in $N(A^T)$ must return identity — loop conditions in transformation form.
- **Right basis = simple analysis.** Stiffness in eigenvector basis of $K$ decouples into scalar modes; mechanism-mode coordinates ($V$ basis from SVD) turn "how does it deploy" into motion along a few axes.
- **Invariants as sanity checks.** DOF count must agree in CP and world coordinates (rank is basis-invariant); if not, basis bookkeeping in the code is wrong.

---

## Quick reference

| Tool | Math fact | Fabrication meaning |
|---|---|---|
| $N(R)$ | $\dim = dn - r$ | infinitesimal motions; DOF = nullity − 3 (2D) / − 6 (3D) |
| $N(R^T)$ | $\dim = m - r$ | self-stresses → tensegrity prestress |
| rank $R$ | $= 2n-3$ (2D) full | rigid iff full rank modulo trivial motions |
| Incidence $A$ | rank $= n-1$, loops $= N(A^T)$ | crease-graph connectivity, closure constraints |
| $A^TA\hat{x} = A^Tb$ | normal equations | plane fitting, overdetermined closure |
| $Q^TQ = I$, $\det = +1$ | preserves $\|x\|$ | rigid panel transforms, local frames |
| $x^TKx > 0$ | eigen/pivot/minor tests | stiffness; zero eigenvalue = mechanism |
| $A = U\Sigma V^T$ | bases for all four subspaces | numerical rigidity, Procrustes, flatness check |
| $A^+ = V\Sigma^+U^T$ | least-squares / min-norm | minimal actuation effort |
| $B = M^{-1}AM$ | rank, $\lambda$, det invariant | CP ↔ folded coordinates; per-panel isometry |

Same SVD does the **shape-registration / inspection** job (measure-vs-model): the best rigid fit of a scan to the model = SVD of the cross-covariance (orthogonal Procrustes, the ICP inner step) — see **cad-cam-surfaces.md** (MIT 2.158J).

Vault deep-dive: `concepts/` notes in the MIT prep vault (`four-fundamental-subspaces`, `incidence-matrix`, `least-squares`, `positive-definite`, `singular-value-decomposition`, `pseudoinverse`, …) and `maps/linear-algebra.md`.
