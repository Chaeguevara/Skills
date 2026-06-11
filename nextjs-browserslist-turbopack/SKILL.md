---
name: nextjs-browserslist-turbopack
description: Modern-target browser compilation in Next.js 16+ with Turbopack. Triggers when Lighthouse "Legacy JavaScript" still flags Array.prototype.at / flat / flatMap / Object.fromEntries / Object.hasOwn polyfills despite setting browserslist, or when a Next.js bundle ships ~14KB of unnecessary polyfills.
disable-model-invocation: false
---

# Next.js 16 + Turbopack + browserslist

## Trigger

- Lighthouse "Legacy JavaScript" insight flags these polyfills (~14 KB) despite a `browserslist` field in `package.json`:
  `Array.prototype.at`, `Array.prototype.flat`, `Array.prototype.flatMap`, `Object.fromEntries`, `Object.hasOwn`, `String.prototype.trimStart`, `String.prototype.trimEnd`
- Project is Next.js 16+ built with Turbopack.
- All of these are Baseline-supported (Chrome 88+, Safari 14+) — not needed for any modern target.

## Steps

1. Root cause: `browserslist` in `package.json` does NOT take effect for Next.js 16 + Turbopack production builds — SWC's transform pipeline reads from a different resolution path than Webpack used to. The `package.json` field gets ignored in some Next 16 build paths; a standalone file is read reliably by SWC during Turbopack builds.
2. Create `.browserslistrc` at repo root with exactly:

```
# .browserslistrc — at repo root
Chrome >= 88
Edge >= 88
Firefox >= 78
Safari >= 14
iOS >= 14
not dead
```

3. Do NOT bump targets higher (e.g. `Chrome >= 100, Safari >= 16`) — Korean / Japanese mobile users still have older Safari. The targets above (Chrome 88 / Safari 14, mid-2020) cover ~98% of real users while dropping the major polyfills.
4. Rebuild, then verify:

```bash
# After build, check the "framework" or "main" chunk for polyfills
grep -lE 'Array\.prototype\.at|Object\.fromEntries|Object\.hasOwn' .next/static/chunks/*.js | head -5
# Expect: empty — no chunk contains those polyfill markers

# Lighthouse: "Legacy JavaScript" insight should not flag them
```

5. Or run the bundled checker (greps built chunks for legacy method polyfills, reports which chunk has them):

```bash
bash ~/.claude/skills/nextjs-browserslist-turbopack/scripts/check-polyfills.sh /path/to/project
```

## Expected result

- The grep in step 4 prints nothing (no chunk contains the polyfill markers).
- Lighthouse "Legacy JavaScript" no longer flags the listed methods; ~14 KB removed from the bundle.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| Polyfills persist after adding `.browserslistrc` | Custom `webpack` config in `next.config.ts` overrides target — it wins over browserslist | Remove/align the webpack target override |
| Polyfills come from one chunk only | A dependency publishes `dist/` already transpiled to ES5 (unusual but happens — e.g. older charting libs) | Contact the maintainer or import a leaner alt |
| node_modules get transpiled | A `swcLoader` or babel config explicitly transpiles node_modules (by default Next does not transpile dependencies) | Remove that config |
| browserslist "set" but ignored | It lives in `package.json` | Move to standalone `.browserslistrc` (step 2) |

## Don't

- ❌ Put `browserslist` in `package.json` and assume Turbopack reads it
- ❌ Bump targets to `Chrome >= 100` / `Safari >= 16` — drops real Korean/Japanese mobile users
- ❌ Skip the post-build grep — config without verification proves nothing

## Notes

- `scripts/check-polyfills.sh` — grep built chunks for legacy method polyfills, report which chunk has them.
