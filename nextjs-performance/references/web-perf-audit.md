# Web Performance Audit (Lighthouse / web-vitals hub)

The phased front-end performance audit. Run this first — it surfaces the Lighthouse flags. Then route each finding to its fix shard (`references/browserslist-turbopack.md`, `references/preconnect-strategy.md`, `references/cls-korean-fonts.md`) via the Route table in `../SKILL.md`.

Analyzes web performance using Chrome DevTools MCP. Measures Core Web Vitals (LCP, INP, CLS) and supplementary metrics (FCP, TBT, Speed Index), identifies render-blocking resources, network dependency chains, layout shifts, caching issues, and accessibility gaps. Use when asked to audit, profile, debug, or optimize page load performance, Lighthouse scores, or site speed. Biases towards retrieval from current documentation over pre-trained knowledge.

## Trigger

- User asks to audit, profile, debug, or optimize page load performance, Lighthouse scores, or site speed
- User mentions Core Web Vitals (LCP, INP, CLS), FCP, TBT, Speed Index, render-blocking resources, layout shifts, caching issues, or accessibility gaps

## Steps

1. **Verify MCP tools FIRST.** Try calling `navigate_page` or `performance_start_trace`. If unavailable, STOP — the chrome-devtools MCP server isn't configured. Ask the user to add this to their MCP config, then stop until it's added:

```json
"chrome-devtools": {
  "type": "local",
  "command": ["npx", "-y", "chrome-devtools-mcp@latest"]
}
```

2. **Copy this checklist** into your working notes and tick phases as you go:

```
Audit Progress:
- [ ] Phase 1: Performance trace (navigate + record)
- [ ] Phase 2: Core Web Vitals analysis (includes CLS culprits)
- [ ] Phase 3: Network analysis
- [ ] Phase 4: Accessibility snapshot
- [ ] Phase 5: Codebase analysis (skip if third-party site)
```

3. **Phase 1 — Performance trace.**
   a. `navigate_page(url: "<target-url>")`
   b. Start a trace with reload to capture cold-load metrics: `performance_start_trace(autoStop: true, reload: true)`
   c. Wait for trace completion, then retrieve results.

4. **Phase 2 — Core Web Vitals analysis.** For each metric, call:

```
performance_analyze_insight(insightSetId: "<id-from-trace>", insightName: "LCPBreakdown")
```

