# Chromium print CSS: behaviours seen in practice

Read before writing CSS variants, or when a variant does something
unexpected. Each item was observed with headless Chromium/Edge printing to
PDF. Engines change, so treat these as hypotheses to put in the sweep, not
as guarantees. The sweep's baseline check tells you whether your engine
still behaves like the one that made the shipped file.

## `break-after: avoid` is a request, and padding defeats it

A divider or heading with `break-after: avoid`, followed by a section
with top padding or a top border, can still end up alone at the foot of a
page. The engine treats the padding as part of the next section and breaks
inside it, which satisfies "no break directly after the divider". One
session also reported that adding `break-before: avoid` to the next
section did not help.

Fix that worked: remove the padding and border of the section that follows
a divider, and let the divider carry the spacing.

```css
@media print {
  .divider, h2, .section-label { break-after: avoid; }
  .divider + section { padding-top: 0; border-top: none; }
}
```

Verified on a 12-page document: with this rule, inserting spacers of
270–360 pt before a divider never stranded it. Without it, the same spacers
stranded that divider and the next one.

## `break-inside: avoid` on a tall box moves whole sections

`break-inside: avoid` on a box that is a large part of a page (a dataset
description, a figure with caption, a long list item) makes the engine
move the box's whole container when the box doesn't fit. When the
container is a grid or flex section, the entire section jumps a page. On
the test document this took 12 pages to 13 and left a gap of more than
500 pt, without stranding anything. Watch the page count and gap columns
whenever a variant adds `break-inside: avoid`. Keep it for small things
(list items, short reading lists, a heading's own box).

## Reflow is global

A few added lines in one section can push every later section by a page
when sections avoid breaking inside. One session reported that seven
added lines gave an extra page and a stranded heading. That is why every edit goes
through the sweep and a per-page comparison, not just the final check.

## Ranges and dashes

Line breaking may break after an en dash between digits ("21–" / "26 mm").
Wrap ranges in `<span class="nowrap">…</span>` with
`.nowrap { white-space: nowrap }`. Invisible joiners (U+2060) also stop the
break, but they are copied into the PDF's text layer.

## Re-prints differ only in metadata

Two prints of the same source with the same browser differ only in the
creation/modification dates (about 15 bytes). Compare pages (text and
pixels), never whole-file bytes.

## Running the browser

- A fresh `--user-data-dir` lets a headless print run while the user's own
  browser is open.
- Delete the target PDF before printing and check that a new `%PDF-` file
  appeared. A print that silently writes nothing would otherwise leave the
  old file looking like a fresh one. This was reported when the browser
  was launched with bare command-line flags while another instance of it
  was already running.
- `--no-pdf-header-footer` removes the date/URL header and footer that
  would otherwise be printed on every page.
