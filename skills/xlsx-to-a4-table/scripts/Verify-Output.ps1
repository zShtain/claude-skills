<#
.SYNOPSIS
Checks the generated HTML (and PDF) against the source workbook. Exit code 0 = all checks passed.

.DESCRIPTION
Does not trust the converter's own bookkeeping: it re-reads the workbook cells and parses the finished HTML.
Checks: (1) every non-empty source cell in the range appears exactly once in the HTML, nothing else does;
(2) the HTML table's merged grid is complete (every row x column covered exactly once);
(3) text from columns you did not ask for is absent; (4) alignment of every non-empty cell matches the
workbook; (5) the page direction matches; (6) the PDF has exactly one page, A4, in the orientation the HTML
asks for, and is not older than the HTML; (7) printed at the printable width in headless Edge/Chrome, no cell text
is wider than its cell and the table is not wider than the page. Use -SkipPdf before the PDF exists (skips 6 and 7).
Keep this file ASCII-only: Windows PowerShell 5.1 misreads UTF-8 without a BOM.

.EXAMPLE
.\Verify-Output.ps1 -Options .\options.json
#>
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Options, [switch]$SkipPdf)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'SheetLib.ps1')
$o = Read-Options $Options
$wb = Read-Workbook $o.xlsx $o.sheet $o.dateFormat
$rg = Get-RangeSpec $o $wb

$script:fails = 0; $script:checks = 0
function Report([string]$Name, [bool]$Ok, [string]$Detail) {
    $script:checks++
    if (-not $Ok) { $script:fails++ }
    Write-Output ("{0} {1}: {2}" -f $(if ($Ok) { 'PASS' } else { 'FAIL' }), $Name, $Detail)
}

if (-not (Test-Path -LiteralPath $o.out)) { Report 'html-exists' $false $o.out; Write-Output 'VERIFY FAILED'; exit 1 }
$htmlText = [System.IO.File]::ReadAllText($o.out, [System.Text.Encoding]::UTF8)
$cut = $htmlText.IndexOf('<colgroup>')
if ($cut -lt 0) { Report 'html-structure' $false 'no <colgroup>; not a page built by Convert-SheetToA4.ps1'; Write-Output 'VERIFY FAILED'; exit 1 }
$body = $htmlText.Substring($cut)

# --- parse the HTML table ---
$htmlCells = New-Object System.Collections.Generic.List[object]
$rowIndex = -1
foreach ($rowMatch in [regex]::Matches($body, '<tr>(.*?)</tr>', 'Singleline')) {
    $rowIndex++
    foreach ($m in [regex]::Matches($rowMatch.Groups[1].Value, '<(th|td)\b([^>]*)>(.*?)</\1>', 'Singleline')) {
        $a = $m.Groups[2].Value
        $rs = 1; $cs = 1
        $x = [regex]::Match($a, 'rowspan="(\d+)"'); if ($x.Success) { $rs = [int]$x.Groups[1].Value }
        $x = [regex]::Match($a, 'colspan="(\d+)"'); if ($x.Success) { $cs = [int]$x.Groups[1].Value }
        $style = [regex]::Match($a, 'style="([^"]*)"').Groups[1].Value
        $ha = 'center'; $va = 'middle'
        $x = [regex]::Match($style, 'text-align:([a-z]+)'); if ($x.Success) { $ha = $x.Groups[1].Value }
        $x = [regex]::Match($style, 'vertical-align:([a-z]+)'); if ($x.Success) { $va = $x.Groups[1].Value }
        $text = [System.Net.WebUtility]::HtmlDecode(($m.Groups[3].Value -replace '<br>', "`n" -replace '</?bdi[^>]*>', ''))
        $htmlCells.Add([pscustomobject]@{ Row = $rowIndex; RowSpan = $rs; ColSpan = $cs; Text = $text; Ha = $ha; Va = $va })
    }
}
$nRows = $rg.LastRow - $rg.FirstRow + 1; $nCols = $rg.Keep.Count

