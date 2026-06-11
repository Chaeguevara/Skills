---
name: xcstrings-python-batch-edit
description: Xcode `.xcstrings` (Localizable.xcstrings 등) 파일에 entry 여러 개를 Python json 으로 batch 추가할 때 두 가지 함정. (1) Xcode 의 key:value separator 는 `" : "` (콜론 앞에 space) 인데 Python `json.dumps` 의 default 는 `": "` 라서 entry 한두 개 추가했는데 git diff 가 수천 줄 churn 으로 나옴. (2) `sorted()` 로 키 정렬 다시 매기면 Xcode 의 기본 sort order (apparently 단순 lexicographic 이 아닌 insertion-mix) 와 안 맞아서 전체 reorder 로 또 churn. 트리거 — iOS/macOS/watchOS/tvOS/visionOS 프로젝트에 신규 localized string 여러 개 한꺼번에 자동 등록, xcstrings 마이그레이션 스크립트, "한꺼번에 20개 KO 번역 추가해줘" 같은 작업. 한 줄 fix — `json.dumps(data, indent=2, ensure_ascii=False, separators=(',', ' : '))` 로 separator 명시 + 기존 키 순서는 *건드리지 말고* 새 entry 만 append. Xcode 가 다음 저장 때 자동 normalize.
---

# xcstrings batch edit — formatting + ordering 함정

## Trigger

- "한꺼번에 20개 KO 번역 추가해줘" 류 — `.xcstrings` (Localizable.xcstrings 등) 에 localized string 여러 개를 Python 으로 batch 추가 / 마이그레이션 스크립트 작성.
- 이미 batch edit 했는데 `git diff --stat` 이 수천 줄 churn:
  ```
  $ git diff --stat Resources/Localizable.xcstrings
  Resources/Localizable.xcstrings | 4694 +++++++++++++++++++++------------------
   1 file changed, 2519 insertions(+), 2175 deletions(-)
  ```
  (22개 추가했는데 4694 lines 변경. Code review 불가능.)
- 적용 기준: 변경할 string ≥ 20 이면 이 스킬 패턴. ≤ 5 이면 Python 우회 없이 Edit tool 로 직접 .xcstrings 편집이 더 안전.

## Steps

1. 다음 스크립트 패턴 그대로 사용 — 기존 키는 *건드리지 않고* 새 entry 만 append (순서는 Python 3.7+ dict insertion order 로 자연 유지):
   ```python
   import json
   data = json.loads(open("Localizable.xcstrings").read())

   # 새 entry 추가 — 기존 키는 *건드리지 않음*. 순서는 dict insertion order
   # 로 자연스럽게 유지됨 (Python 3.7+).
   for key, ko in entries.items():
       if key in data["strings"]:
           continue
       data["strings"][key] = {
           "localizations": {
               "en": {"stringUnit": {"state": "translated", "value": key}},
               "ko": {"stringUnit": {"state": "translated", "value": ko}}
           }
       }

   # separator 명시 — Xcode convention 의 `" : "` 매칭.
   text = json.dumps(data, indent=2, ensure_ascii=False, separators=(',', ' : '))
   open("Localizable.xcstrings", "w").write(text + "\n")
   ```
2. dumps 옵션 세 개 전부 확인 (하나라도 빠지면 Failure table 행 발생):
   ```python
   json.dumps(
       data,
       indent=2,                       # Xcode 도 indent 2 spaces.
       ensure_ascii=False,             # 한국어 `"한글"` 그대로 (escape 안 함).
       separators=(',', ' : ')         # Xcode convention.
   )
   ```
3. 수동 추가 entry 의 `state` 는 `"translated"` 로 마크 (step 1 코드가 이미 그렇게 함). `"new"` 는 Xcode 가 build extraction 으로 자동 추가한 string (아직 번역 안 됨) 용.
4. 코드 (`String(localized: "X")` / `LocalizedStringKey("X")`) 에 *등장하지 않는* 키를 등록하는 경우에만 entry 에 `"extractionState" : "manual"` 추가:
   ```json
   "My Manual String" : {
     "extractionState" : "manual",
     "localizations" : { ... }
   }
   ```
   `"manual"` 마크가 있으면 Xcode 가 "이 키는 source code 에 없는데 의도적으로 둔 거구나" 인식. 안 붙이면 stale 로 의심 받을 수 있음. 코드에 등장하는 키는 mark 필요 없음 — Xcode 가 extract 함.
