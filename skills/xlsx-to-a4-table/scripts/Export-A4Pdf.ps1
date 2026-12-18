<#
.SYNOPSIS
Prints the HTML built by Convert-SheetToA4.ps1 to a one-page A4 PDF, using the largest font that fits.

.DESCRIPTION
For each allowed orientation (options: orientation = auto | portrait | landscape) it finds the largest
print font size (0.25pt steps) at which headless Edge/Chrome produces exactly one page, then keeps the
orientation that allows the larger font. Two print layouts exist: "normal" (10 mm margins, roomy cells)
and "compact" (6 mm margins, tighter cell padding and line spacing). Option density: auto (default) tries
normal first and only tries compact when normal cannot reach minPt; normal / compact force one layout.
The winning layout, orientation and font size are written back into the HTML, so printing the HTML from a
browser matches the PDF. If even the best fit is below minPt the options' "fallback" decides: warn
(default), stop (exit code 2, nothing written), or try-other-orientation (for a fixed orientation: also
try the other one first).

Exit codes: 0 ok, 2 stopped because the table cannot reach minPt on one page, 1 any other error.
Keep this file ASCII-only: Windows PowerShell 5.1 misreads UTF-8 without a BOM.

.EXAMPLE
.\Export-A4Pdf.ps1 -Options .\options.json
#>
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Options)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'SheetLib.ps1')
$o = Read-Options $Options
if (-not (Test-Path -LiteralPath $o.out)) { throw "HTML not found: $($o.out). Run Convert-SheetToA4.ps1 -Build first." }

$candidates = @(
    "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
    "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe")
$browser = $candidates | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
if (-not $browser) { throw 'Neither Microsoft Edge nor Google Chrome was found; one is needed to print the PDF.' }

