---
name: docs-toc-shards-style
description: 긴 SPEC.md / README.md / PLAN.md 같은 프로젝트 루트 문서를 한 파일에 다 쑤셔넣지 말고, 잘 짜여진 글처럼 작은 단위로 쪼개고 (각 shard 2–5KB), 루트 문서는 얇은 TOC + 1~2줄 요약 + 링크만 두는 패턴. 트리거 — 사용자가 "SPEC 너무 길다", "TOC 만들어", "잘게 쪼개서 관리해", "LLM이 빠르게 찾아갈 수 있게", "attention mechanism 처음/끝만 본다", "글을 잘 짜인 책처럼 구조화" 같은 말을 할 때, 또는 SPEC/README/PLAN/ARCHITECTURE 같은 루트 문서가 200줄/15KB 이상으로 자라고 LLM 컨텍스트에 자꾸 들어가는 게 보일 때. 핵심 — 루트는 인덱스, 살은 shard 에, shard 끼리는 [[wiki-link]] 로 상호참조, attention 머케니즘 한계 (앞/뒤만 잘 봄) 를 *반대로* 이용해 각 shard 가 그 자체로 짧고 self-contained 하도록.
---

# TOC + shards 로 프로젝트 문서 관리하기

## 왜

LLM (자기 자신 포함) 의 attention 머케니즘은 긴 문서의 처음과 끝은 잘 보지만 중간 70~80% 는 자주 빠뜨린다. 또 "SPEC 보고 싶다" 한 마디에 200줄 문서 전체가 컨텍스트에 로드되면 토큰 낭비.

**해결책** — 잘 쓰인 책 / 잘 만든 위키 처럼:
- 루트 문서 (`SPEC.md`, `README.md`, `PLAN.md`) 는 **얇은 TOC + 1~2줄 요약 + 링크만**.
- 살(detail)은 `docs/` 아래 작은 shard 로. 한 shard = 한 주제, 2~5KB.
- shard 끼리는 `[[wiki-link]]` 로 상호참조. 잘 못 들어와도 옆 shard 로 hop 가능.
- 결과: "내가 알고 싶은 거 한 shard 만 읽으면 끝." LLM 도 사람도 토큰 효율 ↑.

## 트리거

- 사용자가 "SPEC 너무 길어졌다", "TOC 만들자", "잘게 쪼개라", "글을 잘 짜인 책 보듯이" 같은 말
- 사용자가 "attention 머케니즘 처음/끝만 잘 본다" 식으로 명시적으로 언급
- 루트 문서 (`SPEC.md` / `README.md` / `PLAN.md` / `ARCHITECTURE.md`) 가 200줄 / 15KB 이상으로 자란 게 보임
- LLM 이 매번 SPEC 전체를 다시 로드하는 패턴이 보임

## 핵심 패턴

### 1. 디렉토리 레이아웃

```
project/
├── SPEC.md              ← 얇은 TOC. ~50줄, < 3KB. 살 없음.
├── README.md            ← 빌드/실행만. 살은 docs/build/* 로.
├── PLAN.md              ← 현재 P0/P1 한눈에 보이는 list. 자세한 건 docs/plan/* 로.
└── docs/
    ├── overview.md              ← 한 줄 요약 + 큰 그림. 2KB.
    ├── architecture/
    │   ├── modules.md           ← Packages / App / Resources 트리 + 각 모듈 한 줄
    │   ├── engine.md            ← TimerEngine 디자인 결정 + 시간 기반인 이유
    │   ├── storage.md           ← PhaseLogStore protocol + SwiftData layer
    │   └── crazy-mode.md        ← Crazy 도메인 모델 + single-active invariant
    ├── features/
    │   ├── timer-engine.md
    │   ├── crazy-mode.md
    │   ├── stats.md
    │   ├── notifications.md
    │   └── widgets.md
    ├── platforms/
    │   ├── ios.md
    │   ├── macos.md
    │   └── watchos.md
    ├── decisions/               ← ADR-style. 한 결정 = 한 파일.
    │   ├── time-based-engine.md
    │   ├── windowgroup-not-window.md
    │   └── menubarextra-no-timelineview.md
    ├── feedback-log.md          ← 사용자 피드백 반영 history
    └── plan/
        ├── p0-now.md
        ├── p1-this-week.md
        ├── p2-this-month.md
        └── p3-release.md
```

각 shard 는 다음 4가지 갖춰야:
1. `# 제목` — 한 줄
2. **한 줄 요약** — 굵게, "이 문서 한 줄로"
3. 본문 (1~3 섹션, 짧게)
4. **관련:** `[[other-shard]]` `[[another-shard]]` 링크 줄

### 2. 루트 SPEC.md 템플릿 (얇은 TOC)

```markdown
# Cadence — 명세 TOC

> 본 문서는 인덱스. 살은 `docs/` 아래 shard 에 있다.
> 한 shard = 한 주제, 2~5KB. 필요한 곳만 골라 읽기.

## 한 줄
20·8·2 사이클 + Crazy Mode. iOS / macOS / watchOS 네이티브.

## 핵심 개념
- [[docs/overview]] — 큰 그림, 누구를 위한 앱인가
- [[docs/architecture/modules]] — 모듈 트리 + 한 줄 설명

## 기능
- [[docs/features/timer-engine]] — 20·8·2 엔진 (시간 기반, 백그라운드 견딤)
- [[docs/features/crazy-mode]] — 자유형 그리드 + single-active invariant
- [[docs/features/stats]] — 통계 + Activity Rings + Achievements
- [[docs/features/notifications]] — 알림 + 사운드 + 햅틱 + macOS 전체화면 alert
- [[docs/features/widgets]] — Live Activity / Home / Control / Complication

## 플랫폼
- [[docs/platforms/ios]] / [[docs/platforms/macos]] / [[docs/platforms/watchos]]

## 디자인 결정 (ADR)
- [[docs/decisions/time-based-engine]]
- [[docs/decisions/windowgroup-not-window]]
- [[docs/decisions/menubarextra-no-timelineview]]
- (전체 목록: [[docs/decisions/INDEX]])

## 작업 / 변경 이력
- [[docs/feedback-log]] — 사용자 피드백 반영 history
- [[PLAN]] — 현재 우선순위
```

