---
name: tailwind-v4-theme-bridge
description: Expose CSS custom properties as Tailwind utility classes in v4 via @theme inline (--color-*, --shadow-*, --font-*). Triggers when you have a design token system in CSS variables but components still use raw rose-500/zinc-200/shadow-sm Tailwind utilities — this bridges them.
---

# Tailwind v4 theme bridge

## Trigger

- Design tokens exist in `:root` but components still use raw Tailwind utilities — tokens defined but unused, components off-system:
  ```css
  :root {
    --theme-500: #C96A75;
    --theme-700: #8E3F4C;
    --shadow-soft-2: 0 4px 12px rgba(...);
  }
  ```
  ```tsx
  <div className="bg-rose-500 shadow-sm">
  ```

## Steps

1. In the global CSS (e.g. `src/app/globals.css`), after `@import "tailwindcss";`, add an `@theme inline` block exposing each token:
   ```css
   @import "tailwindcss";

   @theme inline {
     --font-sans: -apple-system, BlinkMacSystemFont, ...;

     /* Color palette → bg-theme-500, text-theme-700, border-theme-100 etc. */
     --color-theme-50:  #FBF0F0;
     --color-theme-100: #F4DCDD;
     --color-theme-300: #E5A8AA;
     --color-theme-500: #C96A75;
     --color-theme-700: #8E3F4C;
     --color-theme-tint: #FDF7F8;

     /* Shadow scale → shadow-soft-1, shadow-soft-2 etc. */
     --shadow-soft-1: 0 1px 2px rgba(15,17,21,0.04);
     --shadow-soft-2: 0 4px 12px rgba(15,17,21,0.06), 0 1px 2px rgba(15,17,21,0.04);
     --shadow-soft-3: 0 12px 32px rgba(15,17,21,0.10);
     --shadow-soft-pop: 0 20px 60px rgba(15,17,21,0.16);
   }
   ```
2. Name each token by Tailwind's `--{prefix}-{name}` namespaces (utilities are generated from these):

   | Prefix      | Utilities generated                                |
   | ----------- | -------------------------------------------------- |
   | `--color-*` | `bg-*`, `text-*`, `border-*`, `ring-*`, `divide-*` |
   | `--shadow-*`| `shadow-*`                                         |
   | `--font-*`  | `font-*` (font-family)                             |
   | `--text-*`  | `text-*` (font-size)                               |
   | `--spacing-*`| `p-*`, `m-*`, `gap-*`, etc.                       |
   | `--radius-*`| `rounded-*`                                        |

3. Use the generated utilities in components:
   ```tsx
   <div className="bg-theme-50 text-theme-700 shadow-soft-2 hover:bg-theme-100">
   ```
4. Migrate gradually — change `rose` to `theme` as you touch components:
   ```tsx
   // Before
   <div className="bg-rose-500 hover:bg-rose-600 shadow-sm">

   // After
   <div className="bg-theme-500 hover:bg-theme-700 shadow-soft-1">
   ```
5. Keep `:root` legacy variables (`--theme-500`, `--sh-2`) for inline styles where Tailwind utilities don't fit:
   ```tsx
   <div style={{ background: "linear-gradient(135deg, var(--theme-300), var(--theme-500))" }}>
   ```

## Expected result

- `bg-theme-500`, `text-theme-700`, `shadow-soft-1` etc. compile and render with the token values.
- Real case — 테마지도: `src/app/globals.css` exposes `--color-theme-{50,100,300,500,700,ink,tint}` and `--shadow-soft-{1,2,3,pop}`. Components migrated from `bg-rose-500 shadow-sm` to `bg-theme-500 shadow-soft-1`. CenterCard, GradeBadge, TopFacilities, MetaCard share a theme-aware token system. Adding "moto" or "realestate" theme later = define `[data-theme="moto"] { --color-theme-500: #9C6F1F; ... }`. Zero component changes.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| Token generates no utility | Tailwind expects the `--color-*` prefix specifically — `--theme-color-500` won't generate utilities | Rename to `--color-theme-500` |
| Token change doesn't propagate to UI | Hex hardcoded in components | Always reference the token by name |
| Two diverging values for one token | Same value defined in both `@theme inline` and `:root` | Keep one source of truth: if `@theme inline` has it, `:root` doesn't need it. (Keep both temporarily during migration; long-term consolidate.) |
| Tokens defined but no utilities anywhere | All tokens live only in legacy `:root` | Useful but not Tailwind-discoverable — add the `@theme inline` bridge (step 1) |

## Don't

- ❌ Don't rip out raw Tailwind colors in one sweep — migrate gradually (step 4).
- ❌ Don't define all tokens in legacy `:root` only.
- ❌ Don't define the same value twice as an end state.
- ❌ Don't hardcode hex everywhere — breaks the bridge.
- ❌ Don't forget Tailwind expects the `--color-*` prefix specifically.

## Notes

Why bother:

1. **System enforcement** — designer changes `--color-theme-500` once, every `bg-theme-500` component updates.
2. **Dark mode ready** — switch token values via `[data-theme="dark"]`, every utility responds.
3. **Multi-theme** — postpartum 로즈 / 부동산 인디고 / 등산 모스 gr린 — same component, different `data-theme` attribute, different palette.
4. **Discoverability** — `bg-theme-500` reads as semantic; `bg-rose-500` is generic.