# --- (2) grid completeness from the HTML itself ---
$occ = @{}; $gridOk = $true; $gridMsg = "$nRows rows x $nCols columns"
$byRow = $htmlCells | Group-Object Row
foreach ($g in $byRow) {
    $r = [int]$g.Name; $col = 0
    foreach ($c in $g.Group) {
        while ($occ.ContainsKey("$r,$col")) { $col++ }
        for ($i = 0; $i -lt $c.RowSpan; $i++) {
            for ($j = 0; $j -lt $c.ColSpan; $j++) {
                $k = ("{0},{1}" -f ($r + $i), ($col + $j))
                if ($occ.ContainsKey($k) -or ($col + $j) -ge $nCols -or ($r + $i) -ge $nRows) { $gridOk = $false; $gridMsg = "cell at row $($r + 1) overlaps or overflows ($k)" }
                $occ[$k] = $true
            }
        }
        $col += $c.ColSpan
    }
}
if ($gridOk -and $occ.Count -ne $nRows * $nCols) { $gridOk = $false; $gridMsg = "covered $($occ.Count) of $($nRows * $nCols) grid positions" }
# count <tr> elements, not rows with cells: a row fully covered by rowspans from above is an empty <tr>
if ($gridOk -and ($rowIndex + 1) -ne $nRows) { $gridOk = $false; $gridMsg = "HTML has $($rowIndex + 1) rows, expected $nRows" }
Report 'grid-complete' $gridOk $gridMsg

# --- (1) text multiset: source cells vs HTML cells ---
$expected = New-Object System.Collections.Generic.List[string]
$expectedAlign = New-Object System.Collections.Generic.List[string]
for ($r = $rg.FirstRow; $r -le $rg.LastRow; $r++) {
    foreach ($cl in $rg.ColLetters) {
        $node = $wb.Cells["$cl$r"]
        $t = (Get-CellText $node $wb) -replace "`r`n", "`n" -replace "`r", "`n"
        if ($t -ne '') {
            $expected.Add($t)
            $al = Get-CssAlignment (Get-CellXf $node $wb)
            $expectedAlign.Add("$($al.Ha)/$($al.Va)")
        }
    }
}
$actual = @($htmlCells | Where-Object { $_.Text -ne '' } | ForEach-Object { $_.Text })
$e = @($expected | Group-Object -NoElement | ForEach-Object { "$($_.Name)|$($_.Count)" } | Sort-Object)
$a = @($actual | Group-Object -NoElement | ForEach-Object { "$($_.Name)|$($_.Count)" } | Sort-Object)
$diff = @(Compare-Object $e $a)
$detail = "source $($expected.Count) non-empty cells, HTML $($actual.Count)"
if ($diff.Count) { $detail += '; first differences: ' + (($diff | Select-Object -First 4 | ForEach-Object { "$($_.SideIndicator) $($_.InputObject)" }) -join ' ;; ') }
Report 'text-match' ($diff.Count -eq 0) $detail

# --- (3) excluded columns must not leak ---
$keepSet = @{}; foreach ($t in $expected) { $keepSet[$t] = $true }
$actualSet = @{}; foreach ($t in $actual) { $actualSet[$t] = $true }
$leaks = New-Object System.Collections.Generic.List[string]; $tested = 0
$allCols = @($rg.Dim.MinCol..$rg.Dim.MaxCol | Where-Object { $rg.Keep -notcontains $_ })
foreach ($c in $allCols) {
    $cl = ConvertTo-ColLetters $c
    for ($r = $rg.FirstRow; $r -le $rg.LastRow; $r++) {
        $t = Get-CellText $wb.Cells["$cl$r"] $wb
        if ($t -ne '' -and -not $keepSet.ContainsKey($t)) {
            $tested++
            if ($actualSet.ContainsKey($t)) { $leaks.Add("$cl$r '$t'") }
        }
    }
}
Report 'excluded-columns-absent' ($leaks.Count -eq 0) "$tested distinct excluded-column texts checked$(if ($leaks.Count) { '; leaked: ' + (($leaks | Select-Object -First 3) -join ', ') })"

