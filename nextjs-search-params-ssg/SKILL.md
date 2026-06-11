---
name: nextjs-search-params-ssg
description: Read URL query params in a Next.js page that's statically generated (SSG). Triggers when seeing "useSearchParams() should be wrapped in a suspense boundary" build errors, or when adding ?foo=bar gating to a static page.
disable-model-invocation: false
---

# `useSearchParams` in SSG pages

## Trigger

- Build error (verbatim): "useSearchParams() should be wrapped in a suspense boundary" — breaks the build OR opts the entire page out of SSG. Cause: App Router treats `useSearchParams()` as dynamic; bites in fully static pages (no `dynamic = "force-dynamic"`, no `revalidate`).
- Adding `?foo=bar` gating to a static page. Typical cases: feature flags via query string (`?beta=1`, `?debug=1`); read-only filters that don't need to be in URL state for SEO; A/B test variant detection.

## Steps

1. Classify the param:
   - Cosmetic / behavioral (debug, beta, theme) → `window.location` workaround (step 2).
   - Content-shape (filter, sort that affects what gets rendered) or affects SEO-critical content / above-the-fold layout → Suspense + `useSearchParams` (step 3).
2. Workaround — read `window.location.search` in `useEffect`:

```tsx
"use client";

const [isBeta, setIsBeta] = useState(false);

useEffect(() => {
  if (typeof window === "undefined") return;
  const params = new URLSearchParams(window.location.search);
  if (params.get("beta") === "1") {
    // eslint-disable-next-line react-hooks/set-state-in-effect
    setIsBeta(true);
  }
}, []);
```

   Trade-offs:
   - ✅ Page stays fully SSG — no Suspense boundary needed
   - ✅ Crawlers see static HTML; only client-side JS reads the param
   - ❌ Brief flash before effect runs (1 frame). Acceptable for non-critical features.
   - ❌ Need eslint disable for `react-hooks/set-state-in-effect`
3. Proper pattern — Suspense boundary:

```tsx
import { Suspense } from "react";

<Suspense fallback={<Skeleton />}>
  <ClientComponent />  {/* uses useSearchParams() inside */}
</Suspense>
```

   Page becomes partially dynamic — search engines still see the fallback, but you trade some SSG benefits.

## Expected result

- Step 2 path: build passes with no Suspense boundary; page remains fully SSG; param takes effect after hydration (1-frame flash).
- Step 3 path: build passes; fallback renders in static HTML.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| "useSearchParams() should be wrapped in a suspense boundary" | `useSearchParams()` called in a static page without Suspense | Step 2 or step 3 |
| Page silently opted out of SSG | Same hook usage | Same fix |
| ESLint `react-hooks/set-state-in-effect` error | setState inside the effect | Keep the `eslint-disable-next-line` comment as shown |
| Gated UI flashes wrong state | Effect runs after first paint | Expected (1 frame); if unacceptable, use step 3 |

## Don't

- ❌ Add `dynamic = "force-dynamic"` just to read a cosmetic param — kills SSG
- ❌ Use `useSearchParams()` bare in a static page
- ❌ Use the `window.location` workaround for content-shape / SEO-critical params

## Notes

- `reference.md` — decision tree, drop-in `useStaticSearchParam` hook, full Suspense pattern, why `useSearchParams` is dynamic, related patterns.
- `scripts/scan.sh` — scan a project for `useSearchParams` call sites and report whether each is in a Suspense boundary or `force-dynamic` page:
  ```bash
  bash ~/.claude/skills/nextjs-search-params-ssg/scripts/scan.sh /path/to/project
  ```
