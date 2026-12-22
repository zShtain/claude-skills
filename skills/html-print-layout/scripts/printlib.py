"""Shared render, detect and compare functions for paged HTML -> PDF work.

Every check in this skill goes through evaluate() and compare() below. The
variant sweep (sweep.py) and the final acceptance check (check.py) both
import them, so a variant cannot pass the sweep under a weaker test than the
one it must pass at the end.

Needs Python 3.8+ and PyMuPDF (pip install pymupdf), plus Chrome, Edge or
Chromium for rendering.
"""
import difflib
import hashlib
import html.parser
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import time

try:
    import pymupdf as fitz
except ImportError:  # older PyMuPDF
    import fitz

# Reports quote document text (math, dashes, accents); a cp1252 console would crash on it.
for _s in (sys.stdout, sys.stderr):
    if hasattr(_s, "reconfigure"):
        _s.reconfigure(encoding="utf-8", errors="replace")

# ---------------------------------------------------------------- rendering

_CANDIDATES = [
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
    "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge",
    "/Applications/Chromium.app/Contents/MacOS/Chromium",
]
_PATH_NAMES = ["chromium", "chromium-browser", "google-chrome", "google-chrome-stable",
               "microsoft-edge", "msedge", "chrome"]


def find_browser():
    """The browser to print with: $PRINT_BROWSER, else the first one found."""
    env = os.environ.get("PRINT_BROWSER")
    if env:
        return env
    for c in _CANDIDATES:
        if os.path.isfile(c):
            return c
    for n in _PATH_NAMES:
        p = shutil.which(n)
        if p:
            return p
    raise SystemExit("No Chrome/Edge/Chromium found; set PRINT_BROWSER to its path.")


def render(html_path, pdf_path, browser=None, timeout=180):
    """Print html_path to pdf_path with headless Chromium. Fails loudly.

    A fresh profile directory lets the print run while the user's own browser
    is open; deleting the target first means a run that writes nothing cannot
    leave an old PDF looking like a new one. A launcher can return before the
    print is done (Edge's hands the job to another process), so wait for the
    PDF itself: it must exist and keep the same size across two polls.
    """
    html_path = pathlib.Path(html_path).resolve()
    pdf_path = pathlib.Path(pdf_path).resolve()
    if pdf_path.exists():
        pdf_path.unlink()
    profile = tempfile.mkdtemp(prefix="print-profile-")
    cmd = [browser or find_browser(), "--headless=new", "--disable-gpu", "--no-first-run",
           f"--user-data-dir={profile}", "--no-pdf-header-footer",
           f"--print-to-pdf={pdf_path}", html_path.as_uri()]
    deadline = time.monotonic() + timeout
    try:
        subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        last = -1
        while time.monotonic() < deadline:
            size = pdf_path.stat().st_size if pdf_path.exists() else -1
            if size > 0 and size == last:
                break
            last = size
            time.sleep(0.5)
    finally:
        shutil.rmtree(profile, ignore_errors=True)
    if not pdf_path.exists() or pdf_path.stat().st_size == 0:
        raise SystemExit(f"RENDER FAILED: no PDF written for {html_path}")
    with open(pdf_path, "rb") as f:
        if f.read(5) != b"%PDF-":
            raise SystemExit(f"RENDER FAILED: {pdf_path} is not a PDF")
    return pdf_path


def apply_edits(text, edits):
    """Apply [{"old": ..., "new": ...}, ...] in order; each old must occur once."""
    for i, e in enumerate(edits):
        n = text.count(e["old"])
        if n != 1:
            raise SystemExit(f"EDIT {i + 1}: 'old' occurs {n} times (must be exactly once): {e['old'][:60]!r}")
        text = text.replace(e["old"], e["new"])
    return text


def write_copy(src_html, text, dest_html):
    """Write text as dest_html, resolving relative links against src_html's folder."""
    src_dir = pathlib.Path(src_html).resolve().parent.as_uri() + "/"
    if re.search(r"<base\b", text, re.I) is None:
        m = re.search(r"<head\b[^>]*>", text, re.I)
        tag = f'<base href="{src_dir}">'
        text = text[:m.end()] + tag + text[m.end():] if m else tag + text
    pathlib.Path(dest_html).write_text(text, encoding="utf-8")
    return dest_html


# ---------------------------------------------------------------- detector config

