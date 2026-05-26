---
name: git-commit-message-quality
description: git commit message 를 쓸 때 — 사용자가 "commit / 커밋해 / 커밋 만들어 / create a commit" 등을 요청하거나 agent 가 자율적으로 변경을 commit 하려 할 때 *반드시* 적용. 핵심은 Tim Pope 의 7-rule (subject 50자 imperative + body 72자 wrap + why-not-what) + atomic commits + trailers. Conventional Commits (feat:/fix: 접두) 는 *해당 repo 의 git log 가 이미 그 패턴일 때만* 따라감 — 아니면 자연어 subject. 트리거 — `git commit` 호출 직전 (또는 commit message 작성 자체), claude 가 PR 본문 / 커밋 후 push 요청 받았을 때, 사용자가 "이 변경 commit 해줘" 같은 표현.
---

# Git commit message — 좋은 메시지 7-rule + 적용 절차

## 적용 시점

**Claude 가 `git commit` 호출 직전에 *매번* 이 skill 의 checklist 를 통과시킨다.** Subject 한 줄 짧게 쓰고 끝내려 하지 말 것.

## The 7 Rules (Tim Pope / cbeams)

> If applied, this commit will _________
> ← subject line 이 이 빈칸을 grammatically 채워야 한다.

1. **Subject 와 body 를 빈 줄로 분리.**
2. **Subject 는 50자 이내** (절대 상한 72자 — GitHub 가 그 이후 ellipsis).
3. **Subject 첫 글자 대문자** (Conventional Commits 따를 때만 소문자).
4. **Subject 끝에 마침표 X.**
5. **Imperative mood** — "Add" / "Fix" / "Refactor", *not* "Added" / "Adding" / "Fixed". Git 자체가 자동 생성하는 메시지 ("Merge branch ...") 가 imperative — 그것과 일관성.
6. **Body 는 72자 wrap** — Vim / mail client 등 line wrap 안 되는 환경 배려.
7. **Body 는 WHY + WHAT, 절대 HOW 안 씀** — diff 가 HOW 다 보여줌. *왜* 이 변경이 필요했는지 + *무엇* 을 한 줄 요약 (subject 보다 자세히). 가능하면 사용자 인용 / incident reference / 대안 reject 이유.

### 좋은 subject 예시

```
Fix watchOS complication opaque-type compile error    ✓ imperative, 50자 이내
Add macOS Open at Login toggle in Settings            ✓
Revert "Bidirectional Island ↔ Engine ↔ in-app sync"  ✓
```

### 나쁜 subject 예시

```
Added some fixes for the widget.                      ✗ 과거형 + 마침표 + 모호함
fixing crash                                          ✗ 소문자 + -ing
WIP                                                   ✗ 무의미
Update SettingsView.swift                             ✗ HOW (파일명) 만 + WHAT 모름
```

## Atomic commits

**한 commit = 한 logical change.** 빌드 fix + 새 기능 + doc 한 묶음 = 나쁜 commit. 셋으로 쪼개기. 단, *같은 줄기의 작은 후속 변경* 들은 묶어도 OK (e.g. 새 기능 + 그 기능의 doc + 그 기능 관련 trivial cleanup).

작업 중 변경이 여러 줄기로 갈라지면 `git add -p` 또는 `git stash --keep-index` 로 분리.

## Body 구조 권장

```
<subject 50자>
<빈 줄>
<문제 / 동기 — 사용자 인용 가능>
<해결 접근 + 대안 reject 이유>
<주의할 trade-off (있으면)>
<[R-NNN-anchor] / Closes #123 등 reference (해당 프로젝트 컨벤션)>
<빈 줄>
<trailers — Co-Authored-By, Signed-off-by 등>
```

bullet list 보다 *문장형 단락* 이 보통 더 잘 읽힘 (특히 한국어). bullet 은 정말 평행한 항목 3+ 개일 때만.

## Conventional Commits 적용 여부

`<type>[scope]: <description>` 형식 (`feat: ...`, `fix: ...`, `docs: ...`).

**적용하는 케이스:**
- repo 의 `git log` 가 이미 그 패턴 (3 commits 이상 일관)
- `commitlint` / semantic-release / changelog 자동화가 wired
- 팀 컨벤션으로 명시되어 있음

