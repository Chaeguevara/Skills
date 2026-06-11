---
name: obsidian-knowledge
description: Capture and save knowledge into the Obsidian PARA vault as a properly formatted markdown note with wiki-links to related existing notes. Use when the user shares an article, concept, notes, learnings, or any knowledge they want to save. Triggers on phrases like "save this", "add this to my vault", "create a note for this", "remember this knowledge", "take notes on", or when the user pastes content they clearly want preserved.
argument-hint: [topic or paste content directly]
allowed-tools: Read, Glob, Grep, Write, Bash
---

# Obsidian Knowledge Capture

Vault root: `/Users/heejinchae/Library/Mobile Documents/iCloud~md~obsidian/Documents/PARA`

## Trigger

- User phrases: "save this", "add this to my vault", "create a note for this", "remember this knowledge", "take notes on".
- User shares an article, concept, notes, learnings — or pastes content they clearly want preserved.
- `$ARGUMENTS` carries a topic or pasted content.

## Steps

1. Read the supporting files (in this skill directory) before writing:
   - **[frontmatter-patterns.md](frontmatter-patterns.md)** — exact frontmatter per note type, callout styles, naming rules. Read this first.
   - **[vault-index.md](vault-index.md)** — pre-built list of all existing notes. Use for wiki-links. No Grep needed.
2. Classify PARA folder and note type from `$ARGUMENTS` / user content:

   | Content | Folder | `type:` |
   |---------|--------|---------|
   | Concept, article, reference, book | `30.Resources/[subfolder]/` | `resource` |
   | Tied to active project | `10.Projects/[project]/` | no type, or project note |
   | Ongoing skill/responsibility | `20.Area/` | `area` |
   | Unsure / quick capture | `00.Inbox/` | `daily` |

3. Find links: open `vault-index.md`, pick 2–5 notes with overlapping topic → those become `[[wiki-links]]`. Only Grep if the topic is highly specific and not covered by the index.
4. Choose filename per naming rules in `frontmatter-patterns.md`: short, searchable, no special chars except spaces/hyphens/em-dash.
5. Write the note (Write tool) with the correct frontmatter template from `frontmatter-patterns.md` — do NOT invent new fields. Resource note body pattern (synthesize, don't dump):
   ```
   # Title

   What is this, why it matters, key takeaways. Write freely.

   ## Related
   - [[Link1]], [[Link2]]
   ```
   - Token-saving rules: skip empty sections; vocabulary/definition notes need only frontmatter + definition + 1-2 examples; raw content dumps get frontmatter + content as-is, don't force structure.
   - Raw-dump case: if the user just wants to dump raw content (a URL, a definition, a code snippet), skip the full template — write content as-is with only minimal frontmatter (`type`, `created`), matching the style of similar existing notes.
   - Vocabulary consolidation: do NOT create a new file per word. If a dated session file exists for today (e.g. `2026-03-05 Word.md`) → append to it. If no session file exists today → create `YYYY-MM-DD Word1, Word2.md`. Orphaned/undated words → append to `10.Projects/12.IELTS 9 Capability/IELTS Vocabulary - Undated.md`. Each word = H2 heading with definition + example.
6. Report back in this exact shape:
   ```
   ✓ Saved: 30.Resources/AI/Note Title.md
   ✓ Links: [[Maekawa's theorem]], [[CS Intermediate]]
   ✓ Tags: [ai, origami]
   ```
7. Remind the user they can update the vault index:
   `bash ~/.claude/skills/obsidian-knowledge/scripts/rebuild-index.sh`

## Expected result

- One .md file saved (or appended) under the vault root in the folder chosen in step 2.
- Frontmatter exactly matches a template from `frontmatter-patterns.md` — zero invented fields.
- 2–5 `[[wiki-links]]` that all appear in `vault-index.md`.
- Report block printed in the step-6 format.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| Wiki-links resolve to nothing | links guessed, not taken from index | re-pick from `vault-index.md` |
| Unknown frontmatter fields | template invented | copy exact template from `frontmatter-patterns.md` |
| One file per vocabulary word | consolidation rule skipped | append to today's session file / `IELTS Vocabulary - Undated.md` |
| Raw dump forced into full template | raw-dump rule ignored | minimal frontmatter (`type`, `created`) + content as-is |

## Don't

- Don't invent frontmatter fields.
- Don't Grep for links when `vault-index.md` already covers the topic.
- Don't create a new file per vocabulary word.
- Don't force full structure onto raw dumps (URL / definition / code snippet).
- Don't write empty sections.

## Notes

- New notes are missing from `vault-index.md` until the rebuild script (step 7) runs.
