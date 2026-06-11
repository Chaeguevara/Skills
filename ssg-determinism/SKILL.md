---
name: ssg-determinism
description: Pre-compute data at build time without breaking deterministic builds. Triggers when running clustering, sampling, or any randomized algorithm in a Next.js SSG / Astro build / static generation step that should produce the same output every build.
disable-model-invocation: false
---

# Deterministic SSG pre-computation

## Trigger

- About to run K-means / K-medoids clustering, sampling, hash-based assignment, or any randomized algorithm during `next build`, an Astro build, or any static generation step (server components, `generateStaticParams` loaders, scripts)
- "Recommendation pages keep changing between deploys"
- "Cluster assignments shuffle on every CI run"
- Diffs in committed `data/*.json` even when input is identical

## Steps

1. Find nondeterminism in build-time code:
   ```bash
   grep -rn "Math.random" src/ scripts/
   ```
2. For each hit, pick exactly one branch:
   - K-means / clustering init → step 3
   - Sampling ("top N") → step 4
   - Randomness genuinely required → step 5
3. **K-means: max-min-distance init** (deterministic, ≈K-means++ quality):
   ```ts
   function initialCenters(points: Vec[], k: number): Vec[] {
     const centers: Vec[] = [points[0]]; // deterministic seed
     while (centers.length < k) {
       let bestIdx = -1;
       let bestDist = -1;
       for (let i = 0; i < points.length; i++) {
         const minDist = Math.min(
           ...centers.map((c) => distance(points[i], c)),
         );
         if (minDist > bestDist) {
           bestDist = minDist;
           bestIdx = i;
         }
       }
       centers.push(points[bestIdx]);
     }
     return centers;
   }
   ```
   The first center is `points[0]` (stable: input is sorted by ID). Each subsequent center maximizes minimum distance from picked centers — same input → same output.
4. **Sampling: take ordered, not random.** Sort by a stable key (e.g. id, score) first:
   ```ts
   // ❌ const sample = arr.sort(() => Math.random() - 0.5).slice(0, n);
   // ✅
   const sample = arr.slice(0, n);  // input must be deterministically ordered
   ```
5. **Seeded RNG** (when you really need randomness):
   ```ts
   // mulberry32 — small, deterministic
   function mulberry32(seed: number) {
     return function () {
       seed |= 0;
       seed = (seed + 0x6D2B79F5) | 0;
       let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
       t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
       return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
     };
   }
   const rng = mulberry32(42);  // fixed seed
   ```
6. Verify — run the ingest / build twice and diff:
   ```bash
   npm run build && cp -r data/clustered data/clustered-1
   npm run build && diff -r data/clustered data/clustered-1
   # expect no output
   ```

## Expected result

- The step 6 `diff -r` prints nothing (empty diff between two consecutive builds).
- In CI: `git diff --exit-code data/` after the build step passes.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| Different cluster IDs each build | `Math.random()` cluster init | Max-min-distance init seeded from `points[0]` (step 3) |
| Different "top N" each build | Random-shuffle sampling | `arr.slice(0, n)` on a stable-key-sorted input (step 4) |
| Different bucket per build | Hash-based assignment with random salt | Fixed seed / deterministic hash input |
| Diff still nonempty after seeding | Input order itself not stable | Sort input by ID before clustering/sampling |
| Output changes although `Math.random` removed | Nondeterminism source beyond `Math.random` | See the table in `reference.md` |

## Don't

- Don't use `arr.sort(() => Math.random() - 0.5).slice(0, n)` for sampling.
- Don't seed an RNG with `Date.now()` or anything build-time-varying — use a fixed seed (e.g. `42`).
- Don't assume `points[0]` is stable unless the input is deterministically ordered (sorted by ID).

## Notes

- Why this matters: nondeterministic build output breaks **incremental redeploys, cache hits, and CDN edge cache**. Worse: users see a different "recommended" / "clustered" view per deploy with no real underlying data change.
- `reference.md` — drop-in deterministic K-means + mulberry32 seeded RNG + table of nondeterminism sources beyond Math.random
- `scripts/verify.sh` — run a build/ingest command twice and diff the output dir
  ```bash
  bash ~/.claude/skills/ssg-determinism/scripts/verify.sh "npm run ingest:postpartum-care" data/parenting
  ```
