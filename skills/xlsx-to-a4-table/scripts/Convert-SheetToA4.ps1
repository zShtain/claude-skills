<#
.SYNOPSIS
Scans an xlsx sheet (-Scan) or turns a range of it into a standalone HTML table page (-Build).

.DESCRIPTION
Reads the workbook directly (a zip of XML), so Excel may stay open and nothing needs installing.
Cached cell values are used (formulas are not recalculated), so save the workbook first.
-Build keeps the chosen columns and rows, rebuilds merged cells as rowspan/colspan, copies each
cell's horizontal/vertical alignment, fill colour, bold/italic and number/date format, and emits
screen CSS plus a print stylesheet for one A4 page. Export-A4Pdf.ps1 then prints it to PDF.

All settings come from a UTF-8 JSON options file (so Hebrew/Arabic text never passes through the
command line). See SKILL.md for the options. Keep this file ASCII-only: Windows PowerShell 5.1
misreads UTF-8 without a BOM.

.EXAMPLE
.\Convert-SheetToA4.ps1 -Options .\options.json -Scan
.\Convert-SheetToA4.ps1 -Options .\options.json -Build
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Options,
    [switch]$Scan,
    [switch]$Build
)

$ErrorActionPreference = 'Stop'
if (($Scan -and $Build) -or (-not $Scan -and -not $Build)) { throw 'Pass exactly one of -Scan or -Build' }
. (Join-Path $PSScriptRoot 'SheetLib.ps1')

$o = Read-Options $Options
foreach ($role in $o.fillRoles.Values) {
    if (@('hd', 'due', 'off', 'keep', 'none') -notcontains $role) { throw "fillRoles value '$role' is not one of hd, due, off, keep, none" }
}
$wb = Read-Workbook $o.xlsx $o.sheet $o.dateFormat
$ns = $wb.Ns

# ---------- range and sheet facts ----------
$rg = Get-RangeSpec $o $wb
$keep = $rg.Keep; $n = $keep.Count; $colLetters = $rg.ColLetters
$FirstRow = $rg.FirstRow; $LastRow = $rg.LastRow; $HeaderRows = $rg.HeaderRows; $HeaderEnd = $rg.HeaderEnd

$sv = $wb.Sheet.SelectSingleNode('//m:sheetViews/m:sheetView', $ns)
$sheetIsRtl = [bool]($sv -and (@('1', 'true') -contains $sv.GetAttribute('rightToLeft')))
$direction = "$($o.direction)"
if ($direction -eq 'auto') { if ($sheetIsRtl) { $direction = 'rtl' } else { $direction = 'ltr' } }

$colWidth = @{}; $hiddenCols = @{}
foreach ($c in $wb.Sheet.SelectNodes('//m:cols/m:col', $ns)) {
    $w = [double]::Parse($c.GetAttribute('width'), $script:Inv)
    $hid = (@('1', 'true') -contains $c.GetAttribute('hidden'))
    for ($i = [int]$c.GetAttribute('min'); $i -le [Math]::Min([int]$c.GetAttribute('max'), 200); $i++) {
        $colWidth[$i] = $w
        if ($hid) { $hiddenCols[$i] = $true }
    }
}
$hiddenRows = @{}
foreach ($r in $wb.Sheet.SelectNodes('//m:sheetData/m:row[@hidden="1" or @hidden="true"]', $ns)) { $hiddenRows[[int]$r.GetAttribute('r')] = $true }

$merges = New-Object System.Collections.ArrayList
foreach ($m in $wb.Sheet.SelectNodes('//m:mergeCells/m:mergeCell', $ns)) {
    $ref = $m.GetAttribute('ref'); $p = $ref.Split(':')
    $a = Split-Ref $p[0]; $b = Split-Ref $p[1]
    [void]$merges.Add(@{ Ref = $ref; C1 = $a.Col; R1 = $a.Row; C2 = $b.Col; R2 = $b.Row })
}

