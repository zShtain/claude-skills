# citation-verification

**Verify every chapter, section and page reference in a reading list against the source's own table of contents, before the list is used anywhere, and check that each cited source says what it's cited for.**

A chapter or section number written from memory is a guess with a confident format. It looks exactly like a checked one, so nobody re-checks it, and it gets copied into slides, a syllabus and a bibliography before anyone opens the book. A blanket "locators unverified" caveat doesn't stop that; only checking does. This skill makes Claude check each locator against the real contents pages, record the evidence next to it, and fix every copy.

It grew out of a reading list whose remembered locators were wrong for most of the books checked.

## The errors it looks for

- **Systematic offset.** A book opens with an unnumbered Introduction. Counting it as Chapter 1 moves every chapter up by one, so every citation of that book is wrong, sometimes including a chapter the book doesn't have. Printed page numbers vs. positions in a PDF cause the same kind of offset for pages.
- **Drift.** A remembered section map is wrong in scattered ways: a section at the wrong depth (§5.3 for §5.2.3), a chapter cited for a topic the book never covers, a section that doesn't exist.
- **Overreach.** The work and locator are right, but the citation sits under claims the source doesn't make. For example, a procedure on a slide whose later steps come from a different book.

## How it works

1. **Inventory** every locator: source and edition, the locator as written, the topic it's cited for, and every place it already appears.
2. **Find the best evidence**, stopping at the first rung that shows this edition's real contents:
   1. a full local copy;
   2. a partial copy, whose internal cross-references ("treated in Section 2.6") count as evidence for sections it doesn't contain;
   3. a preview of the real Contents pages;
   4. nothing checkable.
3. **Settle each source's numbering once:** numbered front matter, section depth, appendices, printed pages vs. PDF positions, edition.
4. **Check each locator** both exists and matches its topic. One wrong locator means all of that source's locators get re-checked. A correction is verified from the contents too, never derived from the pattern.
5. **Check what each citation supports.** Where a citation sits under a passage, a slide or a procedure, read the cited pages and check each claim attributed to it. A passage that mixes a source's original method with later refinements is attributed per part ("steps 1–2: A; steps 3–4: B"). Pages without a text layer, such as scans, are rendered as images and read; missing text is not evidence that a passage is absent.
6. **Record the evidence** next to each citation, with a verdict: verified, corrected, coarsened or unverified. A locator that can't be checked is cut back to what the evidence supports and marked on the locator itself.
7. **Propagate** every correction to every copy (slides, syllabus, handouts, course page), then search for the old string to catch stragglers.

## When it triggers

Whenever Claude writes or checks reading lines such as "Ch. 3, §3.2", assigns weekly readings, builds or revises a syllabus, compiles a bibliography with page ranges, or puts "see Section X of Y" on slides. Also whenever it's about to type a chapter, section or page number from memory. It isn't for citation-style formatting (APA, BibTeX) alone.

## What's in the bundle

| File | Purpose |
|---|---|
| `SKILL.md` | The procedure, the evidence table format, and a pre-delivery checklist |
| `scripts/pdf_contents.py` | Lists a PDF's bookmarks, finds headings and cross-references, and prints pages, reporting both the file position and the page label |
| `LICENSE.txt` | CC BY 4.0 |

The source folder also holds `evals/`, three test cases. They aren't part of the installable bundle.

## Requirements

`scripts/pdf_contents.py` needs Python 3 with PyMuPDF (`pip install pymupdf`). Without it, any PDF reader that shows the Contents pages will do; checking previews needs web or browser access.

```
python scripts/pdf_contents.py BOOK.pdf outline              # bookmarks with pages
python scripts/pdf_contents.py BOOK.pdf find "section [0-9]+\.[0-9]+"   # cross-references
python scripts/pdf_contents.py BOOK.pdf text 9-11            # read pages 9 to 11 of the file
```

## Installation

The `.skill` file is a zip archive of the skill folder.

- **Claude Code:** unpack it into your skills folder, which creates `~/.claude/skills/citation-verification/`:

  ```
  python -m zipfile -e citation-verification.skill "$HOME/.claude/skills"
  ```

- **Claude apps (web, desktop):** upload the bundle, or a zip of the `citation-verification` folder, under Settings → Capabilities.

## Testing

Tested with Anthropic's skill-creator on three cases:
- a book with an unnumbered Introduction and wrong page labels;
- a source with only a local excerpt, plus one with no copy at all;
- writing readings from a PDF.

Each case ran once with the skill and once without:

| | With skill | Without |
|---|---|---|
| Pass rate | 100% | 87% |
| Time | 109 s | 72 s |
| Tokens | 81k | 75k |

Three cases with one run each is a small sample. The check of what each citation supports (step 5) was added on 2026-11-30 and has not been benchmarked yet.

## Related skills

- **math-lecture-qa** checks the formulas, numbers and definitions in the material that cites these readings.
- **teaching-example-design** checks worked examples before they are built.

## Licence and author

Created by Zachi Shtain. Released under [CC BY 4.0](LICENSE.txt): share and adapt for any purpose, with credit.

## Feedback

Questions about the method, or feedback on output it produced: pass it on to the author. If Claude didn't follow one of the skill's rules, say so in the session; that's a lapse to correct, not a flaw in the method.
