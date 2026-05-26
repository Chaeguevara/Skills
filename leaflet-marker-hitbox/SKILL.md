---
name: leaflet-marker-hitbox
description: Leaflet `L.circleMarker` 의 `radius` 값이 4 이하면 사용자가 hover/click 거의 불가능 — 특히 모바일 터치. 트리거 — "지도 마커가 작아서 클릭이 안 된다", "히트박스가 너무 작다", "마커가 안 눌린다", 점 단위 Leaflet 지도 컴포넌트 (BusStopsMap, BikeStationsMap, StoreMap 류) 추가/수정 시. 한 줄 fix — `radius >= 5` + mouseover 확대 + `weight >= 1`. Cross-project — Leaflet 쓰는 어느 프로젝트나 적용.
---

# Leaflet circleMarker 히트박스

Leaflet 의 `L.circleMarker({ radius })` 는 SVG circle 의 픽셀 반지름. `radius: 2 ~ 3` 으로 두면 화면 위 점이 너무 작아 클릭 영역도 같이 작아진다. iOS Human Interface Guidelines / Material Design 둘 다 **최소 터치 타겟 44x44 px** 권장.

## 증상

- 사용자: "마커가 안 눌린다 / 클릭이 안 된다 / 호버해도 툴팁이 안 뜬다"
- 모바일 터치에서 손가락이 정확한 마커 위에 떨어지지 않음 → 빈 지도 클릭으로 처리
- 데스크탑 마우스로도 hover 영역 좁아 tooltip 트리거 어려움

## 원인

```ts
L.circleMarker([lat, lng], {
  radius: 2,        // ← 너무 작음
  weight: 0.5,      // ← 외곽선 거의 안 보임
  fillOpacity: 0.8,
})
```

SVG circle 의 hit-test 영역 = 반지름 픽셀. radius 2 = 4x4 = 16 pixel² 클릭 가능 영역.
Apple HIG 권장 44x44 = 1,936 pixel². 100배 이상 차이.

## Fix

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

### 권장 radius 값 가이드 (마커 밀도별)

| 마커 밀도 | radius | hover | 비고 |
|---|---|---|---|
| 500+ 마커 (도시 단위 POI) | 7 | 10 | 적당히 큼, 줌 아웃 시도 식별 가능 |
| 2,000+ 마커 (촘촘한 데이터) | 5 | 8 | 너무 키우면 도시 단위 줌에서 떡칠 |
| < 100 마커 (랜드마크) | 9~12 | 14 | 시각적 강조 |

## 검증

```bash
# circleMarker radius 4 이하 검출
grep -rn "circleMarker" src/components/ -A 5 | grep -E "radius:\s*[0-4],?"
# 0건이어야 함
```

수동 점검:
- 모바일 chrome devtools 360x640 viewport 에서 손가락 (40x40 박스) 위에 마커가 들어오는지
- desktop 1280x720 에서 빠르게 마우스 오버 시 hover state 활성

## 회피해야 할 잘못된 fix

- ❌ radius 20+ 로 무차별 키움 — 줌 아웃 시 도시가 떡칠
- ❌ 보이지 않는 큰 hit-box marker 를 별도로 위에 깔기 — 메모리/렌더 비용 2배 + tooltip 중복
- ❌ pointer-events 만 늘리고 radius 그대로 — 시각적으로 안 보이는 영역이 클릭됨, UX 혼란

## 관련 skill

- `leaflet-zindex-isolation` — Leaflet 의 다른 stacking 이슈
