---
name: nextjs-performance
description: Next.js web-performance hub — run the Lighthouse / web-vitals audit (LCP/CLS/INP/TBT, bundle, images, fonts, 3rd-party), then route each finding to its Next.js fix shard. web-perf hub — a general front-end performance audit (LCP/CLS/INP/TBT, bundle, images, fonts, 3rd-party) — run the phased Chrome DevTools audit, then map each Lighthouse flag to a fix. Then three specific Next.js fixes. (1) "Legacy JavaScript" polyfills still shipped on Next.js 16 + Turbopack (`Array.prototype.at` / `flat` / `Object.hasOwn`, ~14KB) despite a browserslist field — standalone `.browserslistrc` + modern target → browserslist-turbopack. (2) "Unused preconnect" / "Avoid more than 4 preconnects" / 3rd-party handshake cost (Kakao / AdSense / GA / Stripe) — ≤4 preconnects, crossorigin match, preconnect vs dns-prefetch → preconnect-strategy. (3) CLS from font swap / poor mobile LCP / render-blocking woff2 on a Korean-font Next.js site — next/font `display` optional or drop web fonts for an OS Korean chain → cls-korean-fonts. Triggers (EN+KO) — Lighthouse, LCP, CLS, INP, TBT, "Legacy JavaScript", browserslist, Turbopack, `Array.prototype.at`, preconnect, dns-prefetch, "Unused preconnect", next/font, woff2, "사이트 느리다", "라이트하우스 점수", "폰트 깨진다", "레이아웃 흔들린다".
argument-hint: [Lighthouse flag or symptom]
allowed-tools: Read, Glob, Grep, Bash, Edit
---

# nextjs-performance — Lighthouse audit hub + Next.js fix router

web-perf is the entry hub — run the phased Lighthouse / web-vitals audit (LCP / CLS / INP / TBT, bundle, images, fonts, 3rd-party), which surfaces the Lighthouse flags. Then map each flag to its Next.js fix shard. **The audit IS the diagnostic step — always run it (or the two checker scripts) before applying a fix.**

## Trigger

다음 중 하나라도 매치하면 적용 (EN + KO):

- General front-end perf audit — "audit / profile / optimize page load", Lighthouse score, site speed, Core Web Vitals (LCP / INP / CLS / FCP / TBT / Speed Index), render-blocking resources, layout shifts, caching. "사이트 느리다", "라이트하우스 점수 올려줘", "성능 감사". → run the web-perf audit hub first.
- Lighthouse "Legacy JavaScript" flags `Array.prototype.at` / `flat` / `flatMap` / `Object.fromEntries` / `Object.hasOwn` polyfills (~14KB) despite a `browserslist` field, on a Next.js 16+ Turbopack build. "폴리필이 아직 들어간다", "브라우저슬리스트 무시된다".
- Lighthouse "Unused preconnect" / "Avoid more than 4 preconnects" / "Unused preconnect. Check that the crossorigin attribute is used properly", or 3rd-party handshake cost (Kakao SDK / AdSense / GA / Stripe). Adding `<link rel="preconnect">` / `dns-prefetch`. "preconnect 안 쓰인다", "프리커넥트 너무 많다".
- High CLS / poor mobile LCP / "Render blocking requests" with woff2 in the critical path on a Korean-font Next.js site, or adding `next/font/google` for a Korean font. "CLS 높다", "폰트 때문에 레이아웃 흔들린다", "모바일 LCP 느리다".

## Diagnose first

Don't guess — measure. Run the audit, then the two checker scripts on the project.

```bash
# 1. Phased Lighthouse / web-vitals audit (Chrome DevTools MCP) — surfaces every flag.
#    Full phases (trace → CWV → network → a11y → codebase) in:
#    references/web-perf-audit.md

# 2. Polyfill checker — greps built chunks for legacy-method polyfills (run after `npm run build`)
bash assets/check-polyfills.sh /path/to/project

# 3. Korean-font checker — audits next/font display / preload / subsets
bash assets/check-fonts.sh /path/to/project
```

