---
name: nextjs-preconnect-strategy
description: Decide where and how many preconnect / dns-prefetch hints to add in a Next.js App Router site. Triggers when adding `<link rel="preconnect">`, when Lighthouse reports "Unused preconnect" or "Avoid more than 4 preconnects", or when 3rd-party scripts (Kakao SDK, AdSense, GA, Stripe, etc.) need handshake-cost optimization.
disable-model-invocation: false
---

# preconnect strategy

## Trigger

- Adding `<link rel="preconnect">` to a Next.js App Router site.
- Lighthouse warnings: "Unused preconnect", "Avoid more than 4 preconnects", or "Unused preconnect. Check that the crossorigin attribute is used properly."
- 3rd-party scripts (Kakao SDK, AdSense, GA, Stripe, etc.) need handshake-cost optimization.

## Steps

1. Apply three fixed rules:
   1. **Max 4 preconnects per page.** Lighthouse warns above 4. Each preconnect costs a TCP+TLS handshake speculatively.
   2. **Only preconnect to origins the page WILL request.** "Unused preconnect" is the most common Lighthouse warning here.
   3. **Preconnect for resources on the LCP critical path; dns-prefetch for everything else.** preconnect = full handshake (~150ms savings); dns-prefetch = DNS lookup only (~30ms savings, but cheap).
2. Place each hint per this table:

| Resource | Used on every page? | Where to put hint |
|---|---|---|
| Analytics (Vercel, GA, Plausible) | Yes | Root `app/layout.tsx` `<head>` — but use `dns-prefetch`, they're not LCP-critical |
| AdSense | Most pages | Root layout `<head>` `preconnect` — first ad request needs handshake fast |
| Map SDK (Kakao, Mapbox, Google Maps) | Only on map pages | Per-page `<link>` in the map page tsx, NOT root layout |
| CDN for tiles / images | Only when used | Per-page or page-group layout |
| Stripe / payment | Only on checkout | Checkout page only |

   Root `app/layout.tsx` `<head>` is fine for site-wide origins (analytics, AdSense). Putting per-route origins there (e.g. Kakao SDK on a non-map landing page) wastes the handshake AND triggers "Unused preconnect".
3. Per-page preconnect: put `<link>` directly in the page component — Next 14+ hoists it to `<head>`. Works in client components' JSX too:

```tsx
// app/maps/page.tsx (server component)
export default function MapPage() {
  return (
    <>
      <link rel="preconnect" href="https://map-sdk.example.com" crossOrigin="anonymous" />
      <link rel="preconnect" href="https://tile-cdn.example.com" crossOrigin="anonymous" />
      {/* page content */}
    </>
  );
}
```

4. Match `crossorigin` EXACTLY — the silent killer: **preconnect's `crossorigin` attribute MUST match how the actual resource request is made**, otherwise the browser opens a SECOND connection and your preconnect was wasted. Before adding `crossOrigin="anonymous"`, find a real network request to that origin and look at its `crossorigin` attribute / `Sec-Fetch-Mode` header; match exactly. `crossOrigin="anonymous"` is required for fonts and many SDK assets — match what the actual `<script crossorigin>` uses.

| Resource type | Actual fetch behavior | Required preconnect |
|---|---|---|
| `<script src="...">` (no `crossorigin`) | sends without `Origin` header | `<link rel="preconnect" href="...">` (no crossOrigin) |
| `<script src="..." crossorigin="anonymous">` | sends `Origin: ...` | `<link rel="preconnect" crossOrigin="anonymous">` |
| `<img src="..." crossorigin="anonymous">` | sends `Origin: ...` | `<link rel="preconnect" crossOrigin="anonymous">` |
| `<img src="...">` (no crossorigin) | no `Origin` header | `<link rel="preconnect" href="...">` (no crossOrigin) |
| `next/font/google` woff2 | always `crossorigin="anonymous"` | `<link rel="preconnect" crossOrigin="anonymous">` |
| AdSense `adsbygoogle.js` | always `crossorigin="anonymous"` (required) | `<link rel="preconnect" crossOrigin="anonymous">` |

   Real-world example (Kakao Map): the SDK loader appends a plain `<script src="...">` WITHOUT crossorigin; tile PNGs are also fetched without crossorigin. So:

```tsx
// ❌ Wasted preconnect — mismatch
<link rel="preconnect" href="https://dapi.kakao.com" crossOrigin="anonymous" />
<link rel="preconnect" href="https://t1.daumcdn.net" crossOrigin="anonymous" />

// ✅ Matches the actual SDK + tile requests
<link rel="preconnect" href="https://dapi.kakao.com" />
<link rel="preconnect" href="https://t1.daumcdn.net" />
<link rel="preconnect" href="https://mts.daumcdn.net" />
```

5. For uncertain origins, use dns-prefetch — costs almost nothing, just resolves DNS in advance:

```tsx
<link rel="dns-prefetch" href="https://maybe-used.example.com" />
```

   Use cases: origins used on a sub-page the user might navigate to; 3rd-party scripts loaded with `lazyOnload` strategy (their fetch happens late; just dns-prefetch is enough).
6. Verify:

```bash
# Lighthouse insights:
# - "Preconnected origins" — should list only origins the page actually used
# - "Preconnect candidates" — Lighthouse will suggest which origins WOULD benefit
# - "Avoid more than 4 preconnects" — limit total

# Browser network tab:
# Connection time for preconnected origin's first request should be ~0ms
# (DNS+TLS already done before request)
```

## Expected result

- ≤ 4 preconnects per page; every one used by that page.
- DevTools Network: first request to each preconnected origin shows `Connection: 0ms` (already established).
- Lighthouse "Preconnected origins" lists only used origins; no "Unused preconnect" warnings.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| "Unused preconnect. Check that the crossorigin attribute is used properly." (origin IS correct) | crossorigin mismatch between hint and actual request | Match per step 4 table |
| First request shows full handshake (DNS+TLS) despite preconnect | Mismatch opened a second connection — connection must be SAME origin AND SAME credentials mode (`Connection: keep-alive` alone isn't enough) | Match crossorigin exactly |
| "Unused preconnect" on some routes | Per-route origin (e.g. Kakao SDK) hinted in root layout | Move hint to the page that uses it |
| "Avoid more than 4 preconnects" | Too many speculative hints | Demote non-LCP-critical ones to dns-prefetch |

## Don't

- ❌ Preconnecting to your own domain (e.g. `<link rel="preconnect" href="/">`) — browsers already keep this connection warm
- ❌ Adding 5-6 preconnects "just in case" — Lighthouse penalizes; some browsers limit total speculative connections
- ❌ Forgetting `crossOrigin="anonymous"` — for CORS-required resources, the preconnect doesn't apply
- ❌ Putting Kakao/Maps preconnect in root layout when only one route uses the map
- ❌ Adding `crossOrigin="anonymous"` reflexively without checking the actual request's mode
