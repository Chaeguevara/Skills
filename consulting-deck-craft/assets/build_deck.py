#!/usr/bin/env python3
"""build_deck.py — Mode B (BUILD) tool for consulting-deck-craft.

Two subcommands:

  fingerprint <template.pptx>
      Read the template's STYLE (gate-1 fidelity): layouts by index+name, major/minor
      theme fonts, theme colors (clrScheme), and per-placeholder idx/type/geometry.
      Prints the fingerprint as JSON. Read the template BEFORE generating — never guess.

  build <template.pptx> <storyline.json> -o out.pptx
      Build an EDITABLE component deck ON the template (inherits master/theme). Fills
      REAL placeholders (title = the action-title sentence, body = leveled bullets, notes
      = the real notes slide). Never renders text as an image. Picks a layout BY NAME
      (falls back to index) per the storyline.

storyline.json schema:
  {
    "title": "Deck title",
    "slides": [
      {"layout": "Title and Content", "title": "Action title (a full so-what sentence)",
       "bullets": [{"text": "point", "level": 0}, {"text": "sub", "level": 1}],
       "notes": "what the presenter says"}
    ]
  }

Graceful degradation: if python-pptx is unavailable, `build` does NOT fail — it writes a
Markdown storyline + speaker-note outline next to the requested output (see
references/pptx-tooling.md §degradation) and tells you why.
"""
import argparse
import json
import re
import sys


def _try_pptx():
    try:
        import pptx  # noqa: F401
        return True
    except ImportError:
        return False


# ----------------------------- fingerprint -----------------------------------

def fingerprint(path):
    from pptx import Presentation
    prs = Presentation(path)

    layouts = []
    for i, layout in enumerate(prs.slide_layouts):
        phs = []
        for ph in layout.placeholders:
            pf = ph.placeholder_format
            phs.append({
                "idx": pf.idx,
                "type": str(pf.type),
                "left": ph.left, "top": ph.top,
                "width": ph.width, "height": ph.height,
            })
        layouts.append({"index": i, "name": layout.name, "placeholders": phs})

    fonts, colors = {}, {}
    try:
        master = prs.slide_masters[0]
        theme_xml = master.part.part_related_by(
            "http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme"
        ).blob
        maj = re.search(rb'majorFont>.*?latin typeface="([^"]+)"', theme_xml, re.S)
        minf = re.search(rb'minorFont>.*?latin typeface="([^"]+)"', theme_xml, re.S)
        fonts = {
            "major": maj.group(1).decode() if maj else None,
            "minor": minf.group(1).decode() if minf else None,
        }
        for m in re.finditer(
            rb'<a:(accent\d|dk1|lt1|dk2|lt2|hlink)>.*?'
            rb'(?:srgbClr val="([0-9A-Fa-f]{6})"|sysClr[^>]*lastClr="([0-9A-Fa-f]{6})")',
            theme_xml, re.S,
        ):
            colors[m.group(1).decode()] = "#" + (m.group(2) or m.group(3)).decode()
    except Exception as e:  # theme part can be absent/odd; fingerprint still useful
        fonts = {"error": str(e)}

    return {"template": path, "layouts": layouts, "fonts": fonts, "colors": colors}


# ------------------------------- build ---------------------------------------

def _layout_by_name(prs, name, fallback=1):
    if name:
        want = name.strip().lower()
        for lay in prs.slide_layouts:
            if lay.name.strip().lower() == want:
                return lay, False
    return prs.slide_layouts[min(fallback, len(prs.slide_layouts) - 1)], True


def build(template, storyline, out):
    with open(storyline, encoding="utf-8") as f:
        story = json.load(f)
    slides = story.get("slides", [])

    if not _try_pptx():
        md_path = (out.rsplit(".", 1)[0] if "." in out else out) + ".storyline.md"
        _write_markdown(story, md_path)
        sys.stderr.write(
            "python-pptx unavailable — DEGRADED, did not fail.\n"
            f"Wrote a Markdown storyline + speaker notes to {md_path}.\n"
            "Install python-pptx (pip install python-pptx) and re-run to emit the .pptx.\n"
        )
        return md_path

    from pptx import Presentation
    prs = Presentation(template)  # build ON the template → inherits master/theme
    fell_back = []
    for s in slides:
        layout, used_fallback = _layout_by_name(prs, s.get("layout"))
        if used_fallback and s.get("layout"):
            fell_back.append(s.get("layout"))
        slide = prs.slides.add_slide(layout)

        # title placeholder (idx 0) — the action title
        title_ph = _placeholder_by_idx(slide, 0)
        if title_ph is not None and s.get("title"):
            title_ph.text = s["title"]

        # body placeholder (first non-title text placeholder) — leveled bullets
        bullets = s.get("bullets", [])
        if bullets:
            body_ph = _first_body_placeholder(slide)
            if body_ph is not None:
                tf = body_ph.text_frame
                for i, b in enumerate(bullets):
                    para = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
                    para.text = b.get("text", "")
                    para.level = int(b.get("level", 0))

        if s.get("notes"):
            slide.notes_slide.notes_text_frame.text = s["notes"]

    prs.save(out)
    sys.stderr.write(f"Built {len(slides)} editable slides → {out}.\n")
    if fell_back:
        sys.stderr.write(
            "WARNING fidelity: layout name(s) not found, used fallback index: "
            + ", ".join(sorted(set(fell_back))) + "\n"
        )
    return out


def _placeholder_by_idx(slide, idx):
    for ph in slide.placeholders:
        if ph.placeholder_format.idx == idx:
            return ph
    return None


def _first_body_placeholder(slide):
    for ph in slide.placeholders:
        if ph.placeholder_format.idx != 0 and ph.has_text_frame:
            return ph
    return None


def _write_markdown(story, path):
    lines = [f"# {story.get('title', 'Deck')} — storyline (python-pptx unavailable)\n"]
    for i, s in enumerate(story.get("slides", []), 1):
        lines.append(f"## Slide {i} — {s.get('title', '')}")
        for b in s.get("bullets", []):
            lines.append("  " * int(b.get("level", 0)) + f"- {b.get('text', '')}")
        if s.get("notes"):
            lines.append(f"> Speaker note: {s['notes']}")
        lines.append("")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))


# -------------------------------- cli ----------------------------------------

def main():
    ap = argparse.ArgumentParser(description="Mode B: fingerprint a template / build an editable deck.")
    sub = ap.add_subparsers(dest="cmd", required=True)

    fp = sub.add_parser("fingerprint", help="extract template style fingerprint as JSON")
    fp.add_argument("template")
    fp.add_argument("-o", "--out")

    bd = sub.add_parser("build", help="build an editable deck from a storyline.json")
    bd.add_argument("template")
    bd.add_argument("storyline")
    bd.add_argument("-o", "--out", default="out.pptx")

    args = ap.parse_args()
    if args.cmd == "fingerprint":
        if not _try_pptx():
            sys.stderr.write("python-pptx not installed. Run: pip install python-pptx\n")
            sys.exit(2)
        payload = json.dumps(fingerprint(args.template), ensure_ascii=False, indent=2)
        if args.out:
            open(args.out, "w", encoding="utf-8").write(payload)
            sys.stderr.write(f"Wrote fingerprint to {args.out}.\n")
        else:
            print(payload)
    elif args.cmd == "build":
        build(args.template, args.storyline, args.out)


if __name__ == "__main__":
    main()
