---
name: click-anchor-similarity
description: UX pattern for "click any item to compare with all others" without requiring multi-select. Compute single-vector cosine similarity to clicked anchor, sort list, show ≈XX% badges. Triggers when items have vectorizable features and users want to find "more like this".
---

# Click anchor similarity

## Trigger

- User clicks a real estate listing / product / facility and the rest of the list should show "how similar is each to this one?" — without forcing 3-pick comparison or saved favorites
- Items have vectorizable features and users want "more like this" / "이 시설과 비슷한 다른 시설"
- Classic "추천 받기 (3 개 픽 → centroid)" exists but adds friction — it's great for shaping intent over multiple clicks, but users who just want **"more like this one"** need zero-friction comparison: one click, instant ranked list

## Steps

1. Copy the bundled tool `example-implementation.ts` (in this skill directory — minimal `cosineSimilarity` / `vectorMean` / `rankBySimilarity` / `autoWeights` functions) into `lib/recommendation.ts` and import it.

2. Pre-compute feature vectors at build time. Each feature normalized to similar scale (0~1 or z-score) — otherwise high-magnitude features dominate cosine. Keep vectors small (5~10 dims).

```ts
// e.g. [priceNormalized, lat, lng, subwayDistance, hospitalDistance, capacity]
type FeatureVector = number[];
const vectors: Record<string, FeatureVector> = buildVectorsRecord(items);
```

3. On click, compute similarity to all others in-memory, wrapped in `useMemo` keyed on selectedId + vectors:

```ts
const anchorSimilarity = useMemo(() => {
  if (!recLib || !selectedId) return null;
  const anchorVec = vectors[selectedId];
  if (!anchorVec) return null;
  const vecMap = new Map(Object.entries(vectors));
  const ranked = recLib.rankBySimilarity(
    anchorVec, vecMap, new Set([selectedId]), // exclude anchor itself
  );
  const simMap = new Map(ranked.map((r) => [r.id, r.similarity]));
  const order = new Map(ranked.map((r, i) => [r.id, i]));
  return { simMap, order };
}, [recLib, selectedId, vectors]);
```

Cheap — 500 items × 6 dims × 1 cosine = sub-millisecond.

4. Sort the list by anchor order, anchor on top. Apply anchor sort AFTER filters so anchor + 시군구 + 가격대 모두 동시 적용:

```ts
const sorted = useMemo(() => {
  if (!anchorSimilarity) return defaultSort;
  return [...filtered].sort((a, b) => {
    if (a.id === selectedId) return -1;
    if (b.id === selectedId) return 1;
    return (anchorSimilarity.order.get(a.id) ?? 9999) - (anchorSimilarity.order.get(b.id) ?? 9999);
  });
}, [filtered, anchorSimilarity, selectedId]);
```

5. Show the similarity badge on each card, plus a "기준" badge on the anchor:

```tsx
{simPct !== null && (
  <span className="rounded-full px-1.5 py-0.5 text-[10px] font-bold tabular-nums"
    style={{ backgroundColor: simPct >= 70 ? "#F4DCDD" : "#F2F1EC",
             color: simPct >= 70 ? "#8E3F4C" : "#5A5E68" }}>
    ≈ {simPct}%
  </span>
)}
{isAnchor && <Badge>기준</Badge>}
```

Color tiers (fixed):
- ≥70%: theme accent (very similar)
- 50~70%: neutral
- <50%: muted (visible but de-emphasized)

6. If the app ALSO has a multi-pick recommendation mode (가성비 + 위치 + ... 3개 비교): anchor mode is the **default off**, multi-pick is **opt-in via "추천 받기" button**, with this exact priority — explicit recommendation > implicit anchor > curation > sort. Each layer transparent and revertable:

```tsx
const recommendComplete = recommendMode && picks.length >= 3 && recLib;

const sorted = useMemo(() => {
  if (recommendComplete) return recommendedItems;     // multi-pick wins
  if (anchorSimilarity) return anchorSortedItems;     // anchor wins over default
  if (curationId !== "all") return curatedItems;      // curation preset
  return defaultSort;
}, [...]);
```

7. Keep a user-facing sort dropdown ("이름순" / "가격순") — anchor is just one mode (see Don't).

## Expected result

- Click an item → list re-sorts by similarity instantly, anchor pinned on top with "기준" badge, every other card shows ≈XX% badge in the correct color tier
- Clicking a different item re-anchors; clicking outside resets
- Filters still apply (anchor sort runs after filters)
- No network request fires on click

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| One feature dominates ranking | Features not normalized | Normalize each to 0~1 or z-score before building vectors |
| Click lags / jank | Recomputing on every render | `useMemo` keyed on selectedId + vectors (Step 3) |
| Anchor appears in its own ranked list | Anchor not excluded | Pass `new Set([selectedId])` to `rankBySimilarity` |
| Percentages confuse users | No reference point | Add "기준" label on the anchor card |
| Network spinner on click | Fetching upstream API per click | Pre-compute at build time (Step 2); similarity is in-memory |
| Multi-pick and anchor fight over sort | No priority order | Use Step 6 priority: recommendation > anchor > curation > sort |

## Don't

- ❌ **Fetching upstream API per click** — pre-compute vectors at build time, similarity is in-memory.
- ❌ **Expensive feature engineering on click** — keep vectors small (5~10 dims), keep distance metric simple.
- ❌ **Showing percentages without "기준" label on anchor** — confusing without reference.
- ❌ **Re-computing on every render** — wrap in `useMemo` keyed on selectedId + vectors.
- ❌ **Forcing sort to override user choice** — let user pick "이름순" / "가격순" via dropdown; anchor is just one mode.

## Notes

Why it feels right:
- **Zero ceremony** — click and see. No "step 1 / step 2 / step 3".
- **Self-evident comparison** — "이 시설과 비슷한 다른 시설" 직관적
- **Stays out of the way** — clicking a different one re-anchors. Clicking outside resets.
- **Composes with filters** — anchor sort applies AFTER filters, so anchor + 시군구 + 가격대 모두 동시 적용

Real case — 테마지도 산후조리원: anchor similarity over 6 features (price, lat, lng, subway m, obgyn m, hospital m). Click a center → sidebar list re-sorts by similarity, ≈XX% badge on each card. No "추천 모드 진입" friction. Adopted as main UX after testing showed multi-pick was used by < 5% of sessions while anchor compares felt natural to nearly all.