이 파일이 **3KB 안쪽**, **50줄 안쪽**으로 유지되는지 매번 확인. 살이 붙기 시작하면 shard 로 옮기고 링크만 남긴다.

### 3. shard 내부 템플릿

```markdown
# Crazy Mode — 자유형 그리드 + single-active invariant

**한 줄:** 사용자 정의 타일, 단일 탭 컨텍스트 스위치, 노트, JSON export. 한 번에 active entry 하나 — engine 이 stale state 로부터 self-heal.

## 도메인
- `CrazyTask` (label + colorHex + symbolName + category + sortOrder)
- `CrazyEntry` (taskId + startedAt/endedAt + note)
- `CrazyStore` protocol + `CrazySessionEngine`

## 핵심 invariant
한 번에 active entry 1개. Engine init + 매 tap + stop 모두에서 store 의 모든 open entries 자동 close.
→ cross-device sync, crash, 옛 빌드 다 견딤.

## UI
- `CrazyTileView` — active 시 타일 위에 MM:SS 라이브 카운터
- `CrazyTaskEditorSheet` — 라벨 + 카테고리 (Sit/Stand/Move) + 8색 + 16 SF Symbol
- `CrazyHomeView` — adaptive LazyVGrid + 활성 풋터

## 카테고리 통합
각 task 는 Sit / Stand / Move 중 하나에 매핑. Timer view 의 Sit 페이즈에서 "Working on …" 픽커로 선택 → 일주/한달 단위 "어디에 얼마나 일했는지" 롤업.

## 관련
- [[docs/decisions/single-active-invariant-reconciliation]]
- [[docs/features/stats]] — Crazy heatmap 통합
- [[docs/architecture/storage]] — SwiftData 매핑
```

각 shard 끝에는 **관련** 줄로 인접 shard 링크. 사용자 / LLM 이 잘못된 shard 에 떨어져도 옆으로 hop 가능.

### 4. CLAUDE.md 에서 이 구조 활성화

```markdown
## Docs

이 프로젝트는 [[docs-toc-shards-style]] 패턴을 따른다.
- SPEC.md / README.md / PLAN.md 는 인덱스만. 살은 `docs/` 아래.
- 문서 읽거나 갱신할 때 — 항상 루트 TOC 보고 → 필요한 shard 만 골라 읽기.
- 새 정보 추가 시 — 기존 shard 가 있으면 거기에. 없으면 새 shard 생성 + 루트 TOC 에 한 줄 추가.
- shard 가 5KB 넘으면 *반드시* 둘로 쪼개고 상호참조.
```

이거 하나면 다음 세션에서 LLM 이 SPEC 전체 로드 안 함.

## 잘못 하면 흔히 나오는 함정

- **shard 가 너무 잘게 쪼개진 경우** — 한 shard 가 100바이트짜리 한 문장. 그러면 hop 비용이 더 비쌈. 최소 1KB, 한 화면 분량은 채울 것.
- **TOC 가 다시 두꺼워진 경우** — 시간 지나면 살이 다시 붙는다. 정기적으로 (한 마이그레이션 / 큰 PR 끝낼 때마다) 루트 다이어트.
- **shard 끼리 링크 없는 경우** — 검색 / hop 안 됨. 모든 shard 끝에 **관련** 줄 강제.
- **이름이 추상적인 경우** (`misc.md`, `notes.md`) — shard 이름은 검색 가능해야 함. 구체적으로.
- **루트 인덱스에 한 줄 요약 없는 경우** — 그러면 LLM 이 어떤 shard 를 열어야 할지 모르고 다 열어보게 됨. 각 링크 옆에 **`— 1~2줄 요약`** 반드시.

## 마이그레이션 절차 (기존 큰 SPEC.md → TOC + shards)

1. `docs/` 디렉토리 만들기.
2. 기존 SPEC.md 의 섹션 (`##` 단위) 마다 → 같은 이름의 shard 파일로 떼어내기.
3. 각 shard 머리에 **한 줄** 요약 추가. 꼬리에 **관련** 줄 추가.
4. SPEC.md 를 비우고, 위 "루트 SPEC.md 템플릿" 형태로 다시 채움.
5. README.md / PLAN.md 도 동일하게.
6. CLAUDE.md 에 위 "## Docs" 블록 추가.
7. 한 줄 commit — "docs: split SPEC/README/PLAN into TOC + shards"

## 사용자 의도

이 패턴은 사용자 본인 (Heejin) 이 *반복적으로* 요청한 것:
> "READme.md SPEC.md 등은 20K가 최대이지만, 마치 잘 짜여진 글을 보듯이 각각을 최대한 잘게 쪼개서 관리하고, 상호참조가 되도록 만들어. ... attention 머케니즘이 가장 처음과 끝만 보기 떄문에 이런것들을 바잊하게 최대한 짧고 조각내서"

즉 단순 "TOC 추가" 가 아니라 **attention 한계를 의식한 능동적 토큰 절약 + 문서 가독성** 의 의도.
