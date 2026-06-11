---
name: nextjs-conditional-feature-bundling
description: Split Next.js client bundles so conditional features (?beta=1, admin mode, dialog/modal, "load more" tabs) only download when actually triggered. Triggers when seeing large `_app` or page chunks (200KB+), Lighthouse "Reduce unused JavaScript" with own-domain chunks, when adding feature flags, or when the same code ships to all users despite being used by < 10%.
disable-model-invocation: false
---

# Conditional feature bundling — `next/dynamic` + `import()`

## Trigger

- A feature is opt-in (URL param, button click, admin route, A/B variant) but its code ships in the main bundle to 100% of users. Real-project examples:
  - `?beta=1` recommendation system used by 1% of visitors
  - Modal/dialog opened by < 5% of visits (calendar picker, image cropper, settings)
  - Admin/dev panels gated by env or role
  - Heavy chart/map libraries used only on certain pages or interactions
- Large `_app` or page chunks (200KB+); Lighthouse "Reduce unused JavaScript" listing own-domain chunks.

## Steps

1. Decide per import: React component → `next/dynamic` (step 2). Pure JS lib (algorithms, formatters, validators) → `import()` expression (step 3); `next/dynamic` is for components only. The chunk then only downloads when the trigger fires.
2. Components — `next/dynamic`:

```tsx
"use client";

import dynamic from "next/dynamic";
import { useState } from "react";

// Beta-only UI — chunk separated, downloads on first render
const RecommendBar = dynamic(() => import("./RecommendBar"), { ssr: false });
const RecommendResultCard = dynamic(() => import("./RecommendResultCard"), {
  ssr: false,
});

export default function Page() {
  const [isBeta, setIsBeta] = useState(false);
  // … detect ?beta=1, set isBeta
  return (
    <>
      {/* always-rendered base UI */}
      {isBeta && <RecommendBar />}
      {isBeta && <RecommendResultCard />}
    </>
  );
}
```

   `ssr: false` skips SSR for the dynamic component — appropriate for behavior-driven UI that wouldn't render meaningfully on the server anyway; also saves SSR HTML weight. For SSR-friendly conditional rendering, drop `ssr: false` and provide a `loading` placeholder.
3. Libraries — `import()` inside `useEffect`:

```tsx
"use client";

import { useEffect, useState } from "react";

type RecommendationLib = typeof import("@/lib/parenting/recommendation");

export default function MapView() {
  const [isBeta, setIsBeta] = useState(false);
  // … detect beta

  // Library is only loaded when isBeta becomes true
  const [recLib, setRecLib] = useState<RecommendationLib | null>(null);
  useEffect(() => {
    if (!isBeta || recLib) return;
    let aborted = false;
    import("@/lib/parenting/recommendation").then((mod) => {
      if (!aborted) setRecLib(mod);
    });
    return () => {
      aborted = true;
    };
  }, [isBeta, recLib]);

  // Use the library — guard on null
  const result = useMemo(() => {
    if (!recLib || !someCondition) return null;
    return recLib.rankBySimilarity(/* ... */);
  }, [recLib, /* deps */]);
}
```

   Apply all five points:
   - **Type the lib** with `typeof import(...)` — keeps TypeScript inference without dragging in runtime code
   - **Use `useState`** to store the loaded module — re-renders when module arrives
   - **Guard every usage** with null check — module is `null` until first load
   - **Add `recLib` to useMemo deps** — re-compute after module arrives
   - **Cleanup with `aborted` flag** — avoid setState on unmounted component
4. Verify:

```bash
# After build
npm run build
ls -lh .next/static/chunks/*.js | sort -k5 -h | tail -10
# Look for new tiny chunks (~5-30KB) that correspond to dynamic imports

# In browser DevTools → Coverage tab on first visit
# Confirm dynamic chunks are NOT in initial download
```

## Expected result

- Build output shows new tiny chunks (~5–30KB) for each dynamic import.
- DevTools Coverage on first visit: dynamic chunks absent from initial download; they load only when the trigger fires.
- Lighthouse "Reduce unused JavaScript" drops for own-domain chunks proportional to what you split out.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| Runtime error using the lazy lib | Usage not null-guarded; module is `null` until first load | Guard + add module to useMemo deps |
| setState warning on unmount | Missing cleanup | `aborted` flag pattern in step 3 |
| `next/dynamic` on a non-component | It only accepts components | Use `import()` expression instead |
| LCP got worse after splitting | Lazy-loaded code on the LCP critical path — extra network roundtrip before paint | Keep LCP-path code static |
| No bundle savings | Split code used by >50% of users (chunk overhead exceeds savings) or tiny utility < 5KB (HTTP/2 chunk overhead doesn't pay off) | Revert those splits |

## Don't

- ❌ Lazy-load code on the LCP critical path
- ❌ Lazy-load code used by >50% of users
- ❌ Lazy-load tiny utilities (< 5KB)
- ❌ Skip the null guard / deps / cleanup in the `import()` pattern

## Notes

- `scripts/find-conditional.sh` — scan for `&& <Component` JSX patterns where Component is statically imported, suggesting candidates to convert to `next/dynamic`:
  ```bash
  bash ~/.claude/skills/nextjs-conditional-feature-bundling/scripts/find-conditional.sh /path/to/project
  ```