Common insight names (names may vary across Chrome DevTools versions — if a name doesn't work, check the `insightSetId` from the trace response to discover available insights):

| Metric | Insight Name | What to Look For |
|--------|--------------|------------------|
| LCP | `LCPBreakdown` | Time to largest contentful paint; breakdown of TTFB, resource load, render delay |
| CLS | `CLSCulprits` | Elements causing layout shifts (images without dimensions, injected content, font swaps) |
| Render Blocking | `RenderBlocking` | CSS/JS blocking first paint |
| Document Latency | `DocumentLatency` | Server response time issues |
| Network Dependencies | `NetworkRequestsDepGraph` | Request chains delaying critical resources |

Rate each metric against these thresholds (good / needs-improvement / poor):
- TTFB: < 800ms / < 1.8s / > 1.8s
- FCP: < 1.8s / < 3s / > 3s
- LCP: < 2.5s / < 4s / > 4s
- INP: < 200ms / < 500ms / > 500ms
- TBT: < 200ms / < 600ms / > 600ms
- CLS: < 0.1 / < 0.25 / > 0.25
- Speed Index: < 3.4s / < 5.8s / > 5.8s

5. **Phase 3 — Network analysis.** List all requests:

```
list_network_requests(resourceTypes: ["Script", "Stylesheet", "Document", "Font", "Image"])
```

Check each of these 6 items:
1. **Render-blocking resources**: JS/CSS in `<head>` without `async`/`defer`/`media` attributes
2. **Network chains**: Resources discovered late because they depend on other resources loading first (e.g., CSS imports, JS-loaded fonts)
3. **Missing preloads**: Critical resources (fonts, hero images, key scripts) not preloaded
4. **Caching issues**: Missing or weak `Cache-Control`, `ETag`, or `Last-Modified` headers
5. **Large payloads**: Uncompressed or oversized JS/CSS bundles
6. **Unused preconnects**: If flagged, verify by checking if ANY requests went to that origin. If zero requests, it's definitively unused — recommend removal. If requests exist but loaded late, the preconnect may still be valuable. (Full fix → `references/preconnect-strategy.md`.)

For detailed request info: `get_network_request(reqid: <id>)`

6. **Phase 4 — Accessibility snapshot.** Run `take_snapshot(verbose: true)` and flag high-level gaps:
   - Missing or duplicate ARIA IDs
   - Elements with poor contrast ratios (check against WCAG AA: 4.5:1 for normal text, 3:1 for large text)
   - Focus traps or missing focus indicators
   - Interactive elements without accessible names

7. **Phase 5 — Codebase analysis.** Skip this phase entirely if auditing a third-party site without codebase access. Otherwise:

   a. Detect framework & bundler by searching for config files (also check `package.json` for framework dependencies and build scripts):

| Tool | Config Files |
|------|--------------|
| Webpack | `webpack.config.js`, `webpack.*.js` |
| Vite | `vite.config.js`, `vite.config.ts` |
| Rollup | `rollup.config.js`, `rollup.config.mjs` |
| esbuild | `esbuild.config.js`, build scripts with `esbuild` |
| Parcel | `.parcelrc`, `package.json` (parcel field) |
| Next.js | `next.config.js`, `next.config.mjs` |
| Nuxt | `nuxt.config.js`, `nuxt.config.ts` |
| SvelteKit | `svelte.config.js` |
| Astro | `astro.config.mjs` |

   b. Tree-shaking & dead code:
   - **Webpack**: check for `mode: 'production'`, `sideEffects` in package.json, `usedExports` optimization
   - **Vite/Rollup**: tree-shaking enabled by default; check for `treeshake` options
   - **Look for**: barrel files (`index.js` re-exports), large utility libraries imported wholesale (lodash, moment)

   c. Unused JS/CSS:
   - Check for CSS-in-JS vs. static CSS extraction
   - Look for PurgeCSS/UnCSS configuration (Tailwind's `content` config)
   - Identify dynamic imports vs. eager loading

   d. Polyfills:
   - Check for `@babel/preset-env` targets and `useBuiltIns` setting
   - Look for `core-js` imports (often oversized)
   - Check `browserslist` config for overly broad targeting (Next 16 + Turbopack legacy-JS fix → `references/browserslist-turbopack.md`)

   e. Compression & minification:
   - Check for `terser`, `esbuild`, or `swc` minification
   - Look for gzip/brotli compression in build output or server config
   - Check for source maps in production builds (should be external or disabled)

8. **Output the report** in exactly this format:
   1. **Core Web Vitals Summary** — table with metric, value, and rating (good/needs-improvement/poor)
   2. **Top Issues** — prioritized list of problems with estimated impact (high/medium/low)
   3. **Recommendations** — specific, actionable fixes with code snippets or config changes
   4. **Codebase Findings** — framework/bundler detected, optimization opportunities (omit if no codebase access)

## Expected result

- All applicable checklist phases ticked
- Every Core Web Vitals metric has a measured value AND a rating from the Step 4 thresholds
- Every recommendation has a quantified estimated impact; nothing with 0ms impact is recommended
- Report follows the 4-section Step 8 format

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| `navigate_page` / `performance_start_trace` unavailable | chrome-devtools MCP server not configured | Give the user the Step 1 MCP config JSON and stop |
| Trace returns empty or fails | Page didn't load correctly | Re-run `navigate_page` first, verify load, then retrace |
| Insight name not found | Names vary across Chrome DevTools versions | Inspect the trace response / `insightSetId` to list available insights |
| "Unused preconnect" flagged | Origin may still receive late requests | Count requests to that origin: zero = definitively unused, recommend removal; late requests = preconnect may still be valuable (`references/preconnect-strategy.md`) |

## Don't

- Don't cite metric numbers or recommendations from pre-trained knowledge — your knowledge of web performance metrics, thresholds, and tooling APIs may be outdated. **Prefer retrieval over pre-training**; use the Notes retrieval sources.
- Don't recommend removing something before verifying it is actually unused.
- Don't prioritize changes with 0ms estimated impact. If render-blocking resources have 0ms estimated impact, note but don't recommend action.
- Don't say "optimize images" — say "compress hero.png (450KB) to WebP". Be specific.
- Don't pile on issues for an already-excellent site — a site with 200ms LCP and 0 CLS is already excellent; say so. Prioritize ruthlessly.
- Don't hedge — verify claims by checking network requests, DOM, or codebase, then state findings definitively. Be assertive.
- Don't run Phase 5 on a third-party site without codebase access.

## Notes

Retrieval sources:

| Source | How to retrieve | Use for |
|--------|----------------|---------|
| web.dev | `https://web.dev/articles/vitals` | Core Web Vitals thresholds, definitions |
| Chrome DevTools docs | `https://developer.chrome.com/docs/devtools/performance` | Tooling APIs, trace analysis |
| Lighthouse scoring | `https://developer.chrome.com/docs/lighthouse/performance/performance-scoring` | Score weights, metric thresholds |

Quick tool reference:

| Task | Tool Call |
|------|-----------|
| Load page | `navigate_page(url: "...")` |
| Start trace | `performance_start_trace(autoStop: true, reload: true)` |
| Analyze insight | `performance_analyze_insight(insightSetId: "...", insightName: "...")` |
| List requests | `list_network_requests(resourceTypes: ["Script", "Stylesheet", ...])` |
| Request details | `get_network_request(reqid: <id>)` |
| A11y snapshot | `take_snapshot(verbose: true)` |
