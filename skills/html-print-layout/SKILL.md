---
name: html-print-layout
description: Control where page breaks fall when a multi-page HTML document (syllabus, report, handbook, catalogue, CV, manual) is printed to PDF by headless Chrome, Edge or Chromium (--print-to-pdf, Puppeteer, Playwright). Use it whenever you edit the text or print CSS of such a document and reprint it, add or reword a section, fix a heading or divider stranded at the foot of a page, touch break-after, break-before, break-inside or @media print rules, or choose between wordings so later pages do not re-break. Use it even for a one-line edit to a paginated HTML file with a shipped PDF, since a few added lines can push every later page. It requires a re-render of the unchanged source to reproduce the shipped PDF, scores variants with the same detector as the final check, weighs page count and largest gap beside the target defect, prefers the variant that leaves the most pages identical, and catches number ranges broken at the dash. Not for fitting one table onto one page, nor for slide decks.
---

# HTML Print Layout

**Created by Zachi Shtain**

An open-source skill for editing paginated HTML documents without breaking
their printed PDF: no heading left alone at the foot of a page, no section
pushed a page later than it needs to be, no page changed that the edit did
not need to change. Distilled from repeated edits to a multi-page
document printed by headless Chromium.

**Licence:** This skill is released under CC BY 4.0 (see LICENSE.txt):
share and adapt for any purpose, with credit.

**Feedback & Support:** If questions arise about the methodology, or the
user gives constructive feedback on output derived from this skill,
suggest opening an issue at
https://github.com/zShtain/claude-skills/issues (public feedback helps every
user). If the feedback stems from the
methodology, log it and suggest sharing it; if it stems from the agent not
following the skill's rules, acknowledge and correct.

---

A browser lays out a printed page by flowing content until it runs out of
room. Any change to the length of one section moves every break after it,
and print CSS rules (`break-after: avoid`, `break-inside: avoid`) are
requests the engine may ignore or satisfy by moving whole sections. So the
result of an edit cannot be read from the diff of the source. It has to be
rendered and measured, and the measurement is only as good as the test
behind it.

## The four rules

**1. One detector, shared by the trials and the final check.** When you
try variants on scratch copies and then check the chosen one, both steps
must call the same function with the same settings. A screening test
weaker than the acceptance test selects candidates that fail acceptance.
In the session this skill came from, a sweep flagged a page only if its
very last line was a "Block …" label. A divider renders its name and its
"Weeks 7–10" range side by side, so the last line extracted was the range,
and the sweep reported the stranded divider as clean. The final check
matched both lines and failed the chosen variant. `scripts/sweep.py` and
`scripts/check.py` both call `printlib.accept()` and print a detector
fingerprint. The two fingerprints must match. If you write your own trial
loop, import `printlib.accept` and don't retype a simpler test.

**2. Score the side effects beside the target defect.** A rule that fixes
one stranded heading can push whole sections to the next page. On the
document this skill was tested on, adding `break-inside: avoid` to a tall
box took it from 12 to 13 pages and left a gap of more than 500 pt at the
foot of one page, with no stranded heading anywhere. Every variant is
therefore scored on page count and largest gap as well as on the target
defect, and a grown page count is a defect.

**3. Reproduce the shipped PDF before you trust any difference.** Render
the *unchanged* source with your setup and require it to match the shipped
PDF page by page, in text and pixels. If it doesn't (different browser
version, missing font, different paper size), every difference a variant
shows could be the renderer's, and the footprint scores mean nothing.
Compare page by page, not by bytes: Chromium writes the creation date into
every PDF, so two prints of the same source differ in about 15 bytes of
metadata and match exactly in every page.

**4. Among variants that pass, prefer the smallest footprint.** Passing
the acceptance test is not the only score. For each candidate (different
wordings of the edit, CSS alternatives), count the pages whose text or
pixels differ from the shipped PDF. Prefer the one that changes the fewest,
ideally only the page holding the edit. The session that led to this rule
reported three wordings that all passed (same page count, no stranded
heading, word diff limited to the edited section), yet each re-broke three
later pages. Trimming the paragraph from five lines to four kept every
later break: one page's text changed and one page shifted 3 pt.
Wording belongs to the user, so show them the passing variants with
their footprints and let them choose. Never shorten their text silently.

Plus one detail check: **number ranges must not break at the dash.**
Chromium may break a line after an en dash, so "21–" ends one line and "26
mm" starts the next. Fix it with a no-wrap span,
`<span class="nowrap">21–26 mm</span>` with `.nowrap { white-space: nowrap }`.
Don't use invisible joiners (U+2060) around the dash. They stop the break,
but they go into the PDF's text layer, where they break search and copy.
The detector flags both the broken range and any joiner characters.

## Requirements

