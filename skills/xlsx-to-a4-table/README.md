# xlsx-to-a4-table

A Claude Code skill that turns a range of one Excel worksheet into:

- a standalone **HTML page** (responsive, sticky header row and first column, print stylesheet), and
- a **PDF that is exactly one A4 page**, printed at the largest font size that still fits.

It keeps merged cells, each cell's horizontal/vertical alignment, fill colours (lightened, or exact on request), bold/italic,
dates and number formats, and right-to-left layout (Hebrew/Arabic sheets).

It grew out of a real job: a course timetable (Hebrew, right-to-left, 69 merged ranges,
columns A and D-I, rows 1-36) converted to HTML and a one-page A4 PDF.

Created by Zachi Shtain. Released under CC BY 4.0 (see `LICENSE.txt`): share and adapt for any purpose, with credit.

## Requirements

- Windows PowerShell 5.1 (the built-in one)
- Microsoft Edge or Google Chrome (used headless to print the PDF)
- Nothing else: no Python, no Excel needed. The workbook can even be open in Excel, because it is read with
  shared access. Only the **saved** version is seen, and formulas show their **saved** results.

## Installing

Copy this folder so that it ends up at:

```
%USERPROFILE%\.claude\skills\xlsx-to-a4-table\
```

Claude Code then offers it automatically when a request matches its description.

## Using it

Just ask in plain words, for example:

- "Make an HTML page and a one-page A4 PDF of columns A and D-I, rows 1-36 of Schedule.xlsx"
- "Put this price list on a single printable A4 page"
- "Convert the schedule sheet to HTML and PDF, landscape, heading 'Spring timetable'"

Claude will:

1. **Scan** the workbook (read-only): sheets, used range, print area, hidden rows/columns, merges, fills,
   number/date formats, formulas, and anything that cannot be carried over.
2. **Ask** only what is still open. Always asked: sheet (if several), columns and rows, number of header rows,
   orientation, minimum font size and what to do if it cannot be reached, header/footer text on the PDF,
   heading above and notes below, date/number format, hidden cells and print-area mismatch, fill colours (lightened or exact as in Excel),
   and what to do with fills it cannot map. The defaults are stated in one line so you can override them.
3. **Build** the HTML, then export the PDF.
4. **Verify** the result independently (see below) and report: files, orientation and font size, assumptions,
   warnings, backups, and what was not carried over.

## Files

```
xlsx-to-a4-table/
  SKILL.md                  the instructions Claude follows (workflow, options, checklist)
  README.md                 this file
  scripts/
    SheetLib.ps1            shared library: xlsx reading, styles, colours, number formats
    Convert-SheetToA4.ps1   -Options options.json  -Scan | -Build
    Export-A4Pdf.ps1        finds the largest font that fits one page, prints the PDF
    Verify-Output.ps1       independent check of the HTML and PDF against the workbook
  references/pitfalls.md    symptom -> cause -> fix, read when something fails
  evals/                    test cases and a script grader (see Testing); staging copy only, not installed or bundled
```

## Running the scripts by hand

Everything is driven by an `options.json` (UTF-8). Hebrew or Arabic text such as a heading must go in this file,
never on the command line, because Windows PowerShell 5.1 mangles non-ASCII arguments.

```json
{ "xlsx": "C:/data/Schedule.xlsx",
  "columns": ["A", "D-I"], "firstRow": 1, "lastRow": 36, "headerRows": 2 }
```

```powershell
$skill = "$env:USERPROFILE\.claude\skills\xlsx-to-a4-table\scripts"
& "$skill\Convert-SheetToA4.ps1" -Options .\options.json -Scan     # look first
& "$skill\Convert-SheetToA4.ps1" -Options .\options.json -Build    # HTML
& "$skill\Export-A4Pdf.ps1"      -Options .\options.json           # PDF
& "$skill\Verify-Output.ps1"     -Options .\options.json           # must end with VERIFY PASSED
```

Do not add `-ExecutionPolicy Bypass`; run the scripts directly. If one is blocked, check
`Get-ExecutionPolicy -List` and ask.

### Options

