---
name: leaflet-marker-hitbox
description: Leaflet `L.circleMarker` 의 `radius` 값이 4 이하면 사용자가 hover/click 거의 불가능 — 특히 모바일 터치. 트리거 — "지도 마커가 작아서 클릭이 안 된다", "히트박스가 너무 작다", "마커가 안 눌린다", 점 단위 Leaflet 지도 컴포넌트 (BusStopsMap, BikeStationsMap, StoreMap 류) 추가/수정 시. 한 줄 fix — `radius >= 5` + mouseover 확대 + `weight >= 1`. Cross-project — Leaflet 쓰는 어느 프로젝트나 적용.
---

# Leaflet circleMarker 히트박스

## Trigger

- 사용자 말: "마커가 안 눌린다", "클릭이 안 된다", "호버해도 툴팁이 안 뜬다", "지도 마커가 작아서 클릭이 안 된다", "히트박스가 너무 작다"
- 모바일 터치에서 손가락이 마커 위에 정확히 안 떨어짐 → 빈 지도 클릭으로 처리됨
- 데스크탑 마우스로도 hover 영역이 좁아 tooltip 트리거 어려움
- 코드 패턴 (이게 원인):

```ts
L.circleMarker([lat, lng], {
  radius: 2,        // ← 너무 작음
  weight: 0.5,      // ← 외곽선 거의 안 보임
  fillOpacity: 0.8,
})
```

- 점 단위 Leaflet 지도 컴포넌트 (BusStopsMap, BikeStationsMap, StoreMap 류) 추가/수정 시 선제 적용

원리: Leaflet 의 `L.circleMarker({ radius })` 는 SVG circle 의 픽셀 반지름이고 hit-test 영역 = 반지름 픽셀. radius 2 = 4x4 = 16 pixel² 클릭 가능 영역. iOS Human Interface Guidelines / Material Design 둘 다 **최소 터치 타겟 44x44 px** (= 1,936 pixel²) 권장 — 100배 이상 차이.

## Steps

1. `circleMarker` 옵션을 아래 값으로 고정한다:

```ts
const marker = L.circleMarker([lat, lng], {
  radius: 5,        // 최소 5, 권장 6~7
  weight: 1,        // 외곽선 1px 이상
  fillOpacity: 0.75,
});
// hover/touch 시 확대 + 진하게
marker.on("mouseover", () => {
  marker.setStyle({ radius: 8, fillOpacity: 0.95 });
});
marker.on("mouseout", () => {
  marker.setStyle({ radius: 5, fillOpacity: 0.75 });
});
```

2. radius 는 마커 밀도에 따라 이 표의 값을 그대로 사용한다:

| 마커 밀도 | radius | hover | 비고 |
|---|---|---|---|
| 500+ 마커 (도시 단위 POI) | 7 | 10 | 적당히 큼, 줌 아웃 시도 식별 가능 |
| 2,000+ 마커 (촘촘한 데이터) | 5 | 8 | 너무 키우면 도시 단위 줌에서 떡칠 |
| < 100 마커 (랜드마크) | 9~12 | 14 | 시각적 강조 |

3. 검증 grep 을 실행한다 — 출력이 0건이어야 함:

```bash
# circleMarker radius 4 이하 검출
grep -rn "circleMarker" src/components/ -A 5 | grep -E "radius:\s*[0-4],?"
# 0건이어야 함
```

4. 수동 점검 2가지를 수행한다:
   - 모바일 chrome devtools 360x640 viewport 에서 손가락 (40x40 박스) 위에 마커가 들어오는지
   - desktop 1280x720 에서 빠르게 마우스 오버 시 hover state 활성

## Expected result

- grep 검출 0건 (radius 4 이하 없음)
- 360x640 viewport 에서 40x40 손가락 박스 안에 마커 포함
- 1280x720 에서 마우스 오버 시 hover state (radius 8, fillOpacity 0.95) 즉시 활성

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| 마커가 안 눌림 / tooltip 안 뜸 | `radius: 2~4` — hit-test 영역 16 pixel² 수준 | `radius >= 5` + mouseover 확대 |
| 외곽선이 안 보임 | `weight: 0.5` | `weight: 1` 이상 |
| 줌 아웃 시 도시가 떡칠 | radius 를 밀도 무시하고 키움 | 밀도별 표 값 사용 (2,000+ 마커면 radius 5) |

## Don't

- ❌ radius 20+ 로 무차별 키움 — 줌 아웃 시 도시가 떡칠
- ❌ 보이지 않는 큰 hit-box marker 를 별도로 위에 깔기 — 메모리/렌더 비용 2배 + tooltip 중복
- ❌ pointer-events 만 늘리고 radius 그대로 — 시각적으로 안 보이는 영역이 클릭됨, UX 혼란

## Notes

- 관련 skill: `leaflet-zindex-isolation` — Leaflet 의 다른 stacking 이슈
