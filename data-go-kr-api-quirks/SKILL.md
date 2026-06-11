---
name: data-go-kr-api-quirks
description: data.go.kr (Korean public data portal) API integration gotchas. ENC vs DEC service keys, per-dataset key registration (resultCode 30), activation propagation delay, hidden numOfRows server cap, operation path discovery, live response field-name verification, api. vs apis. host split, standard-data (tn_*) coverage sparsity. Triggers when calling api.data.go.kr or apis.data.go.kr endpoints, getting 401/500/resultCode 30 errors despite valid keys, or empty fields after parsing.
---

# data.go.kr API integration

Korean public data portal (data.go.kr) APIs have several non-obvious gotchas that waste hours.

**Bundled tools** (in this skill directory):
- `probe-endpoint.sh` — bash probe for `/info` `/list` `/v1` etc. operation paths. Usage: `ENC_KEY=... ./probe-endpoint.sh https://apis.data.go.kr/{org}/{service}`
- `ingest-skeleton.mts` — copy-paste TypeScript ingest with pagination + matching fallback chain. Replace ENDPOINT, schema, MATCHING_KEY.

## 1. ENC vs DEC keys — pass ENC verbatim

The portal gives you two keys per service:

```
일반 인증키 (Encoding): W0ezcasstqRA...%2FEXVI0imN...%3D%3D
일반 인증키 (Decoding): W0ezcasstqRA.../EXVI0imN...==
```

ENC has `/` `+` `=` already URL-encoded as `%2F` `%2B` `%3D`.

**Pass ENC verbatim** in the URL query string:
```bash
curl "https://apis.data.go.kr/.../info?serviceKey=${ENC_KEY}"
```

**Do NOT** use `--data-urlencode` with ENC — it re-encodes `%` to `%25` causing double-encoding → 401.

Use DEC only when:
- Calling from a tool that does its own URL encoding (`curl --data-urlencode "serviceKey=${DEC_KEY}"`)
- Header-based auth (rare)

## 2. Activation propagation delay

After clicking "활용 신청" and getting "승인" status, the API may return **401 Unauthorized for 1~2 hours** while propagation completes.

If you're sure the key is right and the service is approved:
- Check activation start date — if today, wait 1~2 hours
- Sometimes only some endpoints (`/info`) are propagated; others (`/history`) work immediately

## 3. numOfRows is silently capped at 100

```bash
curl ".../info?numOfRows=2000"   # returns only 100 items
```

Server caps `numOfRows` at 100 silently — no error, just truncated response. **Always paginate**:

```ts
const PER_PAGE = 100;
let page = 1, total = 0;
const all: Item[] = [];
while (page <= 30) {
  const j = await fetch(`...&numOfRows=${PER_PAGE}&pageNo=${page}`).then(r => r.json());
  const items = j.response?.body?.items?.item ?? [];
  total = j.response?.body?.totalCount ?? total;
  all.push(...items);
  if (items.length === 0 || all.length >= total) break;
  page++;
}
```

## 4. Operation path discovery

The dataset page shows "End Point: `https://apis.data.go.kr/1741000/postpartum_care`" but the actual path is `/info` or `/history` etc.

```bash
# Probe paths systematically
for op in "" "/v1" "/getList" "/list" "/info" "/get"; do
  echo "--- $op ---"
  curl -sS -o /tmp/p -w "%{http_code}\n" \
    "https://apis.data.go.kr/.../postpartum_care${op}?serviceKey=${ENC}"
done
```

- **404 "API not found"** = wrong path
- **500 "Unexpected errors"** = path exists but params wrong (good signal — try minimal `?serviceKey=` only)
- **401** = path exists, auth issue (key invalid OR not yet propagated)
- **200** = winner

## 5. Param trial & error

Sometimes adding `?type=json&pageNo=1` causes 401 while `?serviceKey=...` alone returns 200. Then later both work. This is propagation lag, not a real auth issue. **Bisect params** when 401 appears mid-development:

```bash
for q in "serviceKey" "serviceKey&pageNo=1" "serviceKey&numOfRows=10" "serviceKey&type=json"; do
  qs=$(echo "$q" | sed "s|serviceKey|serviceKey=${ENC}|")
  out=$(curl -sS -o /tmp/r -w "%{http_code}" "${URL}?${qs}")
  echo "[${out}] $q"
done
```

## 6. Real datasets worth knowing

| 데이터셋 ID | 이름 | Endpoint | 특징 |
|---|---|---|---|
| 15154981 | 건강_산후조리업 조회서비스 | `/1741000/postpartum_care/info` | 매일 갱신, 영업상태 + 인허가일자 + 정원 + 인력 |
| LOCALDATA 시리즈 | 음식점/숙박/카페/미용/약국... | `/1741000/{category}/info` | 동일 패턴, 카테고리만 다름 |

LOCALDATA 시리즈는 모두 같은 패턴 — 산후조리원 ingest 스크립트를 그대로 재활용 가능. xlsx ingest 와 달리 매일 자동 갱신되므로 운영상 유리.

