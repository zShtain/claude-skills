"""Acceptance check for a printed PDF of an HTML document.

    python check.py NEW.pdf --html SOURCE.html [--config checks.json] [--old SHIPPED.pdf]

Runs printlib.accept, the same function sweep.py ranks variants with, and
prints the word diff against the shipped PDF so you can confirm that only the
edited section's words changed. Exit code 0 only if there are no defects.
"""
import argparse
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import printlib  # noqa: E402

ap = argparse.ArgumentParser()
ap.add_argument("pdf")
ap.add_argument("--html", required=True, help="the source the PDF was printed from (labels are read from it)")
ap.add_argument("--config", help="detector settings JSON (same file the sweep used)")
ap.add_argument("--old", help="the shipped PDF to compare with")
ap.add_argument("--dpi", type=int, default=50)
ap.add_argument("--png", help="folder to write PNGs of the changed pages (every page without --old)")
a = ap.parse_args()

cfg = printlib.load_config(a.config)
html_text = pathlib.Path(a.html).read_text(encoding="utf-8")
r, c, defects = printlib.accept(a.pdf, html_text, cfg, a.old, a.dpi)
print(f"detector {printlib.fingerprint(cfg)}  labels read from HTML: {r['labels']}")
print(f"pages {r['pages']}  largest gap {r['largest_gap_pt']} pt (page {r['largest_gap_page']})")
if c:
    print(f"vs old: {c['old_pages']} -> {c['new_pages']} pages; changed pages {c['changed']} "
          f"(text changed on {c['text_changed']}); identical after last change: {c['identical_after_last_change']}")
    for h in printlib.word_diff(a.old, a.pdf):
        print(f"  word diff p{h['page']}: ...{h['before'][-40:]} [-{h['old'][:80]}-] {{+{h['new'][:80]}+}}")
if a.png:
    out = pathlib.Path(a.png)
    out.mkdir(parents=True, exist_ok=True)
    doc = printlib.fitz.open(a.pdf)
    pages = [p for p in (c["changed"] if c else range(1, len(doc) + 1)) if p <= len(doc)]
    for p in pages:
        doc[p - 1].get_pixmap(dpi=80).save(str(out / f"page{p:02d}.png"))
    print(f"PNGs of pages {pages} in {out}: look at them")
for d in defects:
    print("DEFECT:", d)
print("CHECK PASSED" if not defects else "CHECK FAILED")
sys.exit(0 if not defects else 1)
