# python-pptx Tooling

The mechanical layer for **Mode B (BUILD)** and **Mode A (REVIEW)**: read a template's style, write a real editable `.pptx`, extract an existing deck's outline. Logic lives elsewhere (see `references/minto-pyramid.md`, `references/scqa.md`, `references/logic-errors.md`); this shard is the I/O.

## Install + graceful degradation

```bash
pip install python-pptx
```

`python-pptx` was **NOT** installed on this machine (iter 1). Always probe first:

```python
try:
    import pptx  # noqa: F401
    HAVE_PPTX = True
except ImportError:
    HAVE_PPTX = False
```

If `HAVE_PPTX` is False and you cannot `pip install`, **degrade — do not fail**. Emit a Markdown storyline + speaker-note outline instead of a `.pptx`:

```markdown
# <Deck title> — storyline (python-pptx unavailable)
## Slide 1 — <action title (the so-what, a full sentence)>
- bullet (level 0)
  - sub-bullet (level 1)
> Speaker note: what the presenter says out loud.
```

One Markdown section per slide. Action title = `##`, body bullets = list with indentation for `paragraph.level`, notes = blockquote. A human (or a later run, once `pptx` installs) re-renders this verbatim into placeholders. Tell the user it degraded and why.

## Mode B — style extraction (fidelity, gate 1)

Read the template **before** generating. Never guess fonts/colors.

```python
from pptx import Presentation
from pptx.oxml.ns import qn

prs = Presentation("template.pptx")  # or .potx

# 1. Layouts — enumerate by index + name (you pick layouts by INDEX when building)
for i, layout in enumerate(prs.slide_layouts):
    print(i, layout.name)  # 0 'Title Slide', 1 'Title and Content', ...

# 2. Theme fonts (major = headings, minor = body) — read the theme part XML directly
master = prs.slide_masters[0]
theme_xml = master.part.part_related_by(
    "http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme"
).blob
# theme_xml contains <a:majorFont><a:latin typeface="..."/> and <a:minorFont>
import re
major = re.search(rb'majorFont>.*?latin typeface="([^"]+)"', theme_xml, re.S)
minor = re.search(rb'minorFont>.*?latin typeface="([^"]+)"', theme_xml, re.S)
print("major/minor latin:", major.group(1), minor.group(1))

# 3. Theme colors — the <a:clrScheme> XML (dk1/lt1/dk2/lt2/accent1..6/hlink)
for m in re.finditer(rb'<a:(accent\d|dk1|lt1|dk2|lt2)>.*?(?:srgbClr val="([0-9A-Fa-f]{6})"|sysClr[^>]*lastClr="([0-9A-Fa-f]{6})")', theme_xml, re.S):
    name = m.group(1).decode()
    hexval = (m.group(2) or m.group(3)).decode()
    print(name, "#" + hexval)

# 4. Per-placeholder geometry on each layout — idx/type/pos/size (EMU; 914400 EMU = 1 inch)
for i, layout in enumerate(prs.slide_layouts):
    for ph in layout.placeholders:
        print(i, ph.placeholder_format.idx, ph.placeholder_format.type,
              ph.left, ph.top, ph.width, ph.height)
```

Record this as the **style fingerprint**. Gate 1 = the built deck's fonts/colors/title style match it. `ph.placeholder_format.idx` is the stable handle — `0` is usually the title, `1` body/content; don't assume, read it.

## Mode B — build (editable-first)

Add slides by choosing a layout **by index**, fill placeholders **by idx**, never draw text boxes you could place in a real placeholder. Text in real placeholders = a human edits it normally in PowerPoint.

```python
from pptx import Presentation
from pptx.util import Pt

prs = Presentation("template.pptx")  # build ON the template → inherits master/theme

# Pick the layout BY NAME from the fingerprint, not a hardcoded index — templates vary.
def layout_by_name(prs, *names, fallback=1):
    want = [n.lower() for n in names]
    for lay in prs.slide_layouts:
        if lay.name.lower() in want:
            return lay
    return prs.slide_layouts[fallback]  # last resort; log that you fell back

layout = layout_by_name(prs, "Title and Content", "Content")
slide = prs.slides.add_slide(layout)

# Title placeholder (idx 0) — put the ACTION TITLE here (the so-what sentence)
slide.placeholders[0].text = "Cutting SKU count 30% lifts margin 4 pts by FY26"

# Body placeholder (idx 1) — bullets with levels via paragraph.level
body = slide.placeholders[1].text_frame
body.text = "Top 200 SKUs drive 80% of revenue"          # first para = level 0
p = body.add_paragraph(); p.text = "Tail 1,800 SKUs: 6% of revenue, 22% of ops cost"; p.level = 0
p = body.add_paragraph(); p.text = "Phased delist over 2 quarters"; p.level = 1  # sub-bullet

# Speaker notes — live in the REAL notes slide, not on the slide canvas
slide.notes_slide.notes_text_frame.text = "Open with the 80/20; land the margin number."

prs.save("out.pptx")
```

Rules: **NEVER render text as an image** (kills editability + gate-1 fidelity). Don't override theme fonts/colors with hardcoded values unless matching the fingerprint. Let placeholders inherit sizing from the layout. One action title per slide.

## Mode A — review extraction

Iterate slides; pull layout name, title, body text frames, notes into a JSON/MD outline for the logic audit (`references/logic-errors.md`).

```python
from pptx import Presentation
prs = Presentation("client_deck.pptx")
outline = []
for n, slide in enumerate(prs.slides, 1):
    title = ""
    bodies = []
    for ph in slide.placeholders:
        if ph.placeholder_format.idx == 0:
            title = ph.text_frame.text
        elif ph.has_text_frame:
            bodies.append(ph.text_frame.text)
    notes = (slide.notes_slide.notes_text_frame.text
             if slide.has_notes_slide else "")
    outline.append({"slide": n, "layout": slide.slide_layout.name,
                    "title": title, "body": bodies, "notes": notes})
import json; print(json.dumps(outline, ensure_ascii=False, indent=2))
```

Feed `title` per slide into the action-title / so-what test, and the title sequence into the Pyramid/MECE check. Quote the deck's own words — audit logic, not facts (SPEC §4).

## Scripts

CLIs wrap these recipes (`python <script> --help`):
- `assets/build_deck.py fingerprint <template.pptx>` — emit the style fingerprint (layouts, fonts, colors, placeholder geometry) as JSON.
- `assets/build_deck.py build <template.pptx> <storyline.json> -o out.pptx` — emit an editable component deck; picks layouts by name (falls back to index + warns), degrades to a Markdown storyline when python-pptx is absent.
- `assets/review_deck.py <deck.pptx> [--format md]` — extract outline (slide #, layout, title, body, notes) + a titles-only read → JSON/MD.

`storyline.json`: `{"title": str, "slides": [{"layout": str, "title": str, "bullets": [{"text": str, "level": int}], "notes": str}]}`.