What each surfaces:

1. **web-perf audit** (`references/web-perf-audit.md`) — the 5-phase hub. Phase 2 rates LCP/CLS/INP/TBT; Phase 3 lists network requests (render-blocking, preconnect, woff2); Phase 5 inspects the codebase (browserslist, fonts). The exact Lighthouse wording it emits keys the Route table below.
2. **`assets/check-polyfills.sh`** — non-empty hits → "Legacy JavaScript" is real → browserslist-turbopack.
3. **`assets/check-fonts.sh`** — `display: swap` / `preload: true` / missing `subsets` warnings → cls-korean-fonts.

## Route

The flag→fix mapper. Keyed by the **exact Lighthouse report wording** the audit surfaces.

| Lighthouse flag (exact wording) | Fix | Shard |
|---|---|---|
| (audit entry point) "audit / profile / optimize", any Core Web Vitals or render-blocking / caching finding before it's classified | Run the 5-phase Chrome DevTools audit; classify each finding, then route it via the rows below | `references/web-perf-audit.md` |
| **"Legacy JavaScript"** — flags `Array.prototype.at` / `flat` / `flatMap` / `Object.fromEntries` / `Object.hasOwn` / `String.prototype.trimStart` polyfills (~14KB) on a Next.js 16 + Turbopack build despite `browserslist` | Add a standalone `.browserslistrc` at repo root (`Chrome >= 88, Safari >= 14, …`) — `package.json` `browserslist` is ignored by Turbopack/SWC. Rebuild + grep chunks (`assets/check-polyfills.sh`) | `references/browserslist-turbopack.md` |
| **"Unused preconnect"** / **"Avoid more than 4 preconnects"** / **"Unused preconnect. Check that the crossorigin attribute is used properly"** — Kakao / AdSense / GA / Stripe handshake | ≤4 preconnects per page, only origins the page requests; match `crossorigin` exactly to the real request; preconnect for LCP-critical, `dns-prefetch` for the rest; move per-route origins out of root layout | `references/preconnect-strategy.md` |
| **"Render blocking requests"** with woff2 in the critical path / high **CLS** from font swap / poor mobile **LCP** on a Korean-font site | `next/font` `display: "optional"` + `preload: false` (Option 1, CLS~0), or drop web fonts for an OS Korean font chain (Option 2, CLS~0 + no font fetch). Audit with `assets/check-fonts.sh` | `references/cls-korean-fonts.md` |

## Notes

- **web-perf is the hub, the three Next.js shards are the fixes.** The audit names the flag; the flag names the shard. Never apply a Next.js fix without first running the audit (or the relevant checker script) to confirm the flag is real — e.g. don't add `.browserslistrc` until `assets/check-polyfills.sh` shows real polyfill hits.
- The two checker scripts live in `assets/` (`check-polyfills.sh`, `check-fonts.sh`); both take the project root as `$1` (default `.`). Run them on the built project (polyfills checker needs `.next/` from `npm run build`).
- Korean web fonts and Korean/Japanese mobile-Safari targets interact: the browserslist fix keeps `Safari >= 14` precisely because Korean mobile users lag; the cls-korean-fonts fix prefers the OS Korean font chain over web fonts. Both are deliberately conservative for KR users.
- Extended Korean-font configs (Pretendard / Spoqa, native CSS fallback chain, subsetting analysis) are in `references/cls-korean-fonts-detail.md`, linked from `references/cls-korean-fonts.md`.
- 4 shards + 1 detail: `references/web-perf-audit.md` (hub), `references/browserslist-turbopack.md`, `references/preconnect-strategy.md`, `references/cls-korean-fonts.md` (+ `references/cls-korean-fonts-detail.md`). Each shard is self-contained — full steps + code + failure table + don'ts.
