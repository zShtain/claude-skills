#!/usr/bin/env python3
"""Read a PDF's own structure, to verify citation locators against it.

  python pdf_contents.py FILE outline            bookmarks, with their pages
  python pdf_contents.py FILE find REGEX         lines matching REGEX (ignores case)
  python pdf_contents.py FILE text FIRST[-LAST]  text of PDF pages FIRST..LAST

Pages are reported as "pdf N" (1-based position in the file) and, when the PDF
defines page labels, also as "label X". Labels are metadata written by whoever
made the file and can disagree with the number printed on the page: compare
one page's printed number (text N) before relying on them.
Needs PyMuPDF: pip install pymupdf
"""
import re
import sys

import pymupdf

MAX_HITS = 200


def where(page):
    label = page.get_label()
    return f"pdf {page.number + 1}" + (f" / label {label}" if label else "")


def main(argv):
    if len(argv) < 3 or argv[2] not in ("outline", "find", "text"):
        sys.exit(__doc__)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    doc = pymupdf.open(argv[1])
    textless = sum(1 for page in doc if not page.get_text().strip())
    print(f"# {doc.page_count} pages; page labels: "
          f"{'yes' if doc.get_page_labels() else 'no'}; "
          f"pages without a text layer: {textless}")
    if textless == doc.page_count:
        print("# no text layer (a scan): read the contents pages as images")

    if argv[2] == "outline":
        toc = doc.get_toc()
        if not toc:
            print("# no bookmarks: use find or text on the Contents pages")
        for level, title, pno in toc:
            at = where(doc[pno - 1]) if 1 <= pno <= doc.page_count else "no page"
            print(f"{'  ' * (level - 1)}{title}  ({at})")

    elif argv[2] == "find":
        pattern = re.compile(argv[3], re.IGNORECASE)
        hits = 0
        for page in doc:
            for line in page.get_text().splitlines():
                if pattern.search(line):
                    hits += 1
                    if hits <= MAX_HITS:
                        print(f"{where(page)}: {line.strip()}")
        print(f"# {hits} matching lines" +
              (f", first {MAX_HITS} shown" if hits > MAX_HITS else ""))

    else:
        first, _, last = argv[3].partition("-")
        for pno in range(int(first), int(last or first) + 1):
            page = doc[pno - 1]
            print(f"--- {where(page)}")
            print(page.get_text().rstrip())


if __name__ == "__main__":
    main(sys.argv)
