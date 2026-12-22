---
name: citation-verification
description: Verify the locators in a reading list, syllabus, bibliography or handout (chapter, section, page, equation, theorem or figure numbers that point into a book or paper) against the source's own table of contents before the list is used anywhere, and check that each cited source says what it is cited for. Use this whenever you write or check reading lines such as "Ch. 3, §3.2", assign weekly readings, build or revise a syllabus or course outline, compile a bibliography or annotated bibliography with page ranges, put "see Section X of Y" on slides or handouts, or when the user asks to check, fix or verify readings or citations. Also use it whenever you are about to type a chapter, section or page number from memory. Not for citation-style formatting (APA, BibTeX) alone.
---

# Citation Verification

**Created by Zachi Shtain**

An open-source skill for checking that every chapter, section and page
reference in a reading list points where it claims to, using the source's
own contents pages as evidence. It grew out of a reading list whose
locators, written from memory, were wrong for most of the books checked.

**Licence:** This skill is released under CC BY 4.0: share and adapt for
any purpose with credit.

**Feedback & Support:** If questions arise about the methodology, or the
user gives constructive feedback on output derived from this skill, suggest opening an issue at
https://github.com/zShtain/claude-skills/issues (public feedback helps every
user). If feedback stems from the methodology, log it
and suggest sharing it; if from the agent not following the skill's rules,
acknowledge and correct.

---

A chapter, section or page number written from memory is a guess with a
confident format. It looks exactly like a checked one, so nobody re-checks
it, and it gets copied into slides, a syllabus and a bibliography before
anyone opens the book. A blanket caveat such as "locators unverified" does
not stop that: the locators get used anyway. Only checking does.

Two failure patterns recur:

- **Systematic offset.** A book opens with an unnumbered Introduction (or
  Preliminaries, or Overview). Counting it as Chapter 1 moves every chapter
  number up by one, so every citation of that book is wrong, sometimes
  including a chapter number the book doesn't have. Printed page numbers
  versus positions in a PDF produce the same kind of offset for pages.
- **Drift.** A remembered section map is wrong in scattered, unrelated
  ways: a section at the wrong depth (§5.3 for §5.2.3), a chapter cited for
  a topic the book never covers, a section that doesn't exist.

Memory is not evidence, your own included. Neither is a locator already
sitting in a draft, an old syllabus or someone's notes: those are the
claims under test.

## When to check

Before the list is used anywhere: before it goes onto slides, into a
syllabus PDF or onto a course page. Checking afterwards still works, but
then every copy has to be found and fixed (step 6).

## Procedure

### 1. Inventory the locators

List every locator: the source (author, short title, edition), the locator
as written, the topic it is cited for, and every place it already appears.

| # | Source | Locator as written | Cited for | Appears in |
|---|---|---|---|---|

### 2. Find the best evidence for each source

Work down this ladder and stop at the first rung that shows the source's
real contents:

