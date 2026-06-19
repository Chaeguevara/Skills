#!/usr/bin/env python3
"""review_deck.py — Mode A (REVIEW) extractor for consulting-deck-craft.

Pull a .pptx into a structured outline so the logic audit (references/logic-errors.md)
can run on it. Extracts per slide: number, layout name, action title (placeholder idx 0),
body text frames, and speaker notes. Also emits the "titles-only read" — the stack of
action titles, which IS the deck's argument (see references/deck-anatomy.md).

Audits LOGIC/STRUCTURE only — this script extracts text, it does not judge facts.

Usage:
    python review_deck.py <deck.pptx>                 # JSON to stdout
    python review_deck.py <deck.pptx> --format md     # Markdown outline
    python review_deck.py <deck.pptx> -o outline.json # write to file

Needs python-pptx (`pip install python-pptx`). Without it, extraction is impossible —
the script tells you how to install and exits non-zero (there is no degradation path for
reading an existing binary .pptx; degradation only applies to Mode B *output*).
"""
import argparse
import json
import sys


def _require_pptx():
    try:
        from pptx import Presentation  # noqa: F401
        return Presentation
    except ImportError:
        sys.stderr.write(
            "python-pptx not installed. Run:  pip install python-pptx\n"
            "Reading an existing .pptx requires it (no degradation path for binary input).\n"
        )
        sys.exit(2)


def extract(path):
    Presentation = _require_pptx()
    prs = Presentation(path)
    outline = []
    for n, slide in enumerate(prs.slides, 1):
        title = ""
        bodies = []
        for ph in slide.placeholders:
            idx = ph.placeholder_format.idx
            if not ph.has_text_frame:
                continue
            text = ph.text_frame.text
            if idx == 0:
                title = text
            elif text.strip():
                bodies.append(text)
        notes = ""
        if slide.has_notes_slide:
            notes = slide.notes_slide.notes_text_frame.text
        outline.append({
            "slide": n,
            "layout": slide.slide_layout.name,
            "title": title,
            "body": bodies,
            "notes": notes,
        })
    return outline


def to_markdown(outline):
    lines = ["# Deck outline (Mode A extract)\n"]
    lines.append("## Titles-only read (the argument)\n")
    for s in outline:
        lines.append(f"{s['slide']}. {s['title'] or '⟨NO ACTION TITLE⟩'}")
    lines.append("\n## Per-slide\n")
    for s in outline:
        lines.append(f"### Slide {s['slide']} — {s['title'] or '⟨NO TITLE⟩'}")
        lines.append(f"_layout: {s['layout']}_")
        for b in s["body"]:
            for ln in b.splitlines():
                lines.append(f"- {ln}")
        if s["notes"].strip():
            lines.append(f"> note: {s['notes']}")
        lines.append("")
    return "\n".join(lines)


def main():
    ap = argparse.ArgumentParser(description="Extract a .pptx outline for the Mode A logic audit.")
    ap.add_argument("deck", help="path to the .pptx to review")
    ap.add_argument("--format", choices=["json", "md"], default="json")
    ap.add_argument("-o", "--out", help="write to this file instead of stdout")
    args = ap.parse_args()

    outline = extract(args.deck)
    payload = (to_markdown(outline) if args.format == "md"
               else json.dumps(outline, ensure_ascii=False, indent=2))

    if args.out:
        with open(args.out, "w", encoding="utf-8") as f:
            f.write(payload)
        titles_missing = sum(1 for s in outline if not s["title"].strip())
        sys.stderr.write(
            f"Wrote {len(outline)} slides to {args.out}. "
            f"{titles_missing} slide(s) have no action title (flag in the audit).\n"
        )
    else:
        print(payload)


if __name__ == "__main__":
    main()
