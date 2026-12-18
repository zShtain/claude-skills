---
name: xlsx-to-a4-table
description: Turn a range of an Excel sheet (.xlsx) into a clean standalone HTML table page plus a PDF that is exactly one A4 page, keeping merged cells, the workbook's cell alignment, fill colours and right-to-left (Hebrew/Arabic) layout. Use this whenever the user wants a timetable, schedule, roster, price list or any table from a spreadsheet as an HTML page, a printable PDF, or "everything on one A4 page" - even if they only say "make this sheet printable", "put this xlsx table on one page", "convert my schedule/syllabus table to html or pdf", or name columns and rows of an xlsx. Windows (PowerShell 5.1 + Edge or Chrome). Not for editing the xlsx, charts, or multi-page reports.
---

# xlsx-to-a4-table

**Created by Zachi Shtain**

An open-source skill for turning one worksheet range into a print-ready HTML
table and a one-page A4 PDF on Windows.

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

Converts chosen columns and rows of one worksheet into
`<name>.html` (responsive page, sticky header and first column, print stylesheet) and `<name>.pdf`
(exactly one A4 page, printed at the largest font that still fits).

It exists because a faithful conversion has many decisions that are easy to get silently wrong: merged
cells, hidden columns, alignment, date formats, how big the text can be on one page. The scripts make the
mechanical parts deterministic and checkable; your job is the conversation about what the user wants and
the honest report at the end.

## Requirements and how to run things
- Windows PowerShell 5.1 and Microsoft Edge or Google Chrome. **No Python and no Excel needed.**
  (On many Windows PCs, `python` on PATH is only the Microsoft Store stub.)
- Use the PowerShell tool and call the scripts directly: `& "<skill dir>\scripts\<name>.ps1" -Options "<options.json>" ...`.
  If a script is blocked by the execution policy, stop and tell the user. **Never add `-ExecutionPolicy Bypass`**
  (the auto-mode classifier rejects it and it weakens a security setting).
- Write `options.json` with the Write tool (UTF-8). Hebrew or Arabic text (headings, notes, header/footer) must
  travel inside this file, never on the command line - PowerShell 5.1 mangles non-ASCII arguments.
- The workbook may be open in Excel: the scripts read it with shared access. They see only the **saved** version
  and the **saved results** of formulas, so if the user has unsaved edits, ask them to save first.

## Workflow

### 1. Pre-flight
Confirm the xlsx exists. Pick where `options.json` lives (beside the outputs, or your scratch folder in
non-interactive runs). Outputs default to `<xlsx folder>\<xlsx name>.html` / `.pdf`; set `out`/`pdf` to change.

### 2. Scan (read-only, always do this first)
Write a minimal `options.json` (`xlsx`, plus `columns`/`firstRow`/`lastRow`/`headerRows` if the user already gave them) and run
`Convert-SheetToA4.ps1 -Options ... -Scan`. It reports: sheets, used range, direction, language guess, print area
vs your range, hidden columns/rows, merges, fills in use (hex + count), number/date formats, formula cells and anything
that will **not** be carried over (images, hyperlinks, comments, conditional formatting, rich text).
Read it before asking anything: the findings turn vague questions into concrete options.
Relay the important lines in a few sentences, especially any `MISMATCH`, `PROBLEM`, `UNSUPPORTED`, hidden rows, or `NOT carried over`.

### 3. Intake - ask only what the scan and the user have not already settled
Ask for these (free text in chat if missing): the **sheet** (only if several), the **columns and rows**, and how many
**header rows** sit at the top (guess from merges/fills; they become the sticky header).
Then, in batches of up to four with AskUserQuestion, ask these items every time (skip any that do not apply):
- **Page:** orientation (default `auto`: try both, keep the one with the larger font); minimum font size and what to do if
  the table cannot reach it (`warn` default 6pt, `stop`, or `try-other-orientation`); header/footer text on the PDF.
- **Content:** heading above the table and notes below it; date/number display format (show a sample from the scan);
  hidden columns/rows and print-area mismatch (include or exclude?); fill colours: lightened (default, easy to read) or
  exact as in Excel (`fillStyle`), and for each fill you cannot map to a purpose `keep` (follow `fillStyle`), `hd`/`due`/`off`
  (built-in looks) or `none` (drop it). If the user says "keep the colours" or "same colours as Excel", that means `exact`.
