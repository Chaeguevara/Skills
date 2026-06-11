---
name: mobile-header-info-architecture
description: Mobile-first information architecture for page headers. On narrow viewports the header should carry the primary task only; secondary metadata moves below the fold (e.g., under the map, hero image, or first content block). Triggers when the header looks crowded on mobile, when stakeholders ask "왜 모바일이 무겁지?", when adding meta chips/filters/breadcrumbs, when Lighthouse mobile shows above-the-fold layout shift, or when designing a new domain landing page. Cross-project — applies to any responsive web app where the same header serves both desktop (~1024px+) and mobile (~375–414px).
disable-model-invocation: false
---

# Mobile Header Info Architecture

## Trigger

- Header looks crowded on mobile while fine on desktop
- Stakeholder asks "왜 모바일이 무겁지?"
- Adding meta chips / filters / breadcrumbs to a header
- Lighthouse mobile shows above-the-fold layout shift
- Designing a new domain landing page
- Red-flag measurements (any one = apply this skill; causes in Failure table): mobile header taller than 200px when collapsed; above-the-fold doesn't show the primary task; sticky header covers >15% of the viewport when scrolling; "add a chip" requests are accumulating → the strip is the right home, not the header

The desktop header has room for breadcrumb + title + meta chips + filter row + action buttons. Mobile doesn't. Shoving all of that into a narrow viewport pushes the primary task (map, search box, hero) below the fold, hurts CLS, and feels noisy.

## Steps

1. Classify the page and pick the mobile primary slot from this table:

| Domain pattern | Primary slot on mobile |
|---|---|
| Map-centric (지도가 본체) | The map itself, full-width, header collapsed to title bar |
| Search-centric (검색이 본체) | Search input + 1–2 inline filters |
| Hero/landing | Hero image + 1 CTA |
| Article/guide | Title + TOC anchor or "scroll to first section" |

If the page has *both* a map and a search box, the search box wins above the fold because users still scroll for the map but won't scroll to find a search.

2. Put ONLY these in the header (visible on all sizes): one headline + the primary action (search input, "지도 보기" CTA, or the map itself when the map IS the product).

3. Move ALL of these to a secondary strip below the fold on mobile (same content sits inline in the header on desktop because there's room):
   - Meta chips: "전국 N곳", "마지막 업데이트 YYYY-MM-DD", source attribution, region count, last-updated date, filter pills
   - Filter chips that are "nice to have" — region, category, tier
   - Breadcrumb when it's navigational; if it's only decorative, drop it on mobile
   - Sort selector when there's a sensible default
   - Counts and side annotations

4. Implement with Tailwind `hidden md:contents` (default choice — shares JSX while changing visual position):

```tsx
{/* Mobile: strip lives BELOW the map */}
{/* Desktop: same chips live INSIDE the header via md:contents */}

<header className="flex flex-col gap-2 md:flex-row md:items-baseline md:justify-between">
  <h1>전국 산후조리원 지도</h1>
  <div className="hidden md:contents">
    <MetaChips />
  </div>
</header>

<MapView />

<div className="md:hidden">
  {/* mobile-only strip */}
  <MetaChips />
</div>
```

`md:contents` makes the wrapper disappear at md+ so children become flex/grid items of the header. On mobile the `md:hidden` strip renders below the map. This avoids duplicate `<MetaChips>` mounts when both blocks are always rendered — pick one or the other.

5. ONLY IF `<MetaChips>` is stateful or expensive — mount once and reorder via flex order:

```tsx
<div className="flex flex-col">
  <h1 className="order-1">전국 산후조리원 지도</h1>
  <MapView className="order-2 md:order-3" />
  <MetaChips className="order-3 md:order-2 md:absolute md:top-4 md:right-4" />
</div>
```

Trade-off: `md:absolute` couples the chip layout to the header dimensions. Acceptable if the chip group is small.

## Expected result

- Mobile (375–414px): header ≤ 200px tall, primary task visible above the fold, secondary strip renders below the map/hero/first content block
- Desktop (1024px+): same chips render inline in the header
- No duplicate `<MetaChips>` mounts
- Lighthouse mobile: above-the-fold layout shift gone or reduced

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| Mobile header > 200px collapsed | Too much in the header | Move metadata to the secondary strip (Step 3) |
| Primary task below the fold | Information architecture failure, not CSS | Re-pick the primary slot per Step 1 table |
| Sticky header covers >15% viewport while scrolling | Header competes with content | Collapse header to title bar on mobile |
| Chips render in both blocks at once | Both blocks always rendered | Pick one pattern — Step 4 dual-block or Step 5 single mount |
| Chips misplaced on desktop after Step 5 | `md:absolute` coupled to header dimensions | Use Step 5 only for small chip groups; else Step 4 |

## Don't

- Don't follow the desktop-first instinct ("I have room, let me add more chips") — that is the trap this skill exists to interrupt
- Don't keep a decorative breadcrumb on mobile (Step 3)
- Don't render `<MetaChips>` twice as always-mounted duplicates
- Don't treat "primary task below the fold" as a CSS sizing problem — it's an IA problem

## Notes

Why this matters:
- **CLS**: tall headers push the map / hero down, then JS hydrates and reflows. Smaller header = smaller layout shift.
- **LCP**: the primary task IS usually the LCP element. Push it down and LCP regresses.
- **Conversion**: users on mobile decide in 1–2 seconds whether the page does what they want. If the primary task isn't visible, they bounce.
- **Cognitive load**: chips and metadata are scannable when relevant; they're noise when they appear before the user knows what the page is for.

Related: Lighthouse "Largest Contentful Paint" mobile audit; CLS / above-the-fold patterns.