5. 검증 — JSON 유효성:
   ```bash
   python3 -c "import json; json.loads(open('Resources/Localizable.xcstrings').read()); print('valid')"
   ```
   `valid` 출력 확인. 진짜 확인은 Xcode build — string parsing 에러는 빌드 시 보임.

## Expected result

22개 entry 기준 diff:
```
$ git diff --stat
Resources/Localizable.xcstrings | 370 ++++++++++++++++++++++++++++++++++++++--
 1 file changed, 357 insertions(+), 13 deletions(-)
```
22개 × 17줄 ≈ 357 insertions. 13 deletions 는 빈 entry (`{}` ↔ `{\n\n}`) 같은 microscopic normalization. Review 가능한 diff 이면 성공; 기존 라인 대량 변경이 보이면 실패.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| diff 수천 줄, 모든 line reformatted | `json.dumps(data, indent=2)` default separator `": "` (콜론 앞 space 없음). Xcode 는 `" : "` (콜론 앞뒤 space) — 예: Xcode `"sourceLanguage" : "en"` vs Python default `"sourceLanguage": "en"` | `separators=(',', ' : ')` 명시 |
| 한국어/중국어/일본어 value 가 `\uXXXX` 로 escape → 또 거대 diff | `ensure_ascii=False` 빠뜨림 | `ensure_ascii=False` 추가 |
| 이번 commit 또는 Xcode 저장 후 다음 commit 에서 전체 reorder churn | `sorted()` 로 키 재정렬. Xcode 의 .xcstrings key ordering 은 *순수 lexicographic 이 아님* — 특수 문자 (`*`, `%`) 와 알파벳 순서가 Unicode codepoint 와 살짝 다름 (Xcode 자체 collation 적용 추정). Xcode 가 다음에 열어 저장할 때 자기 순서로 재배치 | 정렬 코드 삭제, append-only 유지 |
| Xcode 가 manual 추가 키를 stale 로 의심 | 코드에 없는 키인데 `extractionState: "manual"` 안 붙임 | step 4 대로 mark |
| 수동 entry 가 미번역 취급 | `state` 를 `"new"` 로 넣음 | manual 추가는 `"translated"` |

## Don't

- `data["strings"] = dict(sorted(data["strings"].items()))` 로 키 재정렬 금지 (함정 #2 — Failure table 3행).
- `json.dumps(data, indent=2)` 만 쓰고 separators / ensure_ascii 생략 금지 (함정 #1).
- "새 entry 가 파일 끝에 몰려 보기 싫다" 고 수동 정렬하지 말 것. 근거: (1) Xcode 는 .xcstrings 를 직접 열고 저장하면 자기 sort 로 재배치 — 다음 정상 Xcode 사용 사이클에서 자동 정리됨. (2) Git diff 입장에선 *append 만 한* 게 훨씬 review 친화적 — Xcode 의 reorder 는 별도 commit 으로 분리해도 됨. 수동 정렬 안 하는 게 *기능적으로 손해 없음 + diff 만 깨끗*.
- 변경량 ≤ 5 인데 Python 스크립트 쓰지 말 것 — Edit tool 직접 편집이 더 안전.

## Notes

- *Xcode 가 자동 추출* 가능한 string 은 자동 추출 의존 가능 — 코드에 string literal 만 두면 Xcode 가 .xcstrings 에 `state: "new"` 로 추가. 다만 한국어 번역은 어차피 사람이 채워야 함.
- 함정 재현용 안티패턴 (참고):
  ```python
  data["strings"] = dict(sorted(data["strings"].items()))  # ← 함정 #2
  open("Localizable.xcstrings", "w").write(json.dumps(data, indent=2))  # ← 함정 #1
  ```