| key | meaning | default |
|---|---|---|
| `xlsx` | workbook path (required; forward slashes are fine) | - |
| `out`, `pdf` | output paths | beside the xlsx, `<name>.html` / `.pdf` |
| `sheet` | name or 1-based index | first sheet |
| `columns` | letters and ranges, e.g. `["A","D-I"]` | whole used range |
| `firstRow`, `lastRow` | row range | whole used range |
| `headerRows` | rows at the top that form the header | 1 |
| `direction` / `lang` | `auto`, `rtl`, `ltr` / language code | the sheet's right-to-left setting / guessed from the text |
| `dateFormat` | .NET format for every date, e.g. `dd/MM/yyyy` | the workbook's own format |
| `title` | the page `<title>` | file name |
| `heading` / `notes` | line above the table / array of lines below it | none |
| `pdfHeader` / `pdfFooter` | print-only lines; they count toward the fit | none |
| `orientation` | `auto`, `portrait`, `landscape` | `auto` (try both, keep the larger font) |
| `density` | print layout: `auto`, `normal`, `compact` (see below) | `auto` |
| `minPt` / `fallback` | smallest acceptable font / `warn`, `stop`, `try-other-orientation` | 6 / `warn` |
| `fillStyle` | `lightened` (fills mixed 60% toward white so text stays readable) or `exact` (the workbook's own fill and font colours) | `lightened` |
| `fillRoles` | map a fill colour to `hd`, `due`, `off`, `keep`, `none`, e.g. `{"A6CAEC":"hd"}`; `keep` follows `fillStyle` | `keep` |
| `backup` | back up files that would be overwritten | true |

## Behaviour worth knowing

- **Backups:** an existing HTML (only if its content changed) or PDF is copied to `_backup\<name>-<timestamp>.<ext>`
  beside the output before it is overwritten.
- **Blocks:** if the first column has vertical merges (for example one week per merged cell), each merged
  block becomes its own group with a heavier separator line. Otherwise the body is one block.
- **Font fit:** the exporter tries font sizes in 0.25pt steps (4-14pt) for each allowed orientation and keeps the
  largest that prints to exactly one page. The winning size, orientation and layout are written back into the HTML,
  so printing the HTML from a browser gives the same page.
- **Print layouts (`density`):** *normal* has 10 mm page margins and roomy cells. *Compact* has 6 mm margins and
  tighter cell padding and line spacing. With `auto` the exporter uses normal, and switches to compact only when
  normal cannot reach `minPt`; it then prints a NOTE that compact was used. `compact` always uses it (the Hebrew
  timetable gets 10.5pt instead of 8.75pt; a 22 x 30 test table gets 7.5pt instead of 6.25pt). `normal` never does,
  so a table that does not fit stops with `fallback: stop`.
- **Exit codes:** `Export-A4Pdf.ps1` exits 2 when the table cannot reach `minPt` in any allowed layout and
  `fallback` is `stop` (nothing is written; the message lists what is still open). `Verify-Output.ps1` exits 1 on any failed check.
- **Verification:** it re-reads the workbook and parses the finished HTML itself (it does not trust the converter's
  own bookkeeping) and checks: every source cell appears exactly once, the merged grid is complete, text from
  excluded columns is absent, alignment matches, page direction, and for the PDF: one page, A4, the expected
  orientation, not older than the HTML.

## Limits (version 1)

- Hidden rows inside the range are included and flagged (they are not removed).
- Time-of-day and conditional number formats are shown as General; month names are English.
- Images, hyperlinks, comments, conditional formatting, rich text and workbook borders are not carried over; the
  scan lists them when present. Row heights and font names/sizes are ignored by design.
- Fills are lightened (60% toward white) unless `fillStyle` is `exact`. With `exact`, a dark fill whose text colour is not set in the workbook is shown as Excel shows it (dark text), and the build warns about the low contrast.
- Only two print layouts exist (normal and compact). Beyond what compact reaches, the options are fewer rows or
  columns, or a smaller minimum font. Header words can break in the middle ("Regio / n 01") in tables with many
  equal-width columns; this is cosmetic.
- Windows only (PowerShell 5.1 and Edge or Chrome).

## Testing

The author tests the skill against four cases (a right-to-left timetable with merged blocks, a simple
left-to-right table, a wide table that needs the compact layout, and a table too big for one page that must
stop with a clear message). The test files are not published, because one of them is a real workbook.

If a script fails or the page looks wrong, read `references/pitfalls.md`.
