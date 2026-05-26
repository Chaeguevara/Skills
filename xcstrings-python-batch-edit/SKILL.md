---
name: xcstrings-python-batch-edit
description: Xcode `.xcstrings` (Localizable.xcstrings 등) 파일에 entry 여러 개를 Python json 으로 batch 추가할 때 두 가지 함정. (1) Xcode 의 key:value separator 는 `" : "` (콜론 앞에 space) 인데 Python `json.dumps` 의 default 는 `": "` 라서 entry 한두 개 추가했는데 git diff 가 수천 줄 churn 으로 나옴. (2) `sorted()` 로 키 정렬 다시 매기면 Xcode 의 기본 sort order (apparently 단순 lexicographic 이 아닌 insertion-mix) 와 안 맞아서 전체 reorder 로 또 churn. 트리거 — iOS/macOS/watchOS/tvOS/visionOS 프로젝트에 신규 localized string 여러 개 한꺼번에 자동 등록, xcstrings 마이그레이션 스크립트, "한꺼번에 20개 KO 번역 추가해줘" 같은 작업. 한 줄 fix — `json.dumps(data, indent=2, ensure_ascii=False, separators=(',', ' : '))` 로 separator 명시 + 기존 키 순서는 *건드리지 말고* 새 entry 만 append. Xcode 가 다음 저장 때 자동 normalize.
---

# xcstrings batch edit — formatting + ordering 함정

## 증상

새 localized strings 22개를 Localizable.xcstrings 에 한꺼번에 추가하려고 Python 으로:

```python
import json
data = json.loads(open("Localizable.xcstrings").read())
for key, ko in entries.items():
    data["strings"][key] = {
        "localizations": {
            "en": {"stringUnit": {"state": "translated", "value": key}},
            "ko": {"stringUnit": {"state": "translated", "value": ko}}
        }
    }
data["strings"] = dict(sorted(data["strings"].items()))  # ← 함정 #2
open("Localizable.xcstrings", "w").write(json.dumps(data, indent=2))  # ← 함정 #1
```

결과:
```
$ git diff --stat Resources/Localizable.xcstrings
Resources/Localizable.xcstrings | 4694 +++++++++++++++++++++------------------
 1 file changed, 2519 insertions(+), 2175 deletions(-)
```

22개 추가했는데 4694 lines 변경. Code review 불가능.

## 진짜 원인

### 함정 #1 — separator 차이

Xcode 가 .xcstrings 저장할 때 쓰는 포맷:
```json
{
  "sourceLanguage" : "en",
  "strings" : {
    "Done" : {
      "localizations" : {
        "en" : {
```

콜론 앞뒤로 space (`" : "`). Python `json.dumps(data, indent=2)` default:
```json
{
  "sourceLanguage": "en",
  "strings": {
    "Done": {
```

콜론 앞에 space 없음 (`": "`). 모든 line 이 reformatted → 거대 churn.

### 함정 #2 — 키 순서

Xcode 의 .xcstrings key ordering 은 *순수 lexicographic 이 아님* — 특수 문자 (`*`, `%`) 와 알파벳 순서가 Unicode codepoint 와 살짝 다름 (Xcode 자체 collation 적용 추정). `sorted()` 로 다시 매기면 Xcode 가 다음에 열어서 저장할 때 또 자기 순서로 재배치 → 다음 commit 에서 또 churn.

## 한 줄 fix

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

결과:
```
$ git diff --stat
Resources/Localizable.xcstrings | 370 ++++++++++++++++++++++++++++++++++++++--
 1 file changed, 357 insertions(+), 13 deletions(-)
```

22개 × 17줄 ≈ 357 insertions. 13 deletions 는 빈 entry (`{}` ↔ `{\n\n}`) 같은 microscopic normalization. Review 가능한 diff.

## 중요 옵션 세 개

```python
json.dumps(
    data,
    indent=2,                       # Xcode 도 indent 2 spaces.
    ensure_ascii=False,             # 한국어 `"한글"` 그대로 (escape 안 함).
    separators=(',', ' : ')         # Xcode convention.
)
```

`ensure_ascii=False` 빼먹으면 한국어 / 중국어 / 일본어 value 가 `\uXXXX` 로 escape 됨 → 또 거대 diff.

## "정렬 안 하면 새 entry 가 파일 끝에 다 몰리는데?"

맞음. 사용자 입장에선 어색해 보일 수 있는데:
- Xcode 는 .xcstrings 를 직접 열고 저장하면 자기 sort 로 재배치함. 다음 정상 Xcode 사용 사이클에서 자동 정리됨.
- Git diff 입장에선 *append 만 한* 게 훨씬 review 친화적. Xcode 의 reorder 는 별도 commit 으로 분리해도 됨.

수동 정렬 안 하는 게 *기능적으로 손해 없음 + diff 만 깨끗*.

## state 필드 의미

```json
{
  "state": "translated"
}
```

```json
{
  "state": "new"          // Xcode 가 새로 발견한 string, 아직 번역 안 됨
}
```

Manual 추가 시 `"translated"` 로 마크. Xcode 가 build extraction 으로 자동 추가하면 `"new"` 로 들어옴.

## extractionState — 자동 vs 수동

```json
"My Manual String" : {
  "extractionState" : "manual",        // 코드에서 추출 안 됐는데 등록함
  "localizations" : { ... }
}
```

`"manual"` 마크가 있으면 Xcode 가 "이 키는 source code 에 없는데 의도적으로 둔 거구나" 인식. 안 붙이면 stale 로 의심 받을 수 있음.

`String(localized: "X")` / `LocalizedStringKey("X")` 로 코드에 등장하는 키는 mark 필요 없음 — Xcode 가 extract 함.

## Verification

추가 후 JSON 유효성 + Xcode 가 다시 열 수 있는지:

```bash
python3 -c "import json; json.loads(open('Resources/Localizable.xcstrings').read()); print('valid')"
```

진짜 확인은 Xcode build — string parsing 에러는 빌드 시 보임.

## 관련 / 회피

- *Xcode 가 자동 추출* 가능한 string 은 자동 추출 의존하기 — 코드에 string literal 만 두면 Xcode 가 .xcstrings 에 `state: "new"` 로 추가. 다만 한국어 번역은 어차피 사람이 채워야 함.
- 변경할 string 양이 작으면 (≤ 5) Edit tool 로 직접 .xcstrings 편집하는 게 더 안전 — Python 우회 없음.
- 변경할 string 양이 크면 (≥ 20) 이 스킬 패턴.