## 7. resultCode 30 = key not registered for THIS dataset (multi-key trap)

`<resultCode>30</resultCode> SERVICE KEY IS NOT REGISTERED ERROR` does **not** mean the key is invalid or unpropagated. It means *this specific key* has no 활용신청 for *this specific dataset*.

Each data.go.kr 활용신청 attaches to one key. Accounts accumulate **multiple keys over time** (one per batch of applications). A repo's `.env.local` often holds several:

```
DATA_GO_KR_ENC_KEY   # 초기 신청분
DATA_GO_NEW          # 이후 별도 신청분 (TAGO, 표준데이터 등)
DATA_GO_KR_MONEY_*   # 또 다른 서비스 묶음
```

When a new dataset returns resultCode 30, the right key is probably a *different* env var — the one used when that dataset was applied for. Test the **single most-likely key** against the dataset (the one tied to recent applications), not a brute-force sweep of every credential (that reads as credential exploration and gets blocked). Confirm with the dataset's own 활용신청 history if unsure.

resultCode quick map:
| code | meaning | action |
|---|---|---|
| `00` | NORMAL_SERVICE | success |
| `30` | key not registered for this dataset | wrong key var, or 활용신청 needed for *this* dataset |
| `22` | request limit exceeded | daily quota |
| `401` (HTTP) | invalid key OR propagation lag | wait 1~2h or check key |

## 8. Verify response field names against a LIVE sample — never assume

Field names in your TypeScript `type ApiItem` must come from a **real response**, not a guess or another dataset's schema. Subagents/LLMs routinely invent plausible-but-wrong names (`htInstTypeNm` when the real field is `htctTypeNm`) → the parser runs clean but every value is `undefined`, producing silently-empty output.

Before writing the parser, curl 1 record and read the actual keys:

```bash
curl -s "${EP}?serviceKey=${KEY}&pageNo=1&numOfRows=1&type=json" \
 | python3 -c "import sys,json; print(list(json.load(sys.stdin)['response']['body']['items'][0].keys()))"
```

For XML responses, grep the tag names from one `<item>`. Map every `type` field to a tag you actually saw.

## 9. `api.data.go.kr` vs `apis.data.go.kr` — different hosts, different reachability

Two hosts, easy to confuse:
- **`api.data.go.kr/openapi/tn_*`** — 표준데이터 (행정안전부 standard datasets). JSON via `type=json`. Often reachable from sandboxes.
- **`apis.data.go.kr/B5xxxxx/...`** — 구현체 services (HIRA `B551182`, E-Gen `B552657`, TAGO `1613000`). Often XML-first.

Some execution sandboxes **network-block `apis.data.go.kr` entirely** — returns plaintext `Forbidden` (or HTTP 000/403), *not* a data.go.kr JSON/XML body. Diagnosis:
- `Forbidden` plaintext / connection refused → **network block**, not auth. The ingest must run on the user's machine, not here. Say so; don't burn turns "fixing" a key.
- `<resultCode>30</resultCode>` JSON/XML → **real data.go.kr auth response** (host reachable, key wrong/unregistered).

## 10. Standard data (tn_*) coverage can be sparse — verify before committing to a source

표준데이터 (`api.data.go.kr/openapi/tn_*`) only contains records from orgs that *opted to publish* standard data. Coverage is often **partial**:

- `15107750` 전국보건기관표준데이터 → `totalCount=212`, only 7 provinces, **Seoul absent** (보건기관 표준데이터 게시 시도가 7곳뿐).

Before building a domain on a standard dataset, verify it covers the regions your decision-unit needs:

```bash
curl -s "${EP}?serviceKey=${KEY}&pageNo=1&numOfRows=1000&type=json" \
 | python3 -c "import sys,json;from collections import Counter;b=json.load(sys.stdin)['response']['body'];print('total',b['totalCount']);print(Counter(i.get('ctpvNm') for i in b['items']))"
```

If Seoul/major metros are missing, switch to a **registration-based** source with national coverage:
- **HIRA 병원정보서비스** `getHospBasisList` (15001698, `apis.data.go.kr/B551182`) — 요양기관 등록 기반 → 전국 + 좌표(XPos/YPos WGS84) 보장. Filter by 종별코드 `clCd` (71 보건소 / 72 보건지소 / 73 보건진료소 / 75 보건의료원). Trade-off: no 진료/서비스 free-text that standard data carries.

## Checklist before debugging auth

- [ ] Service approved on data.go.kr console (status: "승인")
- [ ] Activation start date is past (not future or today)
- [ ] Using ENC key verbatim in URL (no `--data-urlencode`)
- [ ] Probing operation paths systematically (`/info`, `/list`, `/v1`)
- [ ] Pagination implemented (numOfRows ≤ 100)
- [ ] Tried minimal `?serviceKey=` only — if that 401's, key/account issue