$work = Join-Path ([System.IO.Path]::GetTempPath()) ('xlsx-to-a4-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $work | Out-Null
$utf8 = New-Object System.Text.UTF8Encoding($false)
$html = [System.IO.File]::ReadAllText($o.out, [System.Text.Encoding]::UTF8)
if ($html -notmatch '--print-pt:[0-9.]+pt' -or $html -notmatch 'size:A4 (portrait|landscape);margin:[0-9.]+mm') { throw 'The HTML has no print tokens; rebuild it with Convert-SheetToA4.ps1 -Build.' }
if ($html -notmatch '--print-pad-y:') { throw 'The HTML was built by an older version of the converter (no layout tokens); rebuild it with Convert-SheetToA4.ps1 -Build.' }

# Print layouts. Margin is in mm; the others are CSS values written into the :root print tokens.
$profiles = @{
    normal  = @{ Margin = 10; PadY = '.12rem'; PadX = '.25rem'; Lh = '1.2'; Label = 'normal (10 mm margins)' }
    compact = @{ Margin = 6;  PadY = '.04rem'; PadX = '.12rem'; Lh = '1.1'; Label = 'compact (6 mm margins, tighter cell padding and line spacing)' }
}

function Set-PrintSettings([string]$Text, [string]$Orientation, [double]$Pt, [string]$Profile) {
    $p = $profiles[$Profile]
    $v = $Pt.ToString('0.##', $script:Inv)
    $root = ':root{--print-pt:' + $v + 'pt;--print-pad-y:' + $p.PadY + ';--print-pad-x:' + $p.PadX + ';--print-lh:' + $p.Lh + '}'
    $Text = [regex]::Replace($Text, ':root\{--print-pt:[^}]*\}', $root)
    [regex]::Replace($Text, '@page\{size:A4 (portrait|landscape);margin:[0-9.]+mm\}', ('@page{size:A4 ' + $Orientation + ';margin:' + $p.Margin + 'mm}'))
}

# Prints one HTML file to one PDF with the shared temporary browser profile; returns Get-PdfInfo.
function Invoke-Print([string]$HtmlPath, [string]$PdfPath) {
    if (Test-Path -LiteralPath $PdfPath) { Remove-Item -LiteralPath $PdfPath -Force }
    $url = ([System.Uri]$HtmlPath).AbsoluteUri
    $argText = '--headless=new --disable-gpu --no-pdf-header-footer --user-data-dir="{0}" --print-to-pdf="{1}" "{2}"' -f (Join-Path $work 'profile'), $PdfPath, $url
    Start-Process -FilePath $browser -ArgumentList $argText -Wait -WindowStyle Hidden
    $deadline = (Get-Date).AddSeconds(30); $last = -1
    while ((Get-Date) -lt $deadline) {
        if (Test-Path -LiteralPath $PdfPath) {
            $len = (Get-Item -LiteralPath $PdfPath).Length
            if ($len -gt 0 -and $len -eq $last) { break }
            $last = $len
        }
        Start-Sleep -Milliseconds 300
    }
    if (-not (Test-Path -LiteralPath $PdfPath)) { throw "The browser produced no PDF for $HtmlPath" }
    Get-PdfInfo $PdfPath
}

$trialNo = 0
function Test-Fits([string]$Orientation, [double]$Pt, [string]$Profile) {
    $script:trialNo++
    $f = Join-Path $work ("trial$($script:trialNo).html")
    [System.IO.File]::WriteAllText($f, (Set-PrintSettings $html $Orientation $Pt $Profile), $utf8)
    $info = Invoke-Print $f (Join-Path $work ("trial$($script:trialNo).pdf"))
    $info.Pages -eq 1
}

# Largest pt on a 0.25 grid in [4, 14] that fits on one page, or $null if even 4pt does not.
function Find-BestPt([string]$Orientation, [string]$Profile) {
    $floor = 4.0; $step = 0.25; $top = [int]((14.0 - $floor) / $step)
    if (-not (Test-Fits $Orientation $floor $Profile)) { return $null }
    $lo = 0; $hi = $top
    while ($lo -lt $hi) {
        $mid = [int][Math]::Ceiling(($lo + $hi) / 2.0)
        if (Test-Fits $Orientation ($floor + $mid * $step) $Profile) { $lo = $mid } else { $hi = $mid - 1 }
    }
    $floor + $lo * $step
}

function Get-Top($Best) { ($Best.Values | Where-Object { $null -ne $_ } | Measure-Object -Maximum).Maximum }

# Best size per orientation for one layout (with the try-other-orientation fallback when it applies).
function Measure-Profile([string]$Profile) {
    $best = @{}
    foreach ($ori in $orients) { $best[$ori] = Find-BestPt $ori $Profile }
    $top = Get-Top $best
    if (($null -eq $top -or $top -lt $minPt) -and "$($o.fallback)" -eq 'try-other-orientation' -and $orients.Count -eq 1) {
        $other = 'portrait'; if ($orients[0] -eq 'portrait') { $other = 'landscape' }
        $best[$other] = Find-BestPt $other $Profile
        $top = Get-Top $best
    }
    @{ Profile = $Profile; Best = $best; Top = $top }
}

function Format-Best($Best) {
    ($Best.GetEnumerator() | Sort-Object Name | ForEach-Object { if ($null -eq $_.Value) { "$($_.Name)=does-not-fit-even-at-4pt" } else { "$($_.Name)=$($_.Value.ToString('0.##', $script:Inv))pt" } }) -join ' '
}

try {
    $orients = @('portrait', 'landscape')
    if ("$($o.orientation)" -ne 'auto') { $orients = @("$($o.orientation)") }
    $minPt = [double]$o.minPt
    $density = "$($o.density)"

    $results = [ordered]@{}
    $first = 'normal'; if ($density -eq 'compact') { $first = 'compact' }
    $results[$first] = Measure-Profile $first
    if ($density -eq 'auto' -and ($null -eq $results['normal'].Top -or $results['normal'].Top -lt $minPt)) {
        $results['compact'] = Measure-Profile 'compact'
    }

    # Normal wins unless compact reaches a larger font.
    $chosenProfile = $first; $top = $results[$first].Top
    if ($results.Contains('compact') -and $first -eq 'normal') {
        $c = $results['compact'].Top
        if ($null -ne $c -and ($null -eq $top -or $c -gt $top)) { $chosenProfile = 'compact'; $top = $c }
    }
    $best = $results[$chosenProfile].Best

    $summary = ($results.Keys | ForEach-Object { $_ + '[' + (Format-Best $results[$_].Best) + ']' }) -join ' '
    Write-Output "FIT $summary (minPt=$minPt, fallback=$($o.fallback), density=$density)"

    $advice = New-Object System.Collections.Generic.List[string]
    $advice.Add('use fewer rows or columns')
    if ("$($o.orientation)" -ne 'auto' -and "$($o.fallback)" -ne 'try-other-orientation') { $advice.Add('try the other orientation') }
    if ($density -eq 'normal') { $advice.Add('allow the compact layout (density auto or compact)') }
    $advice.Add('accept a smaller minimum font')
    if ($null -eq $top) { Write-Output "EXPORT FAILED: the table does not fit one A4 page even at 4pt. Options: $($advice -join ', ')."; exit 2 }
    if ($top -lt $minPt -and "$($o.fallback)" -eq 'stop') {
        Write-Output "EXPORT STOPPED: best fit is $($top.ToString('0.##', $script:Inv))pt ($chosenProfile layout), below the minimum of ${minPt}pt. Nothing was written. Ask the user. Options: $($advice -join ', ')."
        exit 2
    }
    $chosen = ($best.GetEnumerator() | Where-Object { $_.Value -eq $top } | Sort-Object Name -Descending | Select-Object -First 1).Name
    if ($best.ContainsKey('portrait') -and $best['portrait'] -eq $top) { $chosen = 'portrait' }

    # Write the winning settings into the real HTML, then print the final PDF from it.
    $finalHtml = Set-PrintSettings $html $chosen $top $chosenProfile
    if ($finalHtml -ne $html) { [System.IO.File]::WriteAllText($o.out, $finalHtml, $utf8) }
    $tmpPdf = Join-Path $work 'final.pdf'
    $info = Invoke-Print $o.out $tmpPdf
    if ($info.Pages -ne 1) { throw "Final PDF has $($info.Pages) pages, expected 1" }
    $long = [Math]::Max($info.Width, $info.Height); $short = [Math]::Min($info.Width, $info.Height)
    if ([Math]::Abs($long - 841.89) -gt 2 -or [Math]::Abs($short - 595.28) -gt 2) { throw "PDF page size is $($info.Width) x $($info.Height) pt, not A4" }

    $backedUp = ''
    if (Test-Path -LiteralPath $o.pdf) {
        if ($o.backup) {
            $bdir = Join-Path (Split-Path -Parent $o.pdf) '_backup'
            New-Item -ItemType Directory -Force -Path $bdir | Out-Null
            $backedUp = Join-Path $bdir ([System.IO.Path]::GetFileNameWithoutExtension($o.pdf) + '-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.pdf')
            Copy-Item -LiteralPath $o.pdf -Destination $backedUp
        }
    }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $o.pdf) | Out-Null
    Copy-Item -LiteralPath $tmpPdf -Destination $o.pdf -Force

    Write-Output "EXPORT OK pdf=$($o.pdf)"
    Write-Output "pages=1 size=A4 $chosen font=$($top.ToString('0.##', $script:Inv))pt layout=$($profiles[$chosenProfile].Label) html_updated=$($finalHtml -ne $html)"
    if ($chosenProfile -eq 'compact' -and $density -eq 'auto') { Write-Output "NOTE: the normal layout reached only $(if ($null -eq $results['normal'].Top) { 'less than 4' } else { $results['normal'].Top.ToString('0.##', $script:Inv) })pt, below the minimum of ${minPt}pt, so the compact layout was used. Tell the user." }
    if ($backedUp) { Write-Output "previous PDF backed up to: $backedUp" }
    if ($top -lt $minPt) { Write-Output "WARN: font is $($top.ToString('0.##', $script:Inv))pt, below the requested minimum of ${minPt}pt." }
}
finally {
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
}