**안 하는 케이스:**
- repo 의 기존 commits 가 자연어 subject (Tim Pope 스타일)
- 개인 프로젝트 + 자동화 없음

**판단법:** commit 직전에 `git log --oneline -10` 한 번 보고 패턴 추론. 첫 commit 이거나 1-2개라 모호하면 자연어 default.

## 적용 절차 (commit 직전 매번)

1. **`git log --oneline -10`** — 이 repo 의 subject 스타일 (자연어 vs conventional, 평균 길이, 한국어/영어, trailer 패턴) 파악.
2. **`git status` + `git diff --stat`** — 변경이 atomic 인가? 여러 줄기면 분리 제안.
3. **subject 한 줄 작성** — imperative + 50자 이내 + 위 7-rule. "If applied, this commit will __" 빈칸 채우는지 verify.
4. **body 작성** — WHY 강조. user 가 명시한 이유 / 인용 / [R-NNN] / Closes 포함. 72자 wrap.
5. **trailer** — repo 가 `Co-Authored-By: Claude...` 를 매번 쓰면 같이. `Closes #N` 같은 issue link 있으면.
6. **HEREDOC 으로 commit** — multi-line subject/body 정확히 보존:
   ```bash
   git commit -m "$(cat <<'EOF'
   Subject line under 50 chars

   Body paragraph explaining why this change. Wraps at 72 columns.

   Co-Authored-By: ...
   EOF
   )"
   ```

## 안티 패턴

- **"Fix bug" / "Update code" / "WIP"** — 정보 0. 의미 있는 subject 없으면 commit 안 하는 게 맞음.
- **subject 끝에 "(WIP)" / "[in progress]"** — atomic 원칙 위반. 분리하거나 안 commit.
- **변경된 파일 나열을 subject 로** ("Update X.swift, Y.swift") — 변경 *목적* 0.
- **body 에 diff 다시 풀어쓰기** — HOW 반복. 사용자가 diff 를 읽으면 됨.
- **subject 끝에 마침표** — convention.
- **multiple commits 의 변경을 amend 로 압축** — atomic 깨짐. 따로따로 두면 됨.

## 한국어 subject

영문 commit log 가 dominant 면 영어 subject. 한국어 repo (사용자 개인 프로젝트, 팀 모두 한국어) 면 한국어 subject OK. 단 mixed 면 *덜* 일관 — 한 쪽으로 통일.

한국어 imperative: "추가", "수정", "리팩터" 등 명사형 또는 "추가하다" 형. "추가했다" (과거형) 안 씀. "Fix" 처럼 짧은 동사 한국어 등가가 어색하면 명사형이 자연스러움.

## 예시 — 이 프로젝트 (Cadence) 스타일

```
Watch sync symmetry + macOS Open at Login + verify sweep

- WatchConnectivityBridge.apply: phase 같지만 local paused / remote
  running 인 시나리오에서 resume 안 되던 문제 fix. Pause 방향과 대칭.
  [R-064-watch-bridge-pause-resume-symmetry]

- Settings: macOS-only "Open at Login" 토글. SMAppService.mainApp
  (macOS 13+) 백엔드, entitlement 변경 불필요.
  [R-065-open-at-login-smappservice]

- verify.sh spot-check: 새 파일 (ColorHex / FolderSyncCoordinator /
  CrazyReminderAlert) 가 explicit list 에서 빠져 false-positive
  내던 거 보강.

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>
```

특징:
- Subject 영문, imperative ("Watch sync symmetry" — 명사구), 끝 마침표 X
- Body 한국어, 72자 wrap, WHY (사용자 컴플레인 paraphrase + 대안 정보)
- [R-NNN] anchor reference (이 프로젝트 컨벤션)
- Co-Authored-By trailer

## 출처

- [How to Write a Git Commit Message — cbeams](https://cbea.ms/git-commit/) (Tim Pope 7-rule canonical)
- [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/)
- [Tim Pope: A Note About Git Commit Messages](http://tbaggery.com/2008/04/19/a-note-about-git-commit-messages.html)
