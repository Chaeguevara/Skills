---
name: external-content-citation-policy
description: When the user shares an external URL as a data source ("이 사이트 정보로 만들어", "여기있는 데이터 빼올수 있나", "참조해서 만들어"), do not copy text verbatim. Use only neutral facts (addresses, dates, hours, names) and require an officialUrl link to the source page on every derived record. Applies to government portals, religious institutions, business directories, archives, etc.
disable-model-invocation: false
---

# 외부 출처 콘텐츠 인용 정책

한국 중·소형 기관 사이트 (정부 포털, 종교기관, 협회) 의 텍스트는 저작권 명시가 약해도 보호받음. 직접 복사 = 법적 노출 + 저질 파생 콘텐츠. 사용자가 명시하기도 함: **"데이터를 훔칠수는 없으니, 출처와 링크를 그쪽으로 걸어서"**.

## Trigger

- 사용자가 URL 공유 + **"이 정보로 만들어"** / **"참조해서"** / **"여기있는 데이터로"** / **"이거 보고 만들어"**
- 도메인이 외부 1차 출처에 의존하는 경우 (예: martyrs.or.kr, aurum.re.kr, data.go.kr)

## Steps

1. **사실만 추출** — 주소·날짜·운영시간·가격·공식 명칭만 사용. 서술 prose, 마케팅 카피, 슬로건 복사 금지.
2. **설명문은 자체 작성** — 2-4 문장 요약을 자기 표현으로. 직접 인용이 꼭 필요하면 따옴표 + 출처 명시.
3. **데이터 모델에 `officialUrl: string` 필드를 non-optional 로 추가** — 모든 record 가 출처 페이지를 가리키게:
   ```ts
   type X = {
     // ...
     officialUrl: string;  // non-optional
     // 변동 정보는 옵션이거나 short hint 만
     hoursHint?: string;   // "Sundays 9 AM" 정도, 정확한 시간은 officialUrl 참조
   };
   ```
   새 도메인 spec 작성 시 이걸 invariant 로 박는다.
4. **UI 에 출처 노출** — 상세 페이지에 "More info / Verify before visit → [official source]" 버튼을 prominent 하게.
5. **이미지** — 출처 사이트 이미지 직접 사용 금지. Wikimedia Commons CC 라이선스 + 크레딧만. hotlink X.
6. **변동 정보 (시간·가격)** — 데이터에 박지 말고 외부 링크만. "Verify before visit" 명시. hint 는 짧게만 (`hoursHint`).

## Expected result

- 모든 derived record 에 non-optional `officialUrl` 존재.
- description 류 텍스트 전부 자체 작성 (원문 문장 일치 0).
- 상세 UI 에 official source 버튼 노출.
- 좋은 사례 (theme-maps):
  - `architecture` 도메인: `Building.wikipediaUrl?` (출처) + 모든 description 자체 작성
  - `pilgrimage` 도메인 (spec only): `HolySite.officialUrl: string` non-optional, 미사 시간은 짧은 hint + 정확한 건 외부 링크

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| 원문 문장 그대로 들어감 | 서술 prose 복사 | 사실만 남기고 자체 요약 (Steps 2) |
| record 에 출처 링크 없음 | `officialUrl` 옵셔널/누락 | non-optional 로 모델 수정 |
| 시간·가격이 stale | 변동 정보를 데이터에 박음 | 제거 후 "Verify before visit" + 외부 링크 |
| robots.txt / ToS 로 스크래핑 금지 | 금지 신호 무시 | 더 강한 금지 신호 — 빌드타임 fetch 도 금지 |
| 이미지 hotlink / 무단 사용 | 출처 이미지 직접 사용 | Wikimedia Commons CC + 크레딧으로만 |

## Don't

- 외부 DB 통째 스크랩 — 예: aurum.re.kr 의 building DB 통째 스크랩 (시도 안 함 — 수동 큐레이션 v1.5 유지)
- 위키류 본문 그대로 가져오기 — 예: namu.wiki 본문을 한국어로 그대로 (시도 안 함)
- 모바일 앱 데이터 추출 (martyrs.or.kr 의 "Seoul Pilgrimage Route" 등) 시도 금지

## Notes

- 정부 출처 (data.go.kr 등) 는 라이선스 명시 — 보통 KOGL 1형. 사용 가능하지만 출처 라이선스 표기 필요.
