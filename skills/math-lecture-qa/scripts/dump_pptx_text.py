"""Dump the student-visible text of one or more .pptx decks, slide by slide in
reading order, for a first-use audit. Pass earlier lectures first.

    python dump_pptx_text.py lecture1.pptx lecture2.pptx > dump.txt

Pictures, embedded objects (e.g. equation-editor OLE objects) and charts are
listed but cannot be read; the summary at the end names the slides that have
them, so their content can be read from its source or from the render.
Needs python-pptx.
"""
import os
import sys

from pptx import Presentation
from pptx.enum.shapes import MSO_SHAPE_TYPE
from pptx.shapes.picture import Picture


def in_reading_order(shapes):
    for sh in sorted(shapes, key=lambda s: (s.top or 0, s.left or 0)):
        if sh.shape_type == MSO_SHAPE_TYPE.GROUP:
            yield from in_reading_order(sh.shapes)
        else:
            yield sh


def one_line(text):
    """Line breaks inside a paragraph or cell (\\v or \\n) become ' / '."""
    return " / ".join(t.strip() for t in text.replace("\v", "\n").splitlines() if t.strip())


def alt_text(sh):
    names = sh._element.xpath(".//p:cNvPr")
    return (names[0].get("descr") or "").strip() if names else ""


def dump(path, out):
    unreadable = []
    out.write(f"===== {path}\n")
    for n, slide in enumerate(Presentation(path).slides, 1):
        out.write(f"\n--- slide {n}\n")
        hidden = []
        for sh in in_reading_order(slide.shapes):
            if isinstance(sh, Picture):
                hidden.append(f"[picture '{sh.name}' alt: {alt_text(sh) or '-'}]")
            elif sh.shape_type == MSO_SHAPE_TYPE.EMBEDDED_OLE_OBJECT:
                hidden.append(f"[embedded object {sh.ole_format.prog_id}]")
            elif getattr(sh, "has_chart", False) and sh.has_chart:
                hidden.append(f"[chart '{sh.name}']")
            elif getattr(sh, "has_table", False) and sh.has_table:
                for row in sh.table.rows:
                    out.write("  | " + " | ".join(one_line(c.text) for c in row.cells) + " |\n")
            elif sh.has_text_frame:
                for p in sh.text_frame.paragraphs:
                    text = one_line(p.text)
                    if text:
                        out.write("  " + "  " * p.level + text + "\n")
        for h in hidden:
            out.write("  " + h + "\n")
        if hidden:
            unreadable.append(n)
    out.write(f"\n[{path}: slides with content this dump cannot read: "
              f"{', '.join(map(str, unreadable)) or 'none'}]\n\n")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    sys.stdout.reconfigure(encoding="utf-8")
    for deck in sys.argv[1:]:
        if os.path.basename(deck).startswith("~$"):  # PowerPoint's lock file for an open deck
            print(f"skipped lock file {deck}", file=sys.stderr)
            continue
        dump(deck, sys.stdout)
