# html-print-layout

**Edit a multi-page HTML document and reprint it to PDF without breaking its pages.**

When a browser prints HTML, any change to one section's length moves every page break after it. Print CSS such as `break-after: avoid` is only a request, and the browser may satisfy it by moving a whole section. This skill makes Claude render and measure every candidate edit, rather than guess from the source diff.

## What it does

| Rule | What it checks | Defect it prevents |
|---|---|---|
| 1 | The variant sweep and the final check call the same acceptance function, and both print the same detector fingerprint | A sweep with a weaker test picks a variant that the final check rejects |
| 2 | Page count and largest gap are scored beside the target defect | A CSS rule that un-strands one heading by pushing a whole section to a new page |
| 3 | The unchanged source is re-rendered first and must match the shipped PDF page by page (text and pixels) | Blaming the edit for differences that come from the renderer, fonts or paper size |
| 4 | Among passing variants, the one that changes the fewest pages wins, and the user chooses the wording | A one-paragraph edit that re-breaks three later pages |
| + | Number ranges are checked for a break at the dash; invisible joiners in the text layer are flagged | "21–" at the end of one line, "26 mm" on the next |

## Scripts

- `scripts/render.py`: print HTML to PDF with headless Chrome, Edge or Chromium (fresh profile, no header or footer, fails loudly if no PDF appears)
- `scripts/check.py`: acceptance check, with a per-page comparison and word diff against the shipped PDF, plus PNGs of the changed pages
- `scripts/sweep.py`: render variants from scratch copies and rank them by defects, then by footprint
- `scripts/printlib.py`: the shared detector and comparison functions

Needs Python 3.8+ with PyMuPDF and a Chromium-based browser.

**Created by Zachi Shtain.** Licensed under CC BY 4.0 (see `LICENSE.txt`).