# --- (4) alignment of non-empty cells ---
$actualAlign = @($htmlCells | Where-Object { $_.Text -ne '' } | ForEach-Object { "$($_.Ha)/$($_.Va)" })
$ea = @($expectedAlign | Group-Object -NoElement | ForEach-Object { "$($_.Name)|$($_.Count)" } | Sort-Object)
$aa = @($actualAlign | Group-Object -NoElement | ForEach-Object { "$($_.Name)|$($_.Count)" } | Sort-Object)
$adiff = @(Compare-Object $ea $aa)
Report 'alignment-match' ($adiff.Count -eq 0) ("workbook: " + (($ea | ForEach-Object { $_.Replace('|', ' x') }) -join ', ') + $(if ($adiff.Count) { ' | HTML: ' + (($aa | ForEach-Object { $_.Replace('|', ' x') }) -join ', ') }))

# --- (4b) fill colours: every fill of the range must appear in the CSS, exact or lightened as requested ---
$fillsSeen = @{}
for ($r = $rg.FirstRow; $r -le $rg.LastRow; $r++) {
    foreach ($cl in $rg.ColLetters) {
        $node = $wb.Cells["$cl$r"]
        if (-not $node) { continue }
        $fh = (Get-CellXf $node $wb).FillHex
        if ($fh) { $fillsSeen[$fh] = $true }
    }
}
$fillMissing = New-Object System.Collections.Generic.List[string]; $fillChecked = 0
foreach ($fh in $fillsSeen.Keys) {
    if ($o.fillRoles.ContainsKey($fh) -and @('hd', 'due', 'off', 'none') -contains $o.fillRoles[$fh]) { continue }
    $fillChecked++
    $shown = $fh
    if ("$($o.fillStyle)" -ne 'exact') { $shown = Get-Lightened $fh 0.6 }
    if ($htmlText -notmatch ('background:#' + $shown)) { $fillMissing.Add("#$fh (expected #$shown)") }
}
Report 'fills-shown' ($fillMissing.Count -eq 0) "$fillChecked fill colour(s) checked, fillStyle=$($o.fillStyle)$(if ($fillMissing.Count) { '; missing: ' + ($fillMissing -join ', ') })"
# --- (5) direction ---
$sv = $wb.Sheet.SelectSingleNode('//m:sheetViews/m:sheetView', $wb.Ns)
$expectedDir = "$($o.direction)"
if ($expectedDir -eq 'auto') { if ($sv -and (@('1', 'true') -contains $sv.GetAttribute('rightToLeft'))) { $expectedDir = 'rtl' } else { $expectedDir = 'ltr' } }
$htmlDir = [regex]::Match($htmlText, '<html[^>]*\bdir="(\w+)"').Groups[1].Value
Report 'direction' ($htmlDir -eq $expectedDir) "html dir=$htmlDir, expected $expectedDir"

# --- (6) PDF ---
if (-not $SkipPdf) {
    if (-not (Test-Path -LiteralPath $o.pdf)) { Report 'pdf-exists' $false $o.pdf }
    else {
        $info = Get-PdfInfo $o.pdf
        Report 'pdf-one-page' ($info.Pages -eq 1) "$($info.Pages) page(s)"
        $long = [Math]::Max($info.Width, $info.Height); $short = [Math]::Min($info.Width, $info.Height)
        $isA4 = ([Math]::Abs($long - 841.89) -le 2) -and ([Math]::Abs($short - 595.28) -le 2)
        $pdfOri = 'portrait'; if ($info.Width -gt $info.Height) { $pdfOri = 'landscape' }
        $htmlOri = [regex]::Match($htmlText, 'size:A4 (portrait|landscape)').Groups[1].Value
        Report 'pdf-a4' $isA4 ("{0:0.#} x {1:0.#} pt" -f $info.Width, $info.Height)
        Report 'pdf-orientation' ($pdfOri -eq $htmlOri) "pdf $pdfOri, html asks $htmlOri"
        $fresh = (Get-Item -LiteralPath $o.pdf).LastWriteTime -ge (Get-Item -LiteralPath $o.out).LastWriteTime.AddSeconds(-2)
        Report 'pdf-not-older-than-html' $fresh 'rerun Export-A4Pdf.ps1 if this fails'
    }
}

