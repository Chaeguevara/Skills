# Korean fonts in Next.js — CLS and LCP

Korean web fonts in Next.js — CLS and LCP trade-offs. Fixes high CLS, Poor LCP on mobile, "Render blocking requests" with woff2 in the critical path, or adding `next/font/google` for a Korean font.

Extended configs (Noto Sans KR / Pretendard / Spoqa next/font snippets, native-looking CSS fallback chain, why subsetting fails, CLS verification) → `references/cls-korean-fonts-detail.md`.

## Trigger

- High CLS or Poor LCP on mobile in a Next.js site using Korean text.
- Lighthouse "Render blocking requests" shows woff2 in the critical path (flags 1.5–2.0s wasted).
- About to add `next/font/google` for a Korean font (e.g. Noto Sans KR).

## Steps

1. Pick by one condition:
   - Brand-critical typography (visual identity matters more than perf) → Option 1 (step 3): next/font + `display: "optional"` + `preload: false`. CLS ~0 but woff2 still in critical path.
   - Performance-critical site (CWV is revenue, e.g. AdSense / SEO) → Option 2 (step 2): **skip web fonts entirely**, OS Korean font chain in CSS. CLS ~0 AND no critical-path font fetches.
   - Most data/content sites take Option 2. The visual difference between Apple SD Gothic Neo / Pretendard / Malgun Gothic and Noto Sans KR is minor; the perf difference is huge.
2. Option 2 — drop Korean web fonts entirely:

```ts
// app/layout.tsx — DON'T import next/font/google for Korean
// (no notoSansKr at all)
```

```css
/* globals.css */
@theme inline {
  --font-sans:
    -apple-system,                /* iOS / macOS — system Korean = Apple SD Gothic Neo */
    BlinkMacSystemFont,
    "Apple SD Gothic Neo",        /* explicit fallback */
    "Pretendard",                 /* respect user-installed Pretendard */
    "Malgun Gothic",              /* Windows */
    system-ui,
    sans-serif;
}

html, body {
  font-family: var(--font-sans);
  word-break: keep-all;           /* Korean shouldn't break mid-syllable */
}
```

3. Option 1 — keep a web font only if brand identity demands a specific weight or character (e.g. 마플샵 uses Pretendard heavily):

```ts
const pretendard = localFont({
  src: [{ path: "./fonts/Pretendard-Variable.woff2", weight: "100 900" }],
  variable: "--font-pretendard",
  display: "optional",
  preload: false,
});
```

   Trade-off: still pays the woff2 fetch cost (one variable font ≈ 1–2 MB). `preload: false` + `display: optional` means slow-network users see fallback for the entire session; on returning visits the cached font replaces it.
4. Verify:

```bash
# After build, check for font fetches in critical path
ls .next/static/media/*.woff2 | wc -l
# Option 1 (Noto_Sans_KR): ~14 files, 250KB total
# Option 2 (OS fonts only): 0

# Lighthouse mobile
npx lighthouse https://your-site.com --form-factor=mobile --view
# Check "Network dependency tree" for woff2 in critical path
# Check "Render blocking requests" for CSS time including @font-face declarations
```

   Or run the bundled checker (audits `display`, `preload`, `subsets` for any Korean font import):

```bash
bash ~/.claude/skills/nextjs-performance/assets/check-fonts.sh /path/to/project
```

## Expected result

Option 2: 0 KB of font assets fetched, 0 KB of @font-face rules in CSS, Korean text renders instantly with native OS font, no woff2 in Lighthouse critical path. Most Korean users won't notice (they're used to these fonts in 카카오톡, 네이버, 인스타).
Option 1: CLS ~0; woff2 fetch cost remains.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| CLS 0 but LCP still poor | `display: "optional"` prevents the fallback→target swap (CLS→0) but NOT the fetch: browser parses CSS, sees `@font-face { src: url("...woff2") }` with `font-display: optional`, issues all woff2 fetches anyway (may be needed for "future" page loads); doesn't BLOCK rendering but they sit in the network waterfall's critical path | Option 2 |
| ~14 woff2 requests, 250KB | `next/font/google` Noto Sans KR generates ~14 separate woff2 chunks (one per Unicode subset range); on Slow 4G that's ~14 × 17KB = 250KB across ~14 sequential requests | Option 2, or Option 1 with localFont |
| LCP delayed even unpreloaded | @font-face declarations bloat the CSS itself + font fetches saturate the connection slot | Option 2 |
| CLS 0.2+ after font loads | `display: "swap"` — fallback→target reflow | `display: "optional"` or Option 2 |

## Don't

- ❌ Subsetting Korean Unicode (`unicode-range`) — modern 한글 has 11,172 syllables
- ❌ `display: "swap"` — fallback→target reflow CLS to 0.2+
- ❌ Preloading woff2 — 1–2 MB of preload tanks LCP on mobile
- ❌ Trusting `display: optional` alone for perf — it solves CLS, not LCP

## Notes

- `references/cls-korean-fonts-detail.md` — Pretendard / Spoqa configs if you must use a web font, CSS fallback chain that looks native, why subsetting Korean Unicode doesn't help, CLS verification.
- `assets/check-fonts.sh` — audit `display`, `preload`, `subsets` for any Korean font import:
  ```bash
  bash ~/.claude/skills/nextjs-performance/assets/check-fonts.sh /path/to/project
  ```
