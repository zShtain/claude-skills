# Pitfalls: symptom -> cause -> fix

Load this when a script fails, Verify-Output reports FAIL, or the page looks wrong. Each entry was hit while building this skill.

## Environment
| Symptom | Cause | Fix |
|---|---|---|
| `python` prints just "Python" / nothing | Microsoft Store stub, not an interpreter | The skill needs no Python. |
| "The process cannot access the file ... because it is being used by another process" on the xlsx | Excel has it open (`~$name.xlsx` beside it) and a plain zip open takes an exclusive lock | The scripts already open it with shared read. If you write your own reader: `FileStream(path, Open, Read, ReadWrite)` |
| Script blocked by execution policy | Machine policy | Check `Get-ExecutionPolicy -List` and run `& script.ps1` directly in the PowerShell tool (its Process scope already allows it). Never use `-ExecutionPolicy Bypass`; if still blocked, stop and ask the user |
| Hebrew/Arabic text garbled or `.ps1` fails to parse with strange characters | Windows PowerShell 5.1 reads BOM-less UTF-8 files and command-line arguments as ANSI | Keep every `.ps1` ASCII-only; pass text through `options.json`. Beware: an editing tool expanded `\u0590`-style regex escapes into literal letters once; build such ranges from `[char]0x0590` instead, then re-check "non-ASCII bytes: 0" |
| Neither Edge nor Chrome found | PDF printing needs one | Install/locate one; `Export-A4Pdf.ps1` looks in the usual Program Files and LocalAppData paths |

## Build errors (Convert-SheetToA4.ps1)
| Message | Meaning | Fix |
|---|---|---|
| `Merge X starts above row N` | The range begins inside a merged block | Start `firstRow` above the merge |
| `Merge X starts in an excluded column` | A merged cell's top-left lives in a column you left out | Include that column, or accept losing the merged text |
| `Merge X crosses the header/body boundary` | `headerRows` cuts through a merge | Change `headerRows` to cover the whole merge |
| `Grid position ... is claimed N times` | Internal bookkeeping disagrees with the sheet | Treat as a bug: scan again, check the merges list, report it |
| `Unknown option 'x'` | Typo in options.json | Fix the key; the message lists valid keys |
| `PROBLEM`/`MISMATCH`/`UNSUPPORTED` in scan | See SKILL.md step 2 | Ask the user, do not guess |
| `WARN: Fill #... is shown exactly, but its text colour ... has low contrast` | `fillStyle: exact` and a dark fill whose text colour is not set in the workbook (Excel shows dark text on it too) | Tell the user; offer `fillStyle: lightened`, or fix the font colour in Excel |
| `FAIL fills-shown` in verify | The HTML's fill colours do not match `fillStyle` in the options (built with one setting, verified with another), or a fill is missing | Rebuild with the same options file, then export and verify again |

## PDF and print
| Symptom | Cause | Fix |
|---|---|---|
| PDF has 2 pages | Font too large for the content | `Export-A4Pdf.ps1` searches the largest font that fits; do not hand-edit `--print-pt` unless re-verifying |
| `EXPORT STOPPED` (exit 2) | Best fit is below `minPt` with `fallback: stop`, even in the compact layout (unless `density: normal` was set) | Ask the user; the message lists what is still open: fewer rows/columns, the other orientation, `density: auto`/`compact` if it was `normal`, or a lower `minPt` |
| `NOTE: ... compact layout was used` | Normal layout (10 mm margins) could not reach `minPt`, so margins are 6 mm and cells are tighter | Not an error: mention it in the report. `density: normal` turns it off |
| "built by an older version of the converter (no layout tokens)" | HTML predates the `density` option | Rerun `Convert-SheetToA4.ps1 -Build`, then export again |
| Footer is not at the bottom of the page | By design: header/footer lines are in the page flow so they count toward the fit | Tell the user if they expected a pinned footer |
| Page-count check throws "cross-check failed" | `/Type /Page` objects and `/Count` disagree: unusual PDF | Print again; if it persists, count pages with another tool |
| `pdf-not-older-than-html` fails | HTML was rebuilt after the PDF | Rerun `Export-A4Pdf.ps1` |
| `print-no-overflow` fails (text spills into the next column in the PDF) | A cell's unbreakable text (nowrap dates, a long word) is wider than its column at the fitted font; the fit only checks the page count | Rebuild with the current converter (`table-layout:auto` keeps every column at least as wide as its nowrap text). If the table itself is wider than the page: fewer columns, `landscape`, or a lower font |

## Layout in the HTML
- **Sticky header/first column stop working** if the table is not inside `.wrap` (the scrolling box: `overflow:auto` + `max-height`). Sticky positioning sticks to the nearest scrolling ancestor. Sticky cells also need `border-collapse:separate` and an opaque background.
- **Header words break mid-word** ("Regio / n 01") when many equal-width columns are squeezed onto one page: `overflow-wrap:break-word` in fixed-width cells. Cosmetic; fewer columns or a shorter header text avoids it.
- **Text clipped or overlapping in narrow columns**: only date cells are `nowrap`; the table has `min-width:1000px` so percentage widths stay readable. On narrow screens the box scrolls sideways with the week column pinned.
- **Fill colours look paler than Excel**: deliberate by default (original colour mixed 60% toward white). Set `fillStyle` to `exact` for the workbook's own colours (white-on-dark-blue headers stay white), or use `fillRoles` to pick a built-in look or `none`.
- **Wrong date format**: set `dateFormat`. Excel's built-in short date is assumed to be dd/MM/yyyy; confirm against a PDF export or the user's expectation. Custom date codes are translated where possible (listed in the scan); time-of-day formats are not.
- **Formulas show stale or missing values**: values come from Excel's saved results; open and save the workbook first (the scan counts formula cells with no saved result).

## Checking visually with the built-in browser (desktop-app sessions)
- `file://` URLs open fine here, and `javascript_tool` is the reliable way to measure the DOM (sticky offsets, overflow, computed alignment).
- Viewport emulation (`resize_window`) belongs to one tab id; a tab opened by `navigate` needs it set again. Emulated screenshots are scaled down and low-resolution: use DOM measurements for detail.
- PDFs: you cannot click inside the viewer, `#zoom=` fragments were ignored on an already-loaded document, `get_page_text` returns nothing, and screenshots of PDFs outside the project folder were refused ("local file, not a web page"). Rely on `Verify-Output.ps1` for the facts and take one screenshot of a PDF in the project folder for the look.

## Backups
Existing HTML/PDF that would be overwritten are copied to `_backup\<name>-<timestamp>.<ext>` beside the output (HTML only when its content changed). Tell the user; they can delete the folder.