# --- (7) print layout: no cell text wider than its cell, table not wider than the printable width ---
# The PDF fit only checks the page count, so nowrap text (dates) can spill into the next column unnoticed.
# Renders a copy of the page in headless Edge/Chrome with the print rules applied at the printable width.
if (-not $SkipPdf) {
    $browser = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
        "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
        "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
    $pg = [regex]::Match($htmlText, '@page\{size:A4 (portrait|landscape);margin:([0-9.]+)mm\}')
    if (-not $browser) { Report 'print-no-overflow' $false 'neither Edge nor Chrome was found to render the page' }
    elseif (-not $pg.Success) { Report 'print-no-overflow' $false 'no @page token in the HTML; rebuild it' }
    else {
        $paperW = 210; if ($pg.Groups[1].Value -eq 'landscape') { $paperW = 297 }
        $printW = ($paperW - 2 * [double]::Parse($pg.Groups[2].Value, $script:Inv)).ToString('0.##', $script:Inv)
        $probe = '<style>.page{width:' + $printW + 'mm}</style><script>addEventListener("load",function(){' +
            'var out=[];document.querySelectorAll("td,th").forEach(function(c){if(c.scrollWidth>c.clientWidth+1)out.push(c.textContent.trim()+" ("+c.scrollWidth+">"+c.clientWidth+"px)")});' +
            'var t=document.querySelector("table"),p=document.querySelector(".page");if(t.offsetWidth>p.clientWidth+1)out.unshift("table ("+t.offsetWidth+">"+p.clientWidth+"px)");' +
            'var d=document.createElement("pre");d.id="overflow-probe";d.textContent=out.length+"|"+out.slice(0,3).join("; ");document.body.appendChild(d)})</script>'
        $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('xlsx-to-a4-verify-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Force -Path $tmp | Out-Null
        try {
            $f = Join-Path $tmp 'probe.html'
            [System.IO.File]::WriteAllText($f, $htmlText.Replace('@media print{', '@media all{').Replace('</body>', $probe + '</body>'), (New-Object System.Text.UTF8Encoding($false)))
            $dump = Join-Path $tmp 'dom.txt'
            $argText = '--headless=new --disable-gpu --virtual-time-budget=3000 --user-data-dir="{0}" --dump-dom "{1}"' -f (Join-Path $tmp 'profile'), ([System.Uri]$f).AbsoluteUri
            Start-Process -FilePath $browser -ArgumentList $argText -Wait -WindowStyle Hidden -RedirectStandardOutput $dump
            $m = [regex]::Match([System.IO.File]::ReadAllText($dump, [System.Text.Encoding]::UTF8), '<pre id="overflow-probe">(\d+)\|(.*?)</pre>', 'Singleline')
            if (-not $m.Success) { Report 'print-no-overflow' $false 'the browser returned no measurement' }
            elseif ($m.Groups[1].Value -eq '0') { Report 'print-no-overflow' $true "no cell or table overflow at ${printW} mm print width" }
            else { Report 'print-no-overflow' $false ("$($m.Groups[1].Value) overflow(s) at ${printW} mm print width, e.g. " + [System.Net.WebUtility]::HtmlDecode($m.Groups[2].Value)) }
        }
        finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

if ($script:fails -eq 0) { Write-Output "VERIFY PASSED ($($script:checks) checks)"; exit 0 }
Write-Output "VERIFY FAILED ($($script:fails) of $($script:checks) checks)"
exit 1
