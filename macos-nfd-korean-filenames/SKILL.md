---
name: macos-nfd-korean-filenames
description: macOS filesystem stores Korean filenames in NFD (decomposed) form, but JS source code is NFC. Direct regex matching on filenames silently fails. Triggers when iterating files via readdirSync and matching Korean patterns ("2018년_상반기" etc).
---

# macOS NFD vs JS NFC

## Trigger

- Code iterates files via `readdirSync` and matches Korean patterns; filter returns 0 matches even though the file visibly exists in `ls` and the regex looks right:

```ts
const files = readdirSync("data/raw");
const matches = files.filter((f) => /2018년_상반기/.test(f));
// matches.length === 0  even though the file visibly exists
```

- `f === "2018년_상반기"` returns false on a visually identical filename.

Root cause: macOS APFS / HFS+ stores Korean filenames in **NFD (Normalization Form Decomposed)** — `년` is stored as `ㄴ` + `ㅕ` + `ㄴ` jamo. JS source code (and your regex literal) is in **NFC (Composed)** — `년` is one code point. Same visible character, different byte sequence. Regex fails.

## Steps

1. Confirm the NFD/NFC mismatch:

```ts
const f = readdirSync(".")[0];
console.log("NFC:", f.normalize("NFC").length);
console.log("NFD:", f.normalize("NFD").length);
// On macOS Korean filenames: NFC < NFD
```

2. Normalize the filename to NFC before matching:

```ts
const files = readdirSync("data/raw");
for (const rawFile of files) {
  const f = rawFile.normalize("NFC");
  if (/2018년_상반기/.test(f)) { /* ... */ }
}
```

3. Keep using `rawFile` (NFD) for filesystem operations — pass `rawFile` to `readFileSync` / `join` etc.; those use the original bytes. Use the NFC version only for **matching/comparing** against source-code strings.

## Expected result

- Step 1 prints NFC length < NFD length for Korean filenames on macOS.
- After step 2, the regex matches; in the real case below, all 14 files matched.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| Regex/`===` fails on visually identical filename | NFD filename vs NFC source literal | `rawFile.normalize("NFC")` before matching |
| `console.log(f)` prints the same characters either form | Terminal renders NFD and NFC identically | Compare `.length` (NFD has more code points) — but you rarely check; do it explicitly |
| Bug only reproduces on macOS, hides in CI | Linux filesystems store NFC by default | Test filename matching on macOS, or normalize defensively |
| Mac→Linux upload still mismatches | The upload preserves NFD | Normalize to NFC server-side before comparing |
| User search query doesn't find indexed filenames | User-typed query is NFC, indexed filenames are NFD | Normalize both sides to NFC |
| Korean URL path segment mismatch | Some browsers normalize to NFC, others don't | Normalize both sides to NFC |

## Don't

- Don't pass the NFC-normalized name to `readFileSync` / `join` — filesystem ops need the original (NFD) bytes; normalize only the copy used for matching.
- Don't trust `console.log` output to verify equality — both forms print identically.
- Don't assume the bug is in the regex — the pattern is correct; the byte sequences differ.

## Notes

- Real case: `scripts/ingest-postpartum-history.mts` filename → period detection. Initial regex matched 0 of 14 Korean xlsx files. Adding `rawFile.normalize("NFC")` recovered all matches.
- Generalization — the same NFD/NFC trap applies to: reading from a clipboard; file uploads from a Mac to a Linux server (the upload preserves NFD); comparing user-typed search query (NFC) against indexed filenames (NFD); Korean URL path segments (some browsers normalize to NFC, others don't).
- When in doubt, **normalize both sides to NFC** before string operations.
