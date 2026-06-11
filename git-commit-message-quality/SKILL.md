---
name: git-commit-message-quality
description: git commit message 를 쓸 때 — 사용자가 "commit / 커밋해 / 커밋 만들어 / create a commit" 등을 요청하거나 agent 가 자율적으로 변경을 commit 하려 할 때 *반드시* 적용. 핵심은 Tim Pope 의 7-rule (subject 50자 imperative + body 72자 wrap + why-not-what) + atomic commits + trailers. Conventional Commits (feat:/fix: 접두) 는 *해당 repo 의 git log 가 이미 그 패턴일 때만* 따라감 — 아니면 자연어 subject. 트리거 — `git commit` 호출 직전 (또는 commit message 작성 자체), claude 가 PR 본문 / 커밋 후 push 요청 받았을 때, 사용자가 "이 변경 commit 해줘" 같은 표현.
---

# Git commit message — 좋은 메시지 7-rule + 적용 절차

## Trigger

- `git commit` 호출 직전 — **매번**, 예외 없음. Subject 한 줄 짧게 쓰고 끝내려 하지 말 것.
- 사용자가 "commit / 커밋해 / 커밋 만들어 / create a commit / 이 변경 commit 해줘" 표현
- agent 가 자율적으로 변경을 commit 하려 할 때
- PR 본문 작성 / 커밋 후 push 요청 받았을 때

## Steps

1. **`git log --oneline -10`** — 이 repo 의 subject 스타일 (자연어 vs conventional, 평균 길이, 한국어/영어, trailer 패턴) 파악.
   - Conventional Commits (`<type>[scope]: <description>`, 예: `feat: ...`, `fix: ...`, `docs: ...`) 적용하는 케이스: ① git log 가 이미 그 패턴 (3 commits 이상 일관), ② `commitlint` / semantic-release / changelog 자동화가 wired, ③ 팀 컨벤션으로 명시.
   - 안 하는 케이스: 기존 commits 가 자연어 subject (Tim Pope 스타일), 개인 프로젝트 + 자동화 없음.
   - 첫 commit 이거나 1-2개라 모호하면 → 자연어 default.
   - 언어: 영문 commit log 가 dominant 면 영어 subject. 한국어 repo (사용자 개인 프로젝트, 팀 모두 한국어) 면 한국어 subject OK. mixed 면 *덜* 일관 — 한 쪽으로 통일.
2. **`git status` + `git diff --stat`** — 변경이 atomic 인가? **한 commit = 한 logical change.** 빌드 fix + 새 기능 + doc 한 묶음 = 나쁜 commit → 셋으로 쪼개기 제안. 단 *같은 줄기의 작은 후속 변경* 은 묶어도 OK (e.g. 새 기능 + 그 기능의 doc + 그 기능 관련 trivial cleanup). 여러 줄기면 `git add -p` 또는 `git stash --keep-index` 로 분리.
3. **Subject 한 줄 작성** — 7 Rules (Tim Pope / cbeams) 전부 적용:
   1. Subject 와 body 를 빈 줄로 분리.
   2. Subject 는 50자 이내 (절대 상한 72자 — GitHub 가 그 이후 ellipsis).
   3. Subject 첫 글자 대문자 (Conventional Commits 따를 때만 소문자).
   4. Subject 끝에 마침표 X.
   5. Imperative mood — "Add" / "Fix" / "Refactor", *not* "Added" / "Adding" / "Fixed". Git 자체가 자동 생성하는 메시지 ("Merge branch ...") 가 imperative — 그것과 일관성.
   6. Body 는 72자 wrap — Vim / mail client 등 line wrap 안 되는 환경 배려.
   7. Body 는 WHY + WHAT, 절대 HOW 안 씀 — diff 가 HOW 다 보여줌. *왜* 이 변경이 필요했는지 + *무엇* 을 한 줄 요약 (subject 보다 자세히). 가능하면 사용자 인용 / incident reference / 대안 reject 이유.

   Verify: "If applied, this commit will _________" — subject 가 이 빈칸을 grammatically 채우는가.

   한국어 subject 일 때 imperative: "추가", "수정", "리팩터" 등 명사형 또는 "추가하다" 형. "추가했다" (과거형) 안 씀. "Fix" 처럼 짧은 동사 한국어 등가가 어색하면 명사형이 자연스러움.
4. **Body 작성** — WHY 강조. user 가 명시한 이유 / 인용 / [R-NNN] / Closes 포함. 72자 wrap. 권장 구조:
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
5. **Trailer** — repo 가 `Co-Authored-By: Claude...` 를 매번 쓰면 같이. `Closes #N` 같은 issue link 있으면 포함.
6. **HEREDOC 으로 commit** — multi-line subject/body 정확히 보존:
   ```bash
   git commit -m "$(cat <<'EOF'
   Subject line under 50 chars

   Body paragraph explaining why this change. Wraps at 72 columns.

   Co-Authored-By: ...
   EOF
   )"
   ```

## Expected result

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

### 전체 예시 — 이 프로젝트 (Cadence) 스타일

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

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| subject 가 "Fix bug" / "Update code" / "WIP" | 정보 0 | 의미 있는 subject 없으면 commit 안 하는 게 맞음 |
| subject 끝에 "(WIP)" / "[in progress]" | atomic 원칙 위반 | 분리하거나 안 commit |
| subject 가 파일 나열 ("Update X.swift, Y.swift") | 변경 *목적* 0 | 목적을 imperative 로 다시 작성 |
| body 가 diff 풀어쓰기 | HOW 반복 | WHY + WHAT 으로 — 사용자가 diff 를 읽으면 됨 |
| subject 끝 마침표 | rule 4 위반 | 마침표 제거 (convention) |
| multiple commits 변경을 amend 로 압축 | atomic 깨짐 | 따로따로 두면 됨 |
| multi-line 메시지가 깨져 들어감 | `-m` 에 직접 개행 | HEREDOC 패턴 사용 (Steps 6) |

## Don't

- Subject 한 줄 짧게 쓰고 body 생략 (trivial 아닌 변경에)
- repo log 확인 없이 `feat:`/`fix:` 접두 적용 — 자연어 repo 면 자연어로
- 과거형 ("Added", "Fixed", "추가했다") / "-ing" 형 ("fixing")
- 빌드 fix + 새 기능 + doc 을 한 commit 에
- 한국어/영어 mixed subject 로 일관성 깨기

## Notes

출처:
- [How to Write a Git Commit Message — cbeams](https://cbea.ms/git-commit/) (Tim Pope 7-rule canonical)
- [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/)
- [Tim Pope: A Note About Git Commit Messages](http://tbaggery.com/2008/04/19/a-note-about-git-commit-messages.html)