def load_config(path=None):
    """Detector settings: which elements are labels that must not end a page.

    label_tags     -- tags whose text is a label (default h1-h6)
    label_classes  -- class names whose element text is a label (dividers, eyebrows, ...)
    label_regexes  -- extra patterns a label line can match (e.g. "^Weeks \\d+")
    min_fragment   -- shortest line (characters) matched as a fragment of a label
    """
    cfg = {"label_tags": ["h1", "h2", "h3", "h4", "h5", "h6"],
           "label_classes": [], "label_regexes": [], "min_fragment": 4}
    if path:
        cfg.update(json.loads(pathlib.Path(path).read_text(encoding="utf-8")))
    return cfg


def fingerprint(cfg):
    """Short id of (detector code + settings). Sweep and final check must print the same one."""
    code = pathlib.Path(__file__).read_bytes()
    blob = code + json.dumps(cfg, sort_keys=True).encode()
    return hashlib.sha1(blob).hexdigest()[:10]


class _LabelCollector(html.parser.HTMLParser):
    VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track", "wbr"}

    def __init__(self, tags, classes):
        super().__init__(convert_charrefs=True)
        self.tags, self.classes = set(tags), set(classes)
        self.stack, self.labels = [], []  # stack of [is_label, text parts]

    def handle_starttag(self, tag, attrs):
        if tag in self.VOID:
            return
        cls = set((dict(attrs).get("class") or "").split())
        self.stack.append([tag in self.tags or bool(cls & self.classes), []])

    def handle_endtag(self, tag):
        if tag in self.VOID or not self.stack:
            return
        is_label, parts = self.stack.pop()
        text = " ".join(" ".join(parts).split())
        if is_label and text:
            self.labels.append(text)
        if self.stack:
            self.stack[-1][1].append(" ".join(parts))

    def handle_data(self, data):
        if self.stack:
            self.stack[-1][1].append(data)


def collect_labels(html_text, cfg):
    p = _LabelCollector(cfg["label_tags"], cfg["label_classes"])
    p.feed(html_text)
    return sorted(set(p.labels))


# ---------------------------------------------------------------- PDF reading

def _norm(s):
    return " ".join(s.replace("\u00ad", "").split())


def page_lines(page):
    """Text lines of a page as (text, x0, y0, x1, y1), top to bottom."""
    out = []
    for b in page.get_text("dict")["blocks"]:
        for ln in b.get("lines", []):
            t = _norm("".join(s["text"] for s in ln["spans"]))
            if t:
                out.append((t,) + tuple(ln["bbox"]))
    out.sort(key=lambda r: (round(r[2], 1), r[1]))
    return out


def content_bottom(page):
    """Lowest y of any text or image block on the page (None if empty)."""
    ys = [b[3] for b in page.get_text("blocks") if b[4].strip() or b[6] == 1]
    return max(ys) if ys else None


def is_label_line(line, labels, regexes, min_fragment):
    """True if a rendered line is (part of) a label: equal to one, a wrapped piece
    of one, or matching a label regex. A label that wraps over two lines must
    still count, so a line that is a word-aligned fragment of a label matches."""
    for rx in regexes:
        if re.search(rx, line):
            return True
    for lab in labels:
        if line == lab:
            return True
        if len(line) >= min_fragment and re.search(r"(^|\s)" + re.escape(line) + r"($|\s)", lab):
            return True
    return False


RANGE_END = re.compile(r"\d\s*[\u2013\u2014-]$")          # line ends "21–"
RANGE_START = re.compile(r"^[\u2013\u2014]\s*\d")           # line starts "–26"
INVISIBLE = {"\u2060": "WORD JOINER", "\u200b": "ZERO WIDTH SPACE", "\ufeff": "ZWNBSP/BOM",
             "\u200d": "ZERO WIDTH JOINER"}