1. **A full local copy** (PDF, ebook, the user's files). Read the Contents
   pages, then open each cited chapter's or section's first page to confirm
   its heading. A preface's chapter-by-chapter roadmap is good
   corroboration. For PDFs, `scripts/pdf_contents.py` (below) lists
   bookmarks, finds headings and cross-references, and prints pages.
2. **A partial local copy** (an excerpt, a sample chapter). Its own
   headings and running heads verify what it contains. Its internal
   cross-references ("treated in Section 2.6", "see Chapter 7") are
   evidence for sections it does not contain: they confirm that the section
   exists under that number and roughly what it covers, though not its
   title or page.
3. **Previews of the real Contents pages**: the publisher's page or sample
   front-matter PDF, a book-preview service's Contents pages, a library
   catalogue's contents note, an open-access copy. Use web search or
   browser access to reach them.
4. **Nothing checkable.** Use the fallback in step 5.

A fetch tool that reports a PDF as unreadable may still have saved the
raw file locally: look for the saved path and parse it there (with
`scripts/pdf_contents.py` or a PDF library) before stepping down the
ladder.

A lower rung has to clear the same bar as the first: it must show this
edition's own numbering. An image of the Contents pages does; a retailer's
blurb or a third-party "chapter topics" list doesn't, and a preview of a
different edition doesn't either.

### 3. Settle the numbering scheme once per source

Most systematic errors live here, so do this before checking individual
locators:

- **Front matter.** Is the Introduction (Preliminaries, Overview, Chapter
  0) numbered? If it is unnumbered and was counted, every chapter is off
  by one.
- **Depth.** Are sections numbered two levels deep (3.4) or three (3.1.4)?
  Are there Parts above chapters, and does chapter numbering restart in
  each Part?
- **Appendices, equations, theorems.** Lettered or numbered appendices;
  equations and theorems numbered per chapter or per section.
- **Pages.** Cite the number printed on the page. A PDF's position differs
  from it whenever there is a cover or roman-numbered front matter. PDF
  page labels are metadata and can be wrong: compare one page's printed
  number with its label before trusting the labels. When a range ends
  where the next unit starts, check whether its last page is blank (only a
  running head). Whether ranges include a trailing blank page is a
  convention: settle it once per list by reading an already-verified range
  in the same list, and record the choice with that evidence. *Example:*
  two new chapters ended on blank versos (pp. 220, 270). An existing,
  verified "pp. 5–70" also ended on a blank page, so the list's convention
  was "next unit's start − 1", and the new ranges followed it.
- **Edition.** Numbering changes between editions. Read the title or
  copyright page, record the edition and year you checked, and cite that
  edition.

### 4. Check each locator

Confirm two things against the evidence:

- the locator **exists** under that number in that edition, and
- its heading or content **matches the topic** it is cited for. A section
  that exists but covers something else is still wrong.

When one locator of a source is wrong, assume a systematic cause until you
have ruled it out: re-check every locator of that source, and of other
sources sharing its conventions (same author, same series).

**Once a source is open, check every locator that cites it**, across the
whole list, not only the entry that prompted the check (this week's
reading, one slide). Opening the source is the expensive part. *Example:*
a contents page opened to check one week's reading showed that the next
week's entry cited a chapter the book does not have.

**Check what the citation is used to support.** A correct work and
locator can still be attached to claims the source does not make. Where
a citation sits under a passage, a slide or a procedure, read the cited
pages and check each claim attributed to it. When one passage combines a
source's original method with later practice or refinements, attribute
each part to where it comes from ("steps 1–2: A; steps 3–4: B") rather
than putting one citation under the whole. If the pages you need have no
text layer, render them as images and read them. Missing text is not
evidence that the passage is absent.

*Example.* A slide cited a 1968 report under a four-step procedure. The
report's procedure tests every statistic and checks every observation
outside the interval. It has no "reject only the largest" step and no
re-adjust loop. Those two steps came from a later textbook that was
already on the reading list, so the citation was split by step. The
report was a scan with almost no text layer, so its pages had to be
rendered to read the procedure.

**An uncited procedure usually comes from a paper.** When teaching
material gives a method with no citation, and a formula in it is
ambiguous, asymmetric or breaks a property it should have, search for the
method's published source before ruling on it or asking. Record each
correction with the source's own locator (equation or section number).
*Example:* old slides gave a membership function 1/(1 + (0.1/|w − 2|)²),
which is not even in w, normalised by max_j r_ij without absolute values,
and placed a "> 0.5" condition where two readings were possible. The
conference paper the slides followed (found by a web search) settled all
three and gave a citable locator.

A correction is a new locator, so verify it the same way, from the
contents pages. Don't derive it from the pattern ("subtract one from all of
them"): the pattern may not hold for every chapter.

### 5. Record the evidence next to each citation

Each locator gets a verdict and its evidence, kept with the list's source
(a column, a comment, or a sidecar file the next editor will see):

| # | Locator | Verdict | Evidence | Edition checked | Date |
|---|---|---|---|---|---|
| 1 | Ch. 5, §5.2.3 | corrected (was §5.3) | local PDF, Contents p. v (pdf 7); heading on p. 84 (pdf 98) | 2nd ed., 2019 | 2026-01-15 |
| 2 | §2.6 | verified | excerpt pp. 210–245 refers to "Section 2.6" for this topic | 1st ed. | 2026-01-15 |
| 3 | Ch. 6 | coarsened (was §6.2–6.4) | publisher's listing shows chapter titles only | 3rd ed., 2021 | 2026-01-15 |
| 4 | Ch. 2 | unverified | no copy or preview found | — | 2026-01-15 |

Verdicts: **verified**, **corrected** (keep the old value), **coarsened**
(cut back to what the evidence supports), **unverified**.

**When a source can't be checked**, don't add finer detail than you can
support. Cite at the coarsest level the evidence allows (chapter, or just
the book and the topic) and put the mark on the locator itself, e.g.
"Ch. 2 (unverified)", so it travels with every copy. Tell the user which
locators remain unverified; whether the mark shows in the student-facing
version is their call.

### 6. Propagate corrections

For every corrected or coarsened locator, fix each place in the inventory's
"Appears in" column (slides, syllabus PDF, handouts, course page,
bibliography). Then search the deliverables' text for the old string to
catch copies the inventory missed. Report what changed where.

## Before delivering: check the list against the rules

Run this as its own pass after the list is finished. Rules followed while
drafting slip; a separate pass catches it.

- [ ] Every locator has a verdict and an evidence entry.
- [ ] No locator is more specific than its evidence.
- [ ] Each source had its numbering scheme settled: front matter, depth,
      pages (labels checked against a printed number; trailing blank pages
      settled once per list from a verified range), edition.
- [ ] Every source with one wrong locator had all its locators re-checked,
      and every source opened for one entry had all its entries in the
      list checked while it was open.
- [ ] Every correction was checked against the contents, not derived.
- [ ] Every citation under a passage or procedure was checked against what
      the source actually says; mixed passages are attributed per part;
      uncited procedures with a suspicious formula were traced to their
      published source.
- [ ] Every corrected or coarsened locator was fixed in each downstream
      copy.
- [ ] Remaining unverified locators are marked on the locator and named to
      the user.

## Helper: `scripts/pdf_contents.py`

Needs Python 3 with PyMuPDF (`pip install pymupdf`). Without it, any PDF
reader that shows the Contents pages will do.

```
python scripts/pdf_contents.py BOOK.pdf outline              # bookmarks with pages
python scripts/pdf_contents.py BOOK.pdf find "^(chapter|introduction|contents)"
python scripts/pdf_contents.py BOOK.pdf find "section [0-9]+\.[0-9]+"   # cross-references
python scripts/pdf_contents.py BOOK.pdf text 9-11            # read pages 9 to 11 of the file
```

- Pages are reported as `pdf N` (position in the file) and, if the PDF
  defines page labels, `label X`. Check one page's printed number with
  `text N` before relying on labels; in some files they are offset from
  the printed numbers.
- Bookmarks were written by whoever made the PDF and can be missing or
  wrong. Confirm them against the printed Contents pages.
- `find` ignores case and matches within one extracted line, so a phrase
  broken across lines is missed: search short patterns. In scanned books
  the recognised text can misread digits (`2.1.l` for `2.1.1`).
- The first output line counts pages without a text layer. If every page
  lacks one, the file is a scan: view the Contents pages, and any cited
  passage, as images instead.