function Get-RangeText {
    $sb = New-Object System.Text.StringBuilder
    for ($r = $FirstRow; $r -le $LastRow; $r++) {
        foreach ($cl in $colLetters) { [void]$sb.Append((Get-CellText $wb.Cells["$cl$r"] $wb)).Append(' ') }
    }
    $sb.ToString()
}
function Get-LangGuess([string]$Text, [string]$Dir) {
    # Built from char codes on purpose: literal Hebrew/Arabic letters would break this ASCII-only file.
    $hebrew = '[' + [char]0x0590 + '-' + [char]0x05FF + ']'
    $arabic = '[' + [char]0x0600 + '-' + [char]0x06FF + ']'
    if ($Text -match $hebrew) { return 'he' }
    if ($Text -match $arabic) { return 'ar' }
    'en'
}

# ---------- -Scan ----------
if ($Scan) {
    $L = New-Object System.Collections.Generic.List[string]
    $f = Get-Item -LiteralPath $o.xlsx
    $lock = Test-Path -LiteralPath (Join-Path $f.DirectoryName ('~$' + $f.Name))
    $L.Add("SCAN $($f.FullName)")
    $L.Add("file saved: $($f.LastWriteTime.ToString('yyyy-MM-dd HH:mm'))   open in Excel right now: $(if ($lock) { 'YES (only the saved version is read; save first if you have edits)' } else { 'no' })")
    $L.Add("sheets: $(($wb.SheetNames | ForEach-Object -Begin { $k = 0 } -Process { $k++; "$k=$_" }) -join ', ')   selected: $($wb.SheetName)")
    $L.Add("used range (dimension): $(ConvertTo-ColLetters $rg.Dim.MinCol)$($rg.Dim.MinRow):$(ConvertTo-ColLetters $rg.Dim.MaxCol)$($rg.Dim.MaxRow)")
    $L.Add("range analysed: columns $($colLetters -join ',') rows $FirstRow-$LastRow, headerRows=$HeaderRows")
    $L.Add("direction: sheet is $(if ($sheetIsRtl) { 'right-to-left' } else { 'left-to-right' }) -> page dir=$direction")
    $L.Add("language guess from the range text: $(Get-LangGuess (Get-RangeText) $direction)")

    if ($wb.PrintArea) {
        $pa = $wb.PrintArea
        $m = [regex]::Match($pa, '\$?([A-Z]+)\$?(\d+):\$?([A-Z]+)\$?(\d+)$')
        if ($m.Success -and ($pa.Split(',').Count -eq 1)) {
            $pc1 = ConvertTo-ColIndex $m.Groups[1].Value; $pr1 = [int]$m.Groups[2].Value
            $pc2 = ConvertTo-ColIndex $m.Groups[3].Value; $pr2 = [int]$m.Groups[4].Value
            $outside = @($keep | Where-Object { $_ -lt $pc1 -or $_ -gt $pc2 } | ForEach-Object { ConvertTo-ColLetters $_ })
            $unused = @($pc1..$pc2 | Where-Object { $keep -notcontains $_ } | ForEach-Object { ConvertTo-ColLetters $_ })
            $rowsOk = ($FirstRow -ge $pr1 -and $LastRow -le $pr2)
            $L.Add("print area: $pa")
            if (-not $outside.Count -and $rowsOk) { $L.Add("  requested range is inside the print area; print-area columns not requested: $(if ($unused.Count) { $unused -join ',' } else { 'none' })") }
            else { $L.Add("  MISMATCH: requested columns outside the print area: $(if ($outside.Count) { $outside -join ',' } else { 'none' }); rows inside print area rows ${pr1}-${pr2}: $rowsOk. Ask the user which is right.") }
        }
        else { $L.Add("print area: $pa (several areas; compare by hand)") }
    }
    else { $L.Add('print area: none defined') }

    $hc = @($hiddenCols.Keys | Sort-Object | ForEach-Object { ConvertTo-ColLetters $_ })
    $hcIn = @($hc | Where-Object { $colLetters -contains $_ })
    $L.Add("hidden columns: $(if ($hc.Count) { $hc -join ',' } else { 'none' })   hidden columns you asked for: $(if ($hcIn.Count) { $hcIn -join ',' } else { 'none' })")
    $hr = @($hiddenRows.Keys | Where-Object { $_ -ge $FirstRow -and $_ -le $LastRow } | Sort-Object)
    $L.Add("hidden rows inside the range: $(if ($hr.Count) { ($hr -join ',') + '  (they will be INCLUDED; change the row range if that is wrong)' } else { 'none' })")

    $pane = $null; if ($sv) { $pane = $sv.SelectSingleNode('m:pane', $ns) }
    $L.Add("frozen panes: $(if ($pane) { "xSplit=$($pane.GetAttribute('xSplit')) ySplit=$($pane.GetAttribute('ySplit'))" } else { 'none' })")
    $L.Add("merged ranges: $($merges.Count) in sheet; they become rowspan/colspan where they touch the chosen columns")
    $firstCol = $keep[0]
    $vm = @($merges | Where-Object { $_.C1 -le $firstCol -and $_.C2 -ge $firstCol -and $_.R1 -gt $HeaderEnd -and $_.R2 -gt $_.R1 })
    $L.Add("vertical merges in the first chosen column below the header: $($vm.Count) $(if ($vm.Count) { '-> rows will be grouped into blocks (e.g. weeks) with a heavier separator' } else { '-> single block' })")
    $straddle = @($merges | Where-Object { $_.R1 -lt $FirstRow -and $_.R2 -ge $FirstRow -and $_.C2 -ge $keep[0] -and $_.C1 -le $keep[$n - 1] })
    if ($straddle.Count) { $L.Add("PROBLEM: merges start above firstRow: $(($straddle | ForEach-Object { $_.Ref }) -join ', '). Start the range above them.") }

    # fills, fonts, formats, formulas inside the range
    $fills = @{}; $fmts = @{}; $fmtExample = @{}; $formulas = 0; $noCache = 0; $nonEmpty = 0; $bold = 0
    for ($r = $FirstRow; $r -le $LastRow; $r++) {
        foreach ($cl in $colLetters) {
            $node = $wb.Cells["$cl$r"]
            if (-not $node) { continue }
            $xf = Get-CellXf $node $wb
            $txt = Get-CellText $node $wb
            if ($txt -ne '') { $nonEmpty++ }
            if ($xf.FillHex) { $fills[$xf.FillHex] = 1 + [int]$fills[$xf.FillHex] }
            if ($xf.Bold -and $txt -ne '') { $bold++ }
            if ($node.SelectSingleNode('m:f', $ns)) {
                $formulas++
                if (-not $node.SelectSingleNode('m:v', $ns)) { $noCache++ }
            }
            if ($txt -ne '' -and $node.GetAttribute('t') -in @('', 'n') -and $xf.Fmt.Kind -ne 'general') {
                $k = "$($xf.Fmt.Kind) $($xf.Fmt.Code)"
                if (-not $fmtExample.ContainsKey($k)) { $fmtExample[$k] = $txt }
                $fmts[$k] = 1 + [int]$fmts[$k]
            }
            elseif ($node.GetAttribute('t') -in @('', 'n') -and $node.SelectSingleNode('m:v', $ns) -and $xf.Fmt.Kind -eq 'unsupported') {
                $k = "UNSUPPORTED (shown as General): $($xf.Fmt.Code)"
                $fmts[$k] = 1 + [int]$fmts[$k]
            }
        }
    }
    $L.Add("non-empty cells in range: $nonEmpty   bold cells: $bold")
    $L.Add("fill colours in range (resolved hex x cells): $(if ($fills.Count) { ($fills.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { "#$($_.Key) x$($_.Value)" }) -join ', ' } else { 'none' })")
    $L.Add("  default: each fill is kept, lightened (fillStyle lightened); fillStyle exact shows the exact Excel colours. Map a fill with fillRoles in the options (hd, due, off = built-in looks; keep; none = drop it).")
    $L.Add("number/date formats in range: $(if ($fmts.Count) { ($fmts.GetEnumerator() | ForEach-Object { "[$($_.Key) x$($_.Value)$(if ($fmtExample.ContainsKey($_.Key)) { ', e.g. ' + $fmtExample[$_.Key] })]" }) -join ' ' } else { 'none (all General)' })")
    $L.Add("formula cells in range: $formulas (values come from Excel's saved results)$(if ($noCache) { "; $noCache have NO saved result -> open and save the workbook in Excel first" })")

    $skipped = New-Object System.Collections.Generic.List[string]
    $hl = @($wb.Sheet.SelectNodes('//m:hyperlinks/m:hyperlink', $ns)).Count
    if ($hl) { $skipped.Add("hyperlinks x$hl") }
    $cf = @($wb.Sheet.SelectNodes('//m:conditionalFormatting', $ns)).Count
    if ($cf) { $skipped.Add("conditional formatting x$cf") }
    foreach ($t in $wb.SheetRelTypes) {
        if (@('drawing', 'comments', 'vmlDrawing', 'legacyDrawing') -contains $t) { $skipped.Add("$t part (images/charts/comments)") }
    }
    if ($wb.RichStrings) { $skipped.Add("rich-text strings x$($wb.RichStrings) (mixed formatting inside one cell is flattened)") }
    $L.Add("NOT carried over: $(if ($skipped.Count) { $skipped -join '; ' } else { 'nothing detected' }). Also ignored by design: workbook borders, row heights, font sizes/names.")
    $L | ForEach-Object { Write-Output $_ }
    return
}

# ---------- -Build ----------
# Grid: every (row, position) is its own cell unless a merge says otherwise.
$spanOf = @{}; $covered = @{}
for ($r = $FirstRow; $r -le $LastRow; $r++) {
    for ($p = 0; $p -lt $n; $p++) { $spanOf["$r,$p"] = [pscustomobject]@{ R1 = $r; P1 = $p; R2 = $r; P2 = $p } }
}
foreach ($m in $merges) {
    if ($m.R1 -gt $LastRow -or $m.R2 -lt $FirstRow) { continue }
    $inRange = @(0..($n - 1) | Where-Object { $keep[$_] -ge $m.C1 -and $keep[$_] -le $m.C2 })
    if ($inRange.Count -eq 0) { continue }
    if ($m.R1 -lt $FirstRow) { throw "Merge $($m.Ref) starts above row $FirstRow. Start the range above it." }
    if ($keep[$inRange[0]] -ne $m.C1) { throw "Merge $($m.Ref) starts in an excluded column. Include column $(ConvertTo-ColLetters $m.C1) or drop the merge's other columns." }
    $p1 = $inRange[0]; $p2 = $inRange[$inRange.Count - 1]
    if ($p2 - $p1 + 1 -ne $inRange.Count) { throw "Merge $($m.Ref) skips a chosen column." }
    $r2 = [Math]::Min($m.R2, $LastRow)
    if ($m.R1 -le $HeaderEnd -and $r2 -gt $HeaderEnd) { throw "Merge $($m.Ref) crosses the header/body boundary (headerRows=$HeaderRows)." }
    $spanOf["$($m.R1),$p1"] = [pscustomobject]@{ R1 = $m.R1; P1 = $p1; R2 = $r2; P2 = $p2 }
    for ($r = $m.R1; $r -le $r2; $r++) {
        for ($p = $p1; $p -le $p2; $p++) { if ($r -ne $m.R1 -or $p -ne $p1) { $covered["$r,$p"] = $true } }
    }
}
$claims = @{}
foreach ($key in $spanOf.Keys) {
    if ($covered.ContainsKey($key)) { continue }
    $s = $spanOf[$key]
    for ($r = $s.R1; $r -le $s.R2; $r++) { for ($p = $s.P1; $p -le $s.P2; $p++) { $claims["$r,$p"] += 1 } }
}
for ($r = $FirstRow; $r -le $LastRow; $r++) {
    for ($p = 0; $p -lt $n; $p++) {
        if ($claims["$r,$p"] -ne 1) { throw "Grid position row $r, column $($colLetters[$p]) is claimed $($claims["$r,$p"]) times" }
    }
}

# Blocks (e.g. weeks): only when the first chosen column has vertical merges in the body.
$grouped = $false
for ($r = $HeaderEnd + 1; $r -le $LastRow; $r++) {
    if (-not $covered.ContainsKey("$r,0") -and $spanOf["$r,0"].R2 -gt $r) { $grouped = $true }
}
$blockStart = @{}
for ($r = $HeaderEnd + 1; $r -le $LastRow; $r++) { $blockStart[$r] = (-not $covered.ContainsKey("$r,0")) }
function Test-BlockEnd([int]$Row) {
    if ($Row -eq $HeaderEnd -or $Row -eq $LastRow) { return $true }
    if ($grouped -and $blockStart[$Row + 1]) { return $true }
    $false
}

# Style classes from fills/fonts.
$presets = @{
    hd  = '.hd{background:var(--hd-bg);color:var(--hd-ink)}'
    due = '.due{background:var(--due-bg);color:var(--due-ink)}'
    off = '.off{background:var(--off-bg);color:var(--off-ink)}'
}
$usedPresets = @{}; $styleMap = @{}; $cssRules = New-Object System.Collections.Generic.List[string]
$exactFill = ("$($o.fillStyle)" -eq 'exact')
function Get-StyleClass($Xf) {
    $fill = $Xf.FillHex; $font = $null
    if ($Xf.FontHex -and $Xf.FontHex -ne '000000' -and ((Get-Luminance $Xf.FontHex) -lt 0.75 -or ($exactFill -and $fill))) { $font = $Xf.FontHex }
    $role = $null
    if ($fill -and $o.fillRoles.ContainsKey($fill)) { $role = $o.fillRoles[$fill] }
    if ($role -eq 'none') { $fill = $null; $role = $null }
    if ($role -and $presets.ContainsKey($role)) { $usedPresets[$role] = $true; return $role }
    if (-not $fill -and -not $font) { return '' }
    $key = "$fill|$font"
    if (-not $styleMap.ContainsKey($key)) {
        $name = 's' + ($styleMap.Count + 1)
        $styleMap[$key] = $name
        $rule = '.' + $name + '{'
        if ($fill -and $exactFill) { $rule += 'background:#' + $fill + ';' }
        elseif ($fill) { $rule += 'background:#' + (Get-Lightened $fill 0.6) + ';' }
        if ($font) { $rule += 'color:#' + $font + ';' }
        if ($fill -and $exactFill) {
            $textHex = '1F2937'; if ($font) { $textHex = $font }
            if ([Math]::Abs((Get-Luminance $fill) - (Get-Luminance $textHex)) -lt 0.4) { $warnings.Add("Fill #$fill is shown exactly, but its text colour #$textHex has low contrast against it (Excel's own automatic text is dark, so the workbook looks the same). Consider fillStyle lightened.") }
        }
        $cssRules.Add($rule + '}')
    }
    $styleMap[$key]
}

# ---------- rows ----------
$rowsOut = New-Object System.Collections.Generic.List[string]
$cellCount = 0; $textCount = 0; $warnings = New-Object System.Collections.Generic.List[string]
$tbodyOpen = $false
for ($r = $FirstRow; $r -le $LastRow; $r++) {
    if ($HeaderRows -gt 0 -and $r -eq $FirstRow) { $rowsOut.Add('<thead>') }
    if ($HeaderRows -gt 0 -and $r -eq $HeaderEnd + 1) { $rowsOut.Add('</thead>') }
    if ($r -gt $HeaderEnd) {
        $startBlock = $false
        if ($grouped) { $startBlock = $blockStart[$r] } elseif ($r -eq $HeaderEnd + 1) { $startBlock = $true }
        if ($startBlock) {
            if ($tbodyOpen) { $rowsOut.Add('</tbody>') }
            $rowsOut.Add('<tbody>'); $tbodyOpen = $true
        }
    }
    if ($hiddenRows.ContainsKey($r)) { $warnings.Add("row $r is hidden in the sheet but included") }
    $rowsOut.Add('<tr>')
    for ($p = 0; $p -lt $n; $p++) {
        if ($covered.ContainsKey("$r,$p")) { continue }
        $s = $spanOf["$r,$p"]
        $node = $wb.Cells[$colLetters[$p] + $r]
        $xf = Get-CellXf $node $wb
        $text = Get-CellText $node $wb
        if ($text -ne '') { $textCount++ }
        if ($text -ne '' -and $xf.Fmt.Kind -eq 'unsupported' -and $node.GetAttribute('t') -in @('', 'n')) { $warnings.Add("$($colLetters[$p])$r number format '$($xf.Fmt.Code)' is unsupported; shown as General") }

        $fillXf = $xf
        if (-not $xf.FillHex -and $o.fillBorrow.ContainsKey($colLetters[$p])) {
            $donorXf = Get-CellXf $wb.Cells[$o.fillBorrow[$colLetters[$p]] + $r] $wb
            if ($donorXf.FillHex) { $fillXf = [pscustomobject]@{ FillHex = $donorXf.FillHex; FontHex = $xf.FontHex } }
        }
        $classes = New-Object System.Collections.Generic.List[string]
        $fc = Get-StyleClass $fillXf
        if ($fc) { $classes.Add($fc) }
        if ($xf.Bold -and $text -ne '') { $classes.Add('b') }
        if ($xf.Italic -and $text -ne '') { $classes.Add('i') }
        if ($text -ne '' -and $xf.Fmt.Kind -eq 'date' -and -not $xf.Wrap) { $classes.Add('nw') }
        if (Test-BlockEnd $s.R2) { $classes.Add('we') }
        if ($s.R2 -eq $LastRow) { $classes.Add('be') }
        if ($s.P2 -eq $n - 1) { $classes.Add('ce') }

        $attrs = ''
        if ($r -le $HeaderEnd) { $tag = 'th'; $attrs += ' scope="col"' }
        elseif ($p -eq 0) { $tag = 'th'; $attrs += ' scope="row"' }
        else { $tag = 'td' }
        if ($classes.Count) { $attrs += ' class="' + ($classes -join ' ') + '"' }
        if ($s.R2 -gt $s.R1) { $attrs += ' rowspan="' + ($s.R2 - $s.R1 + 1) + '"' }
        if ($s.P2 -gt $s.P1) { $attrs += ' colspan="' + ($s.P2 - $s.P1 + 1) + '"' }
        if ($text -ne '') {
            $decl = ''
            $al = Get-CssAlignment $xf
            if ($al.Ha -ne 'center') { $decl += 'text-align:' + $al.Ha + ';' }
            if ($al.Va -ne 'middle') { $decl += 'vertical-align:' + $al.Va + ';' }
            if ($decl) { $attrs += ' style="' + $decl + '"' }
        }
        $html = [System.Net.WebUtility]::HtmlEncode($text).Replace("`r`n", '<br>').Replace("`n", '<br>')
        if ($text -ne '' -and $node.GetAttribute('t') -in @('', 'n')) { $html = '<bdi dir="ltr">' + $html + '</bdi>' }
        $rowsOut.Add('<' + $tag + $attrs + '>' + $html + '</' + $tag + '>')
        $cellCount++
    }
    $rowsOut.Add('</tr>')
}
$rowsOut.Add('</tbody>')

# ---------- page ----------
$lang = "$($o.lang)"
if (-not $lang) { $lang = Get-LangGuess (Get-RangeText) $direction }
$title = "$($o.title)"
if (-not $title) { $title = ([System.IO.Path]::GetFileNameWithoutExtension($o.xlsx)).Replace('-', ' ').Replace('_', ' ') }
$orient = 'portrait'; if ("$($o.orientation)" -eq 'landscape') { $orient = 'landscape' }
$pt = ([double]$o.printPt).ToString('0.##', $script:Inv)
$enc = { param($t) [System.Net.WebUtility]::HtmlEncode("$t") }

$css = @'
:root{color-scheme:light;--ink:#1f2937;--line:#cbd5e1;--week:#64748b;--hd-bg:#dce8f6;--hd-ink:#0e2841;--due-bg:#fde5d6;--due-ink:#8a3a0c;--off-bg:#e0f2e4;--off-ink:#1c6b33;--head-default:#e9eff7;--row-default:#f6f8fb;--h1:2.6rem}
*{box-sizing:border-box}
body{margin:0;padding:16px;background:#eef2f7;color:var(--ink);font:15px/1.45 "Segoe UI","Noto Sans Hebrew","Arial Hebrew",Arial,sans-serif}
.page{max-width:1100px;margin:0 auto}
.heading{margin:0 0 .6rem;font-size:1.35rem;font-weight:700}
.notes{margin:.7rem 0 0;font-size:.9rem;color:#475569}
.notes p{margin:.2rem 0}
.print-only{display:none}
.wrap{max-height:calc(100vh - 32px);overflow:auto;background:#fff;border:1px solid var(--line);border-radius:10px}
table{width:100%;min-width:1000px;table-layout:auto;border-collapse:separate;border-spacing:0}
th,td{padding:.5rem .45rem;text-align:center;vertical-align:middle;border-bottom:1px solid var(--line);border-inline-end:1px solid var(--line);overflow-wrap:break-word}
.we{border-bottom:2px solid var(--week)}
.be{border-bottom:0}
.ce{border-inline-end:0}
.nw{white-space:nowrap}
.b{font-weight:700}
.i{font-style:italic}
thead th{position:sticky;top:0;z-index:3;font-weight:600;background:var(--head-default);color:var(--hd-ink)}
thead tr+tr th{top:var(--h1)}
thead tr:first-child th:first-child{inset-inline-start:0;z-index:5}
tbody th{position:sticky;inset-inline-start:0;z-index:2;font-weight:600;background:var(--row-default)}
@media (max-width:600px){body{padding:8px}.wrap{max-height:calc(100vh - 16px)}}
'@
$printCss = @'
@media print{
*{-webkit-print-color-adjust:exact;print-color-adjust:exact}
body{padding:0;background:#fff;font-size:var(--print-pt);line-height:var(--print-lh)}
.page{max-width:none}
.heading{font-size:1.5em;margin-bottom:.3em}
.print-only{display:block;margin:0 0 .4em}
.wrap{max-height:none;overflow:visible;border-radius:0}
table{min-width:0}
th,td{padding:var(--print-pad-y) var(--print-pad-x)}
thead th,tbody th{position:static}
tr{break-inside:avoid}
}
'@

$sb = New-Object System.Text.StringBuilder
function Add-Line([string]$Text) { [void]$sb.AppendLine($Text) }
Add-Line '<!doctype html>'
Add-Line ('<html lang="' + (& $enc $lang) + '" dir="' + $direction + '">')
Add-Line '<head>'
Add-Line '<meta charset="utf-8">'
Add-Line '<meta name="viewport" content="width=device-width, initial-scale=1">'
Add-Line ('<title>' + (& $enc $title) + '</title>')
Add-Line '<style>'
Add-Line $css.TrimEnd()
foreach ($k in 'hd', 'due', 'off') { if ($usedPresets.ContainsKey($k)) { Add-Line $presets[$k] } }
foreach ($rule in $cssRules) { Add-Line $rule }
Add-Line ('@page{size:A4 ' + $orient + ';margin:10mm}')
Add-Line (':root{--print-pt:' + $pt + 'pt;--print-pad-y:.12rem;--print-pad-x:.25rem;--print-lh:1.2}')
Add-Line $printCss.TrimEnd()
Add-Line '</style>'
Add-Line '</head>'
Add-Line '<body>'
Add-Line '<div class="page">'
if ("$($o.heading)") { Add-Line ('<h1 class="heading">' + (& $enc $o.heading) + '</h1>') }
if ("$($o.pdfHeader)") { Add-Line ('<div class="print-only pdf-head">' + (& $enc $o.pdfHeader) + '</div>') }
Add-Line '<div class="wrap">'
Add-Line '<table>'
$total = 0.0
foreach ($c in $keep) { $w = 8.43; if ($colWidth.ContainsKey($c)) { $w = $colWidth[$c] }; $total += $w }
Add-Line '<colgroup>'
foreach ($c in $keep) {
    $w = 8.43; if ($colWidth.ContainsKey($c)) { $w = $colWidth[$c] }
    Add-Line ('<col style="width:' + (100 * $w / $total).ToString('0.00', $script:Inv) + '%">')
}
Add-Line '</colgroup>'
foreach ($line in $rowsOut) { Add-Line $line }
Add-Line '</table>'
Add-Line '</div>'
if (@($o.notes).Count) {
    Add-Line '<div class="notes">'
    foreach ($note in @($o.notes)) { Add-Line ('<p>' + (& $enc $note) + '</p>') }
    Add-Line '</div>'
}
if ("$($o.pdfFooter)") { Add-Line ('<div class="print-only pdf-foot">' + (& $enc $o.pdfFooter) + '</div>') }
Add-Line '</div>'
Add-Line '<script>(function(){var r=document.querySelector("thead tr");function s(){if(r)document.documentElement.style.setProperty("--h1",r.getBoundingClientRect().height+"px")}s();addEventListener("resize",s)})();</script>'
Add-Line '</body>'
Add-Line '</html>'

# ---------- write (back up a different existing file first) ----------
$newHtml = $sb.ToString()
$utf8 = New-Object System.Text.UTF8Encoding($false)
$backedUp = ''
if (Test-Path -LiteralPath $o.out) {
    $old = [System.IO.File]::ReadAllText($o.out, [System.Text.Encoding]::UTF8)
    if ($old -ne $newHtml -and $o.backup) {
        $bdir = Join-Path (Split-Path -Parent $o.out) '_backup'
        New-Item -ItemType Directory -Force -Path $bdir | Out-Null
        $backedUp = Join-Path $bdir ([System.IO.Path]::GetFileNameWithoutExtension($o.out) + '-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + [System.IO.Path]::GetExtension($o.out))
        Copy-Item -LiteralPath $o.out -Destination $backedUp
    }
}
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $o.out) | Out-Null
[System.IO.File]::WriteAllText($o.out, $newHtml, $utf8)

Write-Output ("BUILD OK html=$($o.out)")
Write-Output ("rows=$($LastRow - $FirstRow + 1) columns=$n cells=$cellCount nonEmpty=$textCount dir=$direction lang=$lang blocks=$(if ($grouped) { 'grouped' } else { 'single' })")
if ($backedUp) { Write-Output "previous file backed up to: $backedUp" }
foreach ($w in ($warnings | Select-Object -Unique)) { Write-Output "WARN: $w" }