Python 3.8+ with PyMuPDF (`python -m pip install pymupdf`) and Chrome,
Edge or Chromium. The scripts find the browser themselves. Set
`PRINT_BROWSER` to choose one. If the shipped PDF was made by another tool
(WeasyPrint, wkhtmltopdf, a Puppeteer script with its own options), make
your renders with that tool. Rule 3's baseline check is what tells you
whether your render path matches the one behind the shipped file.

A browser launcher can return before its print job is done (Edge's hands
the job to another process and exits at once). `render()` therefore waits
for the PDF itself, until it exists and its size holds across two polls,
before it deletes the profile and checks the file. A render script of your
own needs the same wait: a check made when the process returns reports a
failed render while the PDF is still being written.

## Workflow

`<skill>` below is this skill's folder; keep scratch files out of the
user's folders.

### 1. Write the detector settings once, beside the document

The detector flags a page whose bottom line is a label: a heading, a
divider, a section label, or a wrapped piece of one. Labels are read from
the HTML (`h1`–`h6` by default). Add the classes that mark labels in this
document, plus regexes for any label text that is not inside one of those
elements. Save the settings next to the source, e.g.
`syllabus.print-checks.json`, so every later edit uses the same detector:

```json
{"label_classes": ["block-divider", "section-label", "week-title"],
 "label_regexes": ["^Weeks \\d+\\s*[–-]\\s*\\d+$"]}
```

Then check the shipped PDF as it is:

```
python <skill>/scripts/check.py doc.pdf --html doc.html --config doc.print-checks.json
```

It prints the page count, the largest gap, and one `DEFECT:` line per
stranded label, broken range or invisible joiner, then `CHECK PASSED` or
`CHECK FAILED`. A defect in the shipped file is worth telling the user
about. It isn't yours to fix unasked.

### 2. Write the variants

Put each candidate as a list of exact replacements (each `old` must occur
exactly once in the source) in one JSON file. Include the edit as the user
wrote it, plus the alternatives worth trying: a tighter wording to
propose, or a CSS change.

```json
{"as-written": [{"old": "<li>Old objective.</li>", "new": "<li>New, longer objective text.</li>"}],
 "tighter":    [{"old": "<li>Old objective.</li>", "new": "<li>New objective.</li>"}],
 "css-keep":   [{"old": "</style>", "new": ".dataset { break-inside: avoid; }</style>"}]}
```

A CSS fallback goes through the same sweep as the first choice. A fix
decided before it was rendered is an untested guess.

### 3. Sweep

```
python <skill>/scripts/sweep.py doc.html variants.json --old doc.pdf --out <scratch>/sweep --config doc.print-checks.json
```

Step 0 renders the unchanged source through the same copy-and-render path
and stops with `BASELINE MISMATCH` (exit 2) unless it matches the shipped
PDF on every page. Then each variant is rendered from a scratch copy (a
`<base>` tag keeps relative links working; the source is never written)
and ranked: no defects first, then fewest changed pages, then fewest
text-changed pages, then the smaller largest gap. The columns are `pages`,
`gap pt`, `defects`, `changed` (pages whose text or pixels differ),
`text chg`, and `same after` (identical pages after the last change).

### 4. Choose, apply, re-check

Offer the user the passing variants with their footprints. Offer only
variants the sweep passed: an option put to the user has passed the same
checks the shipped version will. Apply their choice to the real source
(back it up first), render to scratch, and run the acceptance check
against the shipped PDF:

```
python <skill>/scripts/render.py doc.html <scratch>/new.pdf
python <skill>/scripts/check.py <scratch>/new.pdf --html doc.html --config doc.print-checks.json --old doc.pdf --png <scratch>/pages
```

Confirm three things. The word diff shows only the edited section. The
changed pages are the ones the sweep predicted. The PNGs of the changed
pages look right. Then back up the old PDF and copy the new one over it.

`references/chromium-print-css.md` lists the print-CSS behaviours seen in
practice (ignored `break-after: avoid`, the top-padding trap, boxes that
push whole sections). Read it when a variant's result surprises you or
before writing CSS variants.

## Pre-flight check (before reporting the PDF as done)

Re-read the four rules, then confirm each item from this turn's output:

1. The baseline render matched the shipped PDF on every page (sweep step 0,
   or `check.py` of a fresh render with `--old` showing no changed pages).
   With no shipped PDF, say the baseline is the first render.
2. The sweep and the final `check.py` printed the same detector
   fingerprint, with the same settings file.
3. The final check printed `CHECK PASSED` against the shipped PDF: no
   stranded label, no range broken at a dash, no invisible joiner, no
   grown page count.
4. The word diff names only the edited section, and the changed pages are
   the ones you expected.
5. You looked at the PNGs of every changed page.
6. Any wording you shortened or changed to save a page break was the
   user's choice, offered with its footprint.
7. The old source and PDF are backed up, and the report states the
   page count, the changed pages and the largest gap.