def evaluate(pdf_path, html_text, cfg):
    """The one detector. Returns a dict; 'defects' empty means the PDF passes."""
    doc = fitz.open(pdf_path)
    labels = collect_labels(html_text, cfg)
    stranded, range_breaks, invisible, bottoms = [], [], {}, []
    prev_last = None
    for i, page in enumerate(doc):
        lines = page_lines(page)
        bottoms.append(content_bottom(page))
        if lines and i < len(doc) - 1:
            ymax = max(r[4] for r in lines)
            bottom_row = [r[0] for r in lines if r[4] >= ymax - 2]
            hits = [t for t in bottom_row if is_label_line(t, labels, cfg["label_regexes"], cfg["min_fragment"])]
            if hits:
                stranded.append((i + 1, hits))
        texts = [r[0] for r in lines]
        if prev_last is not None and texts:
            texts = [prev_last] + texts
        for a, b in zip(texts, texts[1:]):
            if (RANGE_END.search(a) and re.match(r"^\d", b)) or (re.search(r"\d$", a) and RANGE_START.search(b)):
                range_breaks.append((i + 1, a[-25:], b[:25]))
        prev_last = [r[0] for r in lines][-1] if lines else prev_last
        for ch, name in INVISIBLE.items():
            n = page.get_text().count(ch)
            if n:
                invisible[name] = invisible.get(name, 0) + n
    full = [b for b in bottoms[:-1] if b is not None]
    top = max(full) if full else 0
    gaps = [(i + 1, round(top - b, 1)) for i, b in enumerate(bottoms[:-1]) if b is not None]
    largest_gap = max(gaps, key=lambda g: g[1]) if gaps else (None, 0.0)
    defects = [f"page {p} ends on label line(s) {h}" for p, h in stranded]
    defects += [f"page {p}: numeric range broken at the dash: '{a}' / '{b}'" for p, a, b in range_breaks]
    defects += [f"text layer contains {n} x {name}" for name, n in invisible.items()]
    return {"pages": len(doc), "largest_gap_pt": largest_gap[1], "largest_gap_page": largest_gap[0],
            "stranded": stranded, "range_breaks": range_breaks, "invisible": invisible,
            "labels": len(labels), "defects": defects}


# ---------------------------------------------------------------- comparison

def compare(old_pdf, new_pdf, dpi=50):
    """Per-page text and pixel identity of new against old.

    Byte comparison of whole PDFs is useless here: Chromium stamps the
    creation date into every file, so two prints of the same page differ.
    """
    a, b = fitz.open(old_pdf), fitz.open(new_pdf)
    rows = []
    for i in range(max(len(a), len(b))):
        if i >= len(a) or i >= len(b):
            rows.append((i + 1, False, False))
            continue
        same_text = a[i].get_text() == b[i].get_text()
        pa, pb = a[i].get_pixmap(dpi=dpi), b[i].get_pixmap(dpi=dpi)
        same_px = (pa.width, pa.height) == (pb.width, pb.height) and pa.samples == pb.samples
        rows.append((i + 1, same_text, same_px))
    changed = [p for p, t, x in rows if not (t and x)]
    return {"old_pages": len(a), "new_pages": len(b), "rows": rows, "changed": changed,
            "text_changed": [p for p, t, x in rows if not t],
            "identical_after_last_change": len(rows) - (max(changed) if changed else 0)}


def accept(pdf_path, html_text, cfg, old_pdf=None, dpi=50):
    """The acceptance test, used by BOTH sweep.py and check.py.

    Returns (evaluate result, compare result or None, defects). Defects are
    the detector's plus a grown page count against the shipped PDF.
    """
    r = evaluate(pdf_path, html_text, cfg)
    c = compare(old_pdf, pdf_path, dpi) if old_pdf else None
    defects = list(r["defects"])
    if c and c["new_pages"] > c["old_pages"]:
        defects.append(f"page count grew {c['old_pages']} -> {c['new_pages']}")
    return r, c, defects


def word_diff(old_pdf, new_pdf, context=4):
    """Word-level differences between the two PDFs' text, with page numbers."""
    def words(path):
        out = []
        for i, page in enumerate(fitz.open(path)):
            out += [(w, i + 1) for w in page.get_text().split()]
        return out
    wa, wb = words(old_pdf), words(new_pdf)
    sm = difflib.SequenceMatcher(None, [w for w, _ in wa], [w for w, _ in wb], autojunk=False)
    hunks = []
    for op, i1, i2, j1, j2 in sm.get_opcodes():
        if op == "equal":
            continue
        page = wb[j1][1] if j1 < len(wb) else (wa[i1][1] if i1 < len(wa) else None)
        ctx = " ".join(w for w, _ in wa[max(0, i1 - context):i1])
        hunks.append({"page": page, "before": ctx,
                      "old": " ".join(w for w, _ in wa[i1:i2]), "new": " ".join(w for w, _ in wb[j1:j2])})
    return hunks

