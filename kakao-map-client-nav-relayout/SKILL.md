---
name: kakao-map-client-nav-relayout
description: Kakao Map SDK fails to render after Next.js client-side navigation back to a page (blank map). Two causes — stale container children + flexbox dimension delay. Fix with container cleanup before init + ResizeObserver-driven relayout.
---

# Kakao Map blank after client navigation

## Trigger

- Repro flow: 1. Land on `/map` — map renders fine. 2. Navigate to `/map/place/12` (detail). 3. Click breadcrumb back to `/map`. 4. **Map area is blank** — no tiles, no markers.
- Lighthouse / direct URL load works fine; **only client-nav reproduces**.
- Network tab shows no tile requests (no `t1.daumcdn.net`) — that's the giveaway.
- Map instance exists, listeners exist, no errors thrown.

## Steps

1. In the map component's init effect, apply this exact pattern (cleanup before init + ResizeObserver relayout):
   ```tsx
   useEffect(() => {
     let cancelled = false;
     loadKakaoMaps()
       .then((kakao) => {
         if (cancelled || !containerRef.current) return;

         // Cause 1: clear stale children before new Map
         const container = containerRef.current;
         while (container.firstChild) container.removeChild(container.firstChild);

         const instance = new kakao.maps.Map(container, {
           center: new kakao.maps.LatLng(lat, lng),
           level,
         });
         setMap(instance);

         // Cause 2: relayout on every resize until container settles
         if (typeof ResizeObserver !== "undefined") {
           const ro = new ResizeObserver(() => instance.relayout());
           ro.observe(container);
           // Tag observer so we don't double-attach
           (instance as kakao.maps.Map & { __ro?: ResizeObserver }).__ro = ro;
         }
       })
       .catch((err: Error) => {
         if (!cancelled) setError(err.message);
       });
     return () => { cancelled = true; };
     // eslint-disable-next-line react-hooks/exhaustive-deps
   }, []);
   ```
2. Verify by replaying the repro flow from Trigger: land on the map page → open a detail page → breadcrumb back. Confirm tiles render and `t1.daumcdn.net` requests appear in the Network tab.

## Expected result

- Map renders tiles + markers on every path: direct URL load AND client navigation back.
- Tile requests to `t1.daumcdn.net` fire in the Network tab.
- Real case: `src/components/map/KakaoMap.tsx` in 테마지도. Reproduced going `/place/12` → breadcrumb → `/parenting/postpartum-care`. After fix, map renders consistently across all navigation paths.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| Blank map only after client-nav back | **Cause 1: stale container children.** When `KakaoMap` unmounts and remounts (Strict Mode in dev, or genuine remount via Next router), the previous `kakao.maps.Map` instance may leave DOM nodes inside `containerRef.current`. New Map gets created on top; tiles can't compute layout against leftover DOM | `while (container.firstChild) container.removeChild(container.firstChild)` before `new kakao.maps.Map` |
| Tiles never load though Map created | **Cause 2: flexbox dimension delay.** Next.js client navigation transitions layouts in microtasks; a `<div className="flex-1 min-h-0">` containing the map resolves to **0×0** for a frame or two after mount. SDK initializes against 0×0; the first `relayout()` fires too early to recover | ResizeObserver calling `instance.relayout()` on every resize |
| `console.log(containerRef.current.getBoundingClientRect())` shows correct size | You check an event-loop tick later than init — size was 0×0 at init time | Trust the ResizeObserver, not the log |
| Bug missed in testing | Affects only client navigation back, not direct URL load | Always test the nav-back path |

## Don't

- `requestAnimationFrame(() => relayout())` — runs once, may still be 0×0.
- `setTimeout(relayout, 100)` — guess-and-pray.
- `key={pathname}` on the map component — forces remount but doesn't fix the underlying container issue.
- Calling `relayout()` only when `bounds` changes — bounds may not change on nav back.

## Notes

- `ResizeObserver` fires on: initial 0×0 → real dimensions transition, window resize, parent layout reshuffles after navigation. Each fire calls `instance.relayout()` — Kakao re-fetches tiles for the new size. Cheap and idempotent.
- Generalization: same pattern applies to other map SDKs (Naver, MapLibre, Mapbox, Leaflet) — any map that initializes against container dimensions. ResizeObserver-driven relayout is the universal fix.
