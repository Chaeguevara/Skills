---
name: obsidian-daily
description: Create today's daily note in the Obsidian PARA vault. Checks if today's note already exists; if yes, reports its path. If no, creates it from the lean tpl-daily template.
argument-hint: (none needed)
allowed-tools: Read, Write, Bash
disable-model-invocation: true
---

# Obsidian Daily Note

## Trigger
`/obsidian-daily` (no args). Vault root: `/Users/heejinchae/Library/Mobile Documents/iCloud~md~obsidian/Documents/PARA`. Daily folder: `00.Inbox/`.

## Steps
1. Today's date (YYYY-MM-DD): Bash `date +%F`. Day name (dddd): `date +%A`.
2. Check if `00.Inbox/YYYY-MM-DD.md` exists in the vault (Read or `ls`).
3. **If exists:** report the path — do nothing else.
4. **If not:** Write it with the template below (inline — no Templater dependency), replacing `YYYY-MM-DD` and `dddd` with step-1 values first.

```markdown
---
type: daily
date: YYYY-MM-DD
tags: [daily]
---

# YYYY-MM-DD dddd

## Focus
-

## Tasks
- [ ]

## Log

```

## Expected result
```
✓ Created: 00.Inbox/2026-03-05.md
```
or
```
ℹ Already exists: 00.Inbox/2026-03-05.md
```

## Failure table
| Symptom | Cause | Fix |
|---|---|---|
| Literal `YYYY-MM-DD`/`dddd` in note | not replaced | use step-1 values, rewrite |
| Path not found | wrong vault root | use Trigger root |

## Don't
- Don't overwrite/edit an existing note.
- Don't use Templater.
- Don't write outside `00.Inbox/`.
