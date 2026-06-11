---
name: nextjs-adsense-script
description: Add Google AdSense to a Next.js App Router site without breaking AdSense validation. Triggers when adding AdSense, fixing "data-nscript attribute" errors, or wiring up adsbygoogle.js script tag.
disable-model-invocation: false
---

# AdSense in Next.js — script tag rules

## Trigger

- Adding Google AdSense / wiring `adsbygoogle.js` in a Next.js App Router site.
- Verbatim AdSense validator error: "AdSense head tag doesn't support data-nscript attribute" (breaks the auto-ad / verification flow).
- Code contains `<Script src="...adsbygoogle.js" />` from `next/script`.

## Steps

1. Pick one pattern: CWV (TBT/LCP) matters → pattern B (step 3); else → pattern A (step 2). Never pass `adsbygoogle.js` to `next/script`'s `src` — it adds `data-nscript="..."` to the rendered tag and AdSense's validator rejects it.
2. Pattern A — inline `<script>` JSX in `<head>` (simplest; blocks render less than you'd expect because async). Raw `<script>` works in App Router; JSX `crossOrigin` (camelCase) renders to `crossorigin`:

```tsx
// app/layout.tsx
<html>
  <head>
    {adsenseClient && (
      <script
        async
        src={`https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=${adsenseClient}`}
        crossOrigin="anonymous"
      />
    )}
  </head>
  <body>...</body>
</html>
```

3. Pattern B — lazy injection via DOM (best for CWV — improves TBT/LCP). Use `next/script` only for a tiny inline bootstrap that creates the AdSense `<script>` itself; the injected tag has no `data-nscript`:

```tsx
import Script from "next/script";

<Script id="adsense-defer" strategy="lazyOnload">
  {`(function(){
    var s=document.createElement('script');
    s.async=true;
    s.crossOrigin='anonymous';
    s.src='https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=${adsenseClient}';
    document.head.appendChild(s);
  })();`}
</Script>
```

   Pair with `<link rel="preconnect" href="https://pagead2.googlesyndication.com" crossOrigin="anonymous" />` in `<head>` so the lazy load is fast when it kicks in.
4. Always serve `public/ads.txt`:

```
google.com, pub-XXXXXXXXXXXXXXXX, DIRECT, f08c47fec0942fa0
```

5. Audit (checks ads.txt presence, detects the anti-pattern, verifies preconnect):

```bash
bash ~/.claude/skills/nextjs-adsense-script/scripts/audit.sh /path/to/project
```

## Expected result

- Rendered AdSense `<script>` tag has NO `data-nscript` attribute (check page source).
- AdSense tag validation / verification passes.
- `/ads.txt` serves the `google.com, pub-...` line.
- audit.sh reports no anti-pattern.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| "AdSense head tag doesn't support data-nscript attribute" | `adsbygoogle.js` loaded via `next/script` `src` | Switch to pattern A or B |
| Script loads twice on client navigation | AdSense script in a client component | Move to `app/layout.tsx` `<head>` |
| AdSense rejects the tag | Missing `crossOrigin="anonymous"` (required by AdSense) | Add it |
| Pattern B ad request slow | No preconnect | Add the preconnect link in step 3 |

## Don't

- ❌ `<Script src="..adsbygoogle.js" />` — adds `data-nscript`, fails validation
- ❌ Putting the AdSense script in a client component — duplicates loads on navigation
- ❌ Forgetting `crossOrigin="anonymous"` — required by AdSense

## Notes

- `reference.md` — full layout.tsx for both patterns, in-content `<ins>` ad slot pattern, ads.txt details, why next/script adds `data-nscript`.
