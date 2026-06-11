---
name: rsc-client-prop-shape
description: Decide what shape of data to send from a Next.js Server Component to a Client Component. Triggers when about to pass a large server-loaded dataset (parsed JSON, DB query result, computed map) as a prop to a "use client" component.
disable-model-invocation: false
---

# RSC → client prop shape

## Trigger

- About to pass a large server-loaded dataset (parsed JSON, DB query result, computed map) as a prop to a `"use client"` component
- "First Load JS" stays small but page HTML response is huge — Network tab shows the page document at hundreds of KB
- Lighthouse complains "Avoid huge document size" or "Reduce initial HTML"
- View-source shows a giant `<script>` blob of `self.__next_f.push(...)` lines — that blob is the RSC payload where serialized props live

## Steps

1. Measure the page HTML size:
   ```bash
   curl -s http://localhost:3000/path | wc -c
   # Or in dev: Network tab → click main page document → Headers → Content-Length
   ```
   If < 100000 bytes (100KB) for a static-ish page: stop, no fix needed. Otherwise continue.

2. List the fields the client render path actually uses, then pick exactly one branch:
   - Client uses a subset of fields → step 3
   - Client needs a derived value (averages, normalized vectors, classifications) → step 4
   - Client genuinely needs the full dataset (interactive map/graph) → step 5

3. **Projection** — pass only fields used in the client render path:
   ```ts
   // ❌ Server component
   const fullData = loadDeepJoinedData();  // 1MB nested objects with 20 fields
   return <ClientView data={fullData} />;

   // ✅ Compact projection — only what the UI uses
   type CompactRow = { id: string; price: number; lat: number; lng: number };
   const compact: Record<string, CompactRow> = {};
   for (const row of fullData) {
     compact[row.id] = { id: row.id, price: row.price, lat: row.lat, lng: row.lng };
   }
   return <ClientView data={compact} />;
   ```
   1 MB → 15 KB is a common reduction. Go to step 6.

4. **Pre-compute on the server** — compute once server-side, pass only the result:
   ```ts
   // ✅ Server pre-computes; client just renders
   const districtAvg: Record<string, number> = computeDistrictAverages(rawCenters);
   return <ClientMap centers={lightCenters} districtAvg={districtAvg} />;
   ```
   Go to step 6.

5. **Split fetch** — move data out of the HTML into a CDN-cacheable JSON loaded in parallel:
   1. Static JSON route handler at `app/data/<bundle-name>.json/route.ts` (built once, served as a static file with CDN caching):
      ```ts
      import { NextResponse } from "next/server";
      export const dynamic = "force-static";
      export const revalidate = false;
      export function GET() {
        return NextResponse.json({ centers, vectors, nearbyMeta, hospitals, districtAvgs });
      }
      ```
   2. Client component fetches on mount, replacing all heavy props:
      ```tsx
      "use client";
      const [bundle, setBundle] = useState<Bundle | null>(null);
      useEffect(() => {
        fetch("/data/postpartum-bundle.json").then((r) => r.json()).then(setBundle);
      }, []);
      const centers = useMemo(() => bundle?.centers ?? [], [bundle]);
      // … other slices
      ```
      Wrap each slice in `useMemo` — keeps reference stability for downstream `useMemo` deps.
   3. Server page keeps only what the SSR header / metadata needs:
      ```tsx
      const placedCount = loadCenters().filter((c) => c.position).length;
      // …header SSR with placedCount
      <ClientMapView />  // no data props
      ```

6. Re-run the step 1 measurement.

## Expected result

- `curl -s http://localhost:3000/path | wc -c` < 100000 for a static-ish page.
- Real case (split fetch): a map page passing `centers: PostpartumCareCenter[]` (472 rows) + `vectors` + `nearbyMeta` + `hospitals` + `districtAvgs` produced 998KB SSR HTML; the single largest `<script>self.__next_f.push(...)` blob was 345KB — the serialized prop tree. After fix: **998KB → 27KB HTML**. Bundle JSON 300KB but cached separately by CDN.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| HTML still huge after projection | Another prop still serialized in the RSC payload | Inspect the `self.__next_f.push(...)` blob content; project or split that prop too |
| Skeleton shows ~200ms before data after split fetch | Data loads on mount | Accepted trade-off for interactive maps — the map widget itself takes longer to render anyway |
| Downstream `useMemo` recomputes every render after split fetch | Slices from `bundle` get new references | Wrap each slice in its own `useMemo` |
| JSON route not served as static file | Missing static config | Add `export const dynamic = "force-static"; export const revalidate = false;` |

## Don't

- Don't ship raw data + the derivation logic to the client — compute server-side once, pass the result.
- Don't judge by "First Load JS" alone — serialized props live in the HTML document, not JS chunks.
- Don't inline a full dataset as a prop when the client needs all of it — fetch client-side from a JSON file (cacheable by CDN, separate from HTML; page HTML stays small, data loads in parallel and is cached separately), e.g. `fetch('/data/centers.json')` in a `useEffect`.

## Notes

- Why: Server Components can `import fs` and load big JSON / run heavy compute. A prop passed to a `"use client"` child ships fully serialized in the page HTML as RSC payload. 1 MB JSON prop = 1 MB inline JSON in the HTML response = bigger TTFB, bigger LCP, more bytes parsed before hydration.
- `reference.md` — `projectById` helper, two split-fetch patterns (route vs. emit-to-public), measurement, decision rubric by data size
- `scripts/measure.sh` — list prerendered HTML/RSC sizes after a build, flag anything over a configurable limit
  ```bash
  bash ~/.claude/skills/rsc-client-prop-shape/scripts/measure.sh /path/to/project 200
  ```
