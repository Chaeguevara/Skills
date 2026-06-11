# Haiku-proof skill format

Every SKILL.md in this directory follows this structure so that a weak model
(Haiku-class) can execute it deterministically and produce the same output a
strong model would. Lesson source: the rhMCP hinge session — a recipe with fixed
constants, exact steps, and expected outputs reproduced perfectly; prose with
judgment calls did not.

## Required sections (in order)

1. `## Trigger` — exact match signals: verbatim error strings, user phrases
   (Korean kept as-is), file patterns, console output. Matchable without
   interpretation.
2. `## Steps` — numbered. Each step = ONE concrete action with exact
   code/command/value. No "appropriately", "if needed", "consider", "usually" —
   every judgment call replaced by a concrete condition or fixed value.
   Code blocks complete and copy-pasteable; no `...` elisions except for
   user-specific content.
3. `## Expected result` — observable success criteria: exact output, build
   pass, visual state. The executor must be able to tell pass from fail.
4. `## Failure table` — `| Symptom | Cause | Fix |` rows for every known trap.
5. `## Don't` — wrong actions a naive model would plausibly take.
6. `## Notes` (optional) — facts that fit nowhere above. Never drop facts.

## Hard rules

- Frontmatter `name` and `description` stay exactly as written — they are the
  trigger surface for skill selection.
- ZERO information loss on rewrite: every constant, version, API name, error
  string, snippet, trade-off, and rationale survives. Restructure and de-vague;
  never summarize facts away.
- Keep the original language mix (Korean body stays Korean).
- Size budget: ≤ 1.3× the previous version. Tighten prose, not facts.
- Reference-heavy skills (cloudflare, agents-sdk, wrangler, ...) keep their
  pointer structure; the SKILL.md routing rules get the same treatment.
