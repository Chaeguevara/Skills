---
name: design-policy
description: Frontend design / UX policy hub — 프론트엔드 디자인·UX 정책 네 영역을 증상별로 구분해 맞는 reference shard 로 라우팅한다. (1) design tokens → Tailwind — CSS custom property design tokens 가 `:root` 에 있는데 컴포넌트는 여전히 raw `bg-rose-500` / `border-zinc-200` / `shadow-sm` 를 씀, 토큰을 `@theme inline` 으로 utility 클래스로 노출해 `bg-theme-500` 류 token class 로 bridge → tailwind-v4-theme-bridge. (2) mobile header IA — 헤더가 모바일에서 crowded ("왜 모바일이 무겁지?", 헤더 200px 초과, primary task 가 fold 아래로 밀림), 헤더엔 primary task 만 두고 meta chips / breadcrumb / filter 는 below the fold 보조 strip 으로 → mobile-header-info-architecture. (3) click-to-compare UX — 아이템 하나 클릭하면 나머지 전부와 "이거랑 얼마나 비슷?" 비교 ("more like this" / "이 시설과 비슷한 다른 시설"), multi-select 강요 없이 single-vector cosine similarity 정렬 + ≈XX% 배지 → click-anchor-similarity. (4) design-feedback checkpoint — 사용자가 UI/UX 변경을 제안하며 의견을 물을 때 ("어때?", "어떻게 생각해?", "너의 생각을 먼저") 즉시 구현 금지, 의견·우려·대안 1-2개 FIRST 제시 후 동의 신호 받고 구현 → design-feedback-checkpoint. 트리거 — `@theme inline`, design token, `bg-rose-500`, `shadow-soft`, 모바일 헤더 crowded, meta chips, below the fold, cosine similarity, "more like this", "이 시설과 비슷한", ≈XX% 배지, "어때?", "너의 생각을 먼저".
argument-hint: [design question or component]
allowed-tools: Read, Glob, Grep, Bash, Edit
---

# design-policy — frontend design / UX policy hub

프론트엔드 디자인·UX 정책 네 영역 (design tokens→Tailwind / mobile header IA / click-to-compare UX / design-feedback checkpoint) 을 증상별로 구분해 맞는 reference shard 로 라우팅한다.

## Trigger

다음 중 하나라도 매치하면 적용 (EN + KO):

- **design tokens → Tailwind** — design token 이 CSS custom property (`:root` 의 `--theme-500` 류) 로 존재하는데 컴포넌트는 여전히 raw Tailwind utility (`bg-rose-500`, `border-zinc-200`, `shadow-sm`) 를 씀. 토큰을 `@theme inline` 으로 노출해 `bg-theme-500` / `shadow-soft-1` 같은 token class 로 bridge 하고 싶을 때.
- **mobile header IA** — 헤더가 데스크탑은 멀쩡한데 모바일에서 crowded. "왜 모바일이 무겁지?", collapsed 헤더 200px 초과, primary task 가 fold 아래로 밀림, meta chips / breadcrumb / filter 를 헤더에 추가하려 할 때, Lighthouse mobile above-the-fold layout shift.
- **click-to-compare UX** — 아이템 하나 클릭 → 나머지 전부와 "이거랑 얼마나 비슷?" ("more like this" / "이 시설과 비슷한 다른 시설"). multi-select / 3-pick 강요 없이 single-vector cosine similarity 정렬 + ≈XX% 배지 + 앵커에 "기준" 배지.
- **design-feedback checkpoint** — 사용자가 UI/UX 변경을 제안하며 의견을 물음 ("어때?", "어떻게 생각해?", "너의 생각을 먼저"). 즉시 구현하지 말고 의견·trade-off·대안 1-2개 FIRST 제시, 동의 신호 받은 뒤 구현.

## Route

| Situation (discriminator) | Policy / pattern | Shard |
|---|---|---|
| design token 이 CSS var 로 있는데 컴포넌트는 raw `bg-rose-500` / `border-zinc-200` / `shadow-sm`. 토큰을 utility 로 노출하고 싶음 | `@theme inline` 블록으로 `--color-*` / `--shadow-*` / `--font-*` 노출 → `bg-theme-500` 류 token class. 점진 migration | `references/tailwind-v4-theme-bridge.md` |
| 헤더가 모바일에서 crowded ("왜 모바일이 무겁지?", 200px 초과, primary task 가 fold 아래). meta chips 추가 중 | 헤더엔 headline + primary action 만, meta chips / breadcrumb / filter / sort 는 below-the-fold 보조 strip 으로 (`hidden md:contents`) | `references/mobile-header-info-architecture.md` |
| 아이템 클릭 → 나머지와 "더 비슷한 것" 비교 ("more like this" / "이 시설과 비슷한"). multi-select 강요 X | build-time feature vector + single-vector cosine similarity 정렬, 앵커 상단 고정 + ≈XX% 배지 (assets/example-implementation.ts) | `references/click-anchor-similarity.md` |
| 사용자가 UI/UX 변경 제안 + 의견 요청 ("어때?", "어떻게 생각해?", "너의 생각을 먼저") | 즉시 구현 금지 — 의견·trade-off·대안 1-2개 FIRST 제시, 동의 신호 받은 뒤 구현. 200단어 이내 bullet | `references/design-feedback-checkpoint.md` |

## Notes

- 네 shard 는 서로 독립 — discriminator (token vs 헤더 crowded vs click-compare vs 의견 요청) 로 바로 라우팅한다.
- `click-anchor-similarity` 는 `assets/example-implementation.ts` (cosineSimilarity / vectorMean / rankBySimilarity / autoWeights) 를 `lib/recommendation.ts` 로 복사해 import 한다 — 이 skill 의 유일한 번들 스크립트.
- `tailwind-v4-theme-bridge` (token system) 와 `click-anchor-similarity` (배지 색을 token 으로) 는 자연히 연쇄 가능 — 배지 색 tier 를 token class 로 두면 일관됨.
- `design-feedback-checkpoint` 는 process gate — 다른 세 shard 를 실제 구현하기 *전에* 사용자가 의견을 물었다면 먼저 통과해야 한다.
- 4 shards: `references/tailwind-v4-theme-bridge.md`, `references/mobile-header-info-architecture.md`, `references/click-anchor-similarity.md`, `references/design-feedback-checkpoint.md`. 각 shard 는 self-contained — 해당 영역의 trigger + steps + code + failure table + don't + notes 전체를 담는다.
