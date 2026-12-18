"""Render wording or CSS variants of an HTML document and rank them.

    python sweep.py SOURCE.html VARIANTS.json --old SHIPPED.pdf --out SCRATCH_DIR [--config checks.json]

VARIANTS.json maps a variant name to a list of exact replacements, applied to
the source in order (each "old" must occur exactly once):

    {"short":  [{"old": "five-line paragraph ...", "new": "four-line paragraph ..."}],
     "css-a":  [{"old": "</style>", "new": ".dataset{break-inside:avoid}</style>"}]}

Step 0 renders the UNCHANGED source the same way and requires it to match
SHIPPED.pdf page by page (text and pixels). If it does not, the renderer or
fonts differ from the ones that made the shipped file, and no difference a
variant shows can be blamed on the variant: the sweep stops.

Each variant is scored with printlib.evaluate (the same detector check.py
uses) and printlib.compare against SHIPPED.pdf. Ranking: no defects first,
then fewest changed pages, then fewest text-changed pages, then the smallest
largest gap. The source file itself is never written.
"""
import argparse
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import printlib  # noqa: E402

ap = argparse.ArgumentParser()
ap.add_argument("html")
ap.add_argument("variants")
ap.add_argument("--old", required=True, help="the shipped PDF")
ap.add_argument("--out", required=True, help="scratch folder for copies and PDFs")
ap.add_argument("--config")
ap.add_argument("--dpi", type=int, default=50)
a = ap.parse_args()

cfg = printlib.load_config(a.config)
out = pathlib.Path(a.out)
out.mkdir(parents=True, exist_ok=True)
src = pathlib.Path(a.html)
base_text = src.read_text(encoding="utf-8")
variants = json.loads(pathlib.Path(a.variants).read_text(encoding="utf-8"))
texts = {name: printlib.apply_edits(base_text, edits) for name, edits in variants.items()}  # fail fast
print(f"detector {printlib.fingerprint(cfg)}")

# Step 0: the unchanged source, through the same copy-and-render path the variants use.
b_html = printlib.write_copy(src, base_text, out / "_baseline.html")
b_pdf = printlib.render(b_html, out / "_baseline.pdf")
c0 = printlib.compare(a.old, b_pdf, a.dpi)
if c0["changed"] or c0["old_pages"] != c0["new_pages"]:
    print(f"BASELINE MISMATCH: unchanged source differs from {a.old} on pages {c0['changed']} "
          f"({c0['old_pages']} vs {c0['new_pages']} pages). Fix the render setup first.")
    sys.exit(2)
_, _, d0 = printlib.accept(b_pdf, base_text, cfg)
print(f"baseline reproduces the shipped PDF: {c0['new_pages']} pages identical; "
      f"its own defects: {d0 or 'none'}")

rows = []
for name, text in texts.items():
    html = printlib.write_copy(src, text, out / f"{name}.html")
    pdf = printlib.render(html, out / f"{name}.pdf")
    rows.append((name,) + printlib.accept(pdf, text, cfg, a.old, a.dpi))

rows.sort(key=lambda t: (len(t[3]) > 0, len(t[2]["changed"]), len(t[2]["text_changed"]),
                         t[1]["largest_gap_pt"]))
print(f"\n{'variant':<20}{'pages':>6}{'gap pt':>8}{'defects':>9}{'changed':>9}{'text chg':>10}{'same after':>12}  changed pages")
for name, r, c, defects in rows:
    print(f"{name:<20}{r['pages']:>6}{r['largest_gap_pt']:>8}{len(defects):>9}{len(c['changed']):>9}"
          f"{len(c['text_changed']):>10}{c['identical_after_last_change']:>12}  {c['changed']}")
    for d in defects:
        print(f"    DEFECT: {d}")
print(f"\nPDFs in {out}. Look at the winner's changed pages before choosing it.")
