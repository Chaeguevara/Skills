---
name: feature-flag-removal
description: Cleanly remove a "?beta=1" / feature flag gate when promoting a feature to GA. Triggers when an isBeta / featureEnabled flag has been gating UI for a while and the user says "promote this to main" / "ship it" / "remove the gate".
---

# Promoting a beta feature

## Trigger
- A flag like `isBeta` or `featureEnabled` has been protecting risky UI from regular users for a while. The flag's tendrils are everywhere.
- User says "promote this to main" / "ship it" / "remove the gate".

## Steps
1. Search every reference:
   ```bash
   grep -rn "isBeta" src/
   ```
2. In ESLint deps arrays of useMemo/useCallback/useEffect — remove `isBeta` from deps and any guards that reference it:
   ```ts
   // before
   }, [filtered, sort, isBeta, curationId]);
   // after
   }, [filtered, sort, curationId]);
   ```
3. In conditionals — reduce to only the meaningful gate:
   ```ts
   // before
   if (isBeta && curationId !== "all") return curated;
   // after
   if (curationId !== "all") return curated;
   ```
4. In JSX — unwrap:
   ```tsx
   // before
   {isBeta && <CurationTabs ... />}
   // after
   <CurationTabs ... />
   ```
5. In useEffect data loading — change trigger from beta entry to a more sensible one:
   ```ts
   // before — load lib only when user enters beta
   useEffect(() => { if (!isBeta || lib) return; import(...).then(setLib); }, [isBeta, lib]);
   // after — load lib when bundle is ready (it's now needed always)
   useEffect(() => { if (!bundle || lib) return; import(...).then(setLib); }, [bundle, lib]);
   ```
6. If nothing reads `isBeta` after migration, delete the whole state block:
   ```ts
   const [isBeta, setIsBeta] = useState(false);
   useEffect(() => {
     const params = new URLSearchParams(window.location.search);
     if (params.get("beta") === "1") setIsBeta(true);
   }, []);
   ```
7. Remove the "BETA" label, amber tint, "이 기능은 실험 중" 카피.
8. Update docs / DevNote to the new default state; update screenshots in marketing pages if any; update analytics labels — old `"beta_curation_click"` → `"curation_click"`.

## Expected result
- `grep -rn "isBeta" src/` returns nothing.
- `npm run lint` passes (deps array warnings catch missed migrations).
- `npm run build` passes.
- Visual regression check on the promoted feature — default state looks right; Beta badge bar gone (no longer signals tentative status). Once-protected features are now the default UX.

## Failure table
| Symptom | Cause | Fix |
|---|---|---|
| Lint deps-array warning | a guard/dep migration missed | redo step-1 grep, fix per steps 2–5 |
| Feature only loads after entering `?beta=1` | useEffect trigger not migrated | step 5: switch trigger to the always-on condition (e.g. bundle ready) |
| Unused-var warning on `isBeta` | state block left behind | step 6: delete the whole block |

## Don't
- Don't ungate everything. Some features are intentionally power-user — keep behind a query-param flag, don't expose in main UI:
  - Map clusterer (`?cluster=1`) — useful when zoomed out at country level, but obscures marker labels
  - Admin / debug overlays
  - Performance toggles (e.g. `?disable-analytics=1`)
  ```ts
  const [clusterEnabled, setClusterEnabled] = useState(false);
  useEffect(() => {
    const params = new URLSearchParams(window.location.search);
    if (params.get("cluster") === "1") setClusterEnabled(true);
  }, []);
  ```
- Don't stop at JSX unwrapping — deps arrays, conditionals, and data-loading triggers also reference the flag.

## Notes — real case: 테마지도 추천 모드 승격
`isBeta` was gating: BETA badge bar, "추천 받기" button, RecommendBar, CurationTabs, recLib loading, marker context labels for picks/recommends, cluster.

Promotion split into two:
- **Main**: 추천 받기 button, CurationTabs, RecommendBar, recLib (always loaded after bundle)
- **Power user (`?cluster=1`)**: clustering only

Total references removed: 14 across 1 file. Net: -14 isBeta references, +1 clusterEnabled query gate.