Then say the defaults you will use in **one line** so they can be overridden: clean look (fills lightened, 60% toward white), standalone files
beside the xlsx, sticky header + first column, print stylesheet, existing outputs backed up into `_backup\` first, normal print
layout (10 mm margins; the compact layout - 6 mm margins, tighter cells, about 20% larger text on a dense table - is switched on
automatically only when the minimum font cannot be reached, or whenever they ask for `density: compact`).
Text direction and alignment are not asked: direction follows the sheet (`rightToLeft`), alignment is copied from the workbook.
If nobody can answer (batch/subagent run, or the user said "no questions"), use the defaults, and list every assumption in the report.

### 4. Build
Complete `options.json` (reference below), then run, in order:
1. `Convert-SheetToA4.ps1 -Options ... -Build` -> HTML. Relay every `WARN:` line. Errors say exactly what range change fixes them
   (e.g. a merge that starts above `firstRow`).
2. `Export-A4Pdf.ps1 -Options ...` -> PDF. Prints `FIT normal[portrait=..pt landscape=..pt] compact[...]` (compact appears only if it
   was needed or requested), then `EXPORT OK` with the orientation, font size and layout used. If it prints `NOTE: ... compact layout
   was used`, say so in the report (it is why the margins are narrower than usual).
   Exit code 2 / `EXPORT STOPPED` means even the compact layout cannot reach the user's minimum font: nothing was written. The message
   lists the options that are still open (fewer rows/columns, the other orientation, a smaller minimum font): ask the user and rerun
   with the new `minPt`/`fallback`/range.

### 5. Verify (not optional)
Run `Verify-Output.ps1 -Options ...`. It must end with `VERIFY PASSED`. It re-reads the workbook and the finished HTML
independently and checks text (every source cell exactly once), grid completeness, excluded-column leakage, alignment,
direction, and for the PDF: one page, A4, orientation, not older than the HTML, and no text wider than its cell when printed.
On `FAIL`: read the failed line, fix the cause (see `references/pitfalls.md`), rebuild, re-export, re-verify.
Never report success on a failing verification. Then look at the result (open the PDF; in the built-in browser use `file://`),
because a script cannot tell you the page looks right.

### 6. Report
Give the file links, orientation, font size and print layout chosen, the defaults and assumptions used, every warning, where backups of
overwritten files went, and the "not carried over" list. Keep it short.

## options.json reference
| key | meaning | default |
|---|---|---|
| `xlsx` | workbook path (required; forward slashes are fine) | - |
| `out`, `pdf` | output paths | beside the xlsx, `<name>.html` / `.pdf` |
| `sheet` | name or 1-based index | first sheet |
| `columns` | letters and ranges, e.g. `["A","D-I"]` | whole used range |
| `firstRow`, `lastRow` | row range | whole used range |
| `headerRows` | rows at the top that form the header | 1 |
| `direction` / `lang` | `auto`\|`rtl`\|`ltr` / language code | sheet's `rightToLeft` / guessed from text |
| `dateFormat` | .NET format applied to every date, e.g. `dd/MM/yyyy` | workbook's own format (built-in date = dd/MM/yyyy) |
| `title` | `<title>` of the page | file name |
| `heading` / `notes` | line above the table / array of lines below it | none |
| `pdfHeader` / `pdfFooter` | print-only lines (they take part in the fit; the footer follows the table) | none |
| `orientation` | `auto`\|`portrait`\|`landscape` | `auto` |
| `density` | print layout: `auto` (normal, compact only if `minPt` is unreachable) \| `normal` \| `compact` (always) | `auto` |
| `minPt` / `fallback` | smallest acceptable font / `warn`\|`stop`\|`try-other-orientation` | 6 / `warn` |
| `fillStyle` | how fills are drawn: `lightened` (60% toward white, text stays readable) \| `exact` (the workbook's own colours, and its font colours incl. white; warns if the text would be hard to read) | `lightened` |
| `fillRoles` | map a fill hex to `hd`\|`due`\|`off`\|`keep`\|`none`, e.g. `{"A6CAEC":"hd"}`; `keep` follows `fillStyle` | `keep` |
| `backup` | back up files that would be overwritten | true |
(`printPt` also exists; the exporter overwrites it with the fitted value.)

Example (a Hebrew timetable, the case this skill was built for):
```json
{ "xlsx": "C:/data/Schedule.xlsx",
  "columns": ["A", "D-I"], "firstRow": 1, "lastRow": 36, "headerRows": 2 }
```

## What the output keeps and what it does not
Kept: text, merges (rowspan/colspan), horizontal/vertical alignment per cell, fill colours (lightened or exact), bold/italic,
font colour, dates/percentages/decimals, column width proportions, direction. Fills are lightened unless `fillStyle` is `exact`. Rows that start a vertical merge in the first
column become blocks (e.g. weeks) with a heavier separator; otherwise the body is one block.
Ignored by design: workbook borders, row heights, font names/sizes. Not supported in v1: hidden rows are included and flagged,
time-of-day and conditional number formats show as General, month names are English, images/hyperlinks/comments/conditional
formatting are dropped. Say so when the scan finds them.

## Pre-delivery checklist (re-read before you say "done")
1. `VERIFY PASSED` is in this turn's output, produced after the final build and export.
2. Every scan warning (mismatch, hidden rows, unsupported formats, formulas without saved results, not-carried-over) was told to the user.
3. The user's answers are in `options.json` (heading, notes, header/footer, dateFormat, fillRoles, orientation, minPt) - not only in chat.
4. If you overwrote an existing file, you said where the backup is.
5. You looked at the PDF or told the user you could not.
6. You did not use `-ExecutionPolicy Bypass`, and no Hebrew/Arabic text went through a command-line argument.

If anything fails or looks odd, read `references/pitfalls.md` (symptom -> cause -> fix).
