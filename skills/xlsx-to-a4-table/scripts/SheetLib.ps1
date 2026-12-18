# SheetLib.ps1 -- shared xlsx helpers, dot-sourced by Convert-SheetToA4.ps1 and Verify-Output.ps1.
# Reads an .xlsx directly (it is a zip of XML): no Excel, no Python, no installs.
# Keep this file ASCII-only: Windows PowerShell 5.1 misreads UTF-8 without a BOM.

Add-Type -AssemblyName System.IO.Compression
$script:Inv = [System.Globalization.CultureInfo]::InvariantCulture

# ---------- references ----------

function ConvertTo-ColIndex([string]$Letters) {
    $n = 0
    foreach ($ch in $Letters.ToUpper().ToCharArray()) { $n = $n * 26 + ([int][char]$ch - 64) }
    $n
}

function ConvertTo-ColLetters([int]$Index) {
    $s = ''
    while ($Index -gt 0) {
        $m = ($Index - 1) % 26
        $s = [string][char](65 + $m) + $s
        $Index = [int][Math]::Floor(($Index - 1) / 26)
    }
    $s
}

function Split-Ref([string]$Ref) {
    if ($Ref -notmatch '^\$?([A-Za-z]+)\$?(\d+)$') { throw "Bad cell reference '$Ref'" }
    @{ Col = (ConvertTo-ColIndex $Matches[1]); Row = [int]$Matches[2] }
}

# "A,D-I" style specs: each item is a letter or a range such as D-I / D:I.
function Expand-ColumnSpec($Spec) {
    $out = New-Object System.Collections.Generic.List[int]
    foreach ($item in @($Spec)) {
        $t = ("$item").Trim().ToUpper()
        if ($t -match '^([A-Z]+)\s*[-:]\s*([A-Z]+)$') {
            $a = ConvertTo-ColIndex $Matches[1]; $b = ConvertTo-ColIndex $Matches[2]
            if ($b -lt $a) { throw "Column range '$item' runs backwards" }
            for ($i = $a; $i -le $b; $i++) { $out.Add($i) }
        }
        elseif ($t -match '^[A-Z]+$') { $out.Add((ConvertTo-ColIndex $t)) }
        elseif ($t -ne '') { throw "Bad column spec '$item'" }
    }
    $sorted = @($out | Sort-Object -Unique)
    $sorted
}

# ---------- colours ----------

function ConvertTo-Hsl([string]$Hex) {
    $r = [Convert]::ToInt32($Hex.Substring(0, 2), 16) / 255.0
    $g = [Convert]::ToInt32($Hex.Substring(2, 2), 16) / 255.0
    $b = [Convert]::ToInt32($Hex.Substring(4, 2), 16) / 255.0
    $max = [Math]::Max($r, [Math]::Max($g, $b)); $min = [Math]::Min($r, [Math]::Min($g, $b))
    $l = ($max + $min) / 2
    if ($max -eq $min) { $h = 0.0; $s = 0.0 }
    else {
        $d = $max - $min
        if ($l -gt 0.5) { $s = $d / (2 - $max - $min) } else { $s = $d / ($max + $min) }
        if ($max -eq $r) {
            $h = ($g - $b) / $d
            if ($g -lt $b) { $h += 6 }
        }
        elseif ($max -eq $g) { $h = ($b - $r) / $d + 2 }
        else { $h = ($r - $g) / $d + 4 }
        $h = $h / 6
    }
    @{ H = $h; S = $s; L = $l }
}

function Get-HueChannel([double]$p, [double]$q, [double]$t) {
    if ($t -lt 0) { $t += 1 }
    if ($t -gt 1) { $t -= 1 }
    if ($t -lt (1 / 6.0)) { return $p + ($q - $p) * 6 * $t }
    if ($t -lt 0.5) { return $q }
    if ($t -lt (2 / 3.0)) { return $p + ($q - $p) * ((2 / 3.0) - $t) * 6 }
    $p
}

function ConvertFrom-Hsl([double]$H, [double]$S, [double]$L) {
    if ($S -eq 0) { $r = $L; $g = $L; $b = $L }
    else {
        if ($L -lt 0.5) { $q = $L * (1 + $S) } else { $q = $L + $S - $L * $S }
        $p = 2 * $L - $q
        $r = Get-HueChannel $p $q ($H + 1 / 3.0)
        $g = Get-HueChannel $p $q $H
        $b = Get-HueChannel $p $q ($H - 1 / 3.0)
    }
    '{0:X2}{1:X2}{2:X2}' -f [int][Math]::Round($r * 255), [int][Math]::Round($g * 255), [int][Math]::Round($b * 255)
}

# Excel's tint: positive lightens toward white, negative darkens toward black (in HLS space).
function Set-Tint([string]$Hex, [double]$Tint) {
    if ($Tint -eq 0) { return $Hex }
    $c = ConvertTo-Hsl $Hex
    if ($Tint -lt 0) { $l = $c.L * (1 + $Tint) } else { $l = $c.L * (1 - $Tint) + $Tint }
    ConvertFrom-Hsl $c.H $c.S $l
}

# Mix a colour toward white; Amount 0 = unchanged, 1 = white.
function Get-Lightened([string]$Hex, [double]$Amount) {
    $out = ''
    foreach ($i in 0, 2, 4) {
        $v = [Convert]::ToInt32($Hex.Substring($i, 2), 16)
        $out += '{0:X2}' -f [int][Math]::Round($v + (255 - $v) * $Amount)
    }
    $out
}

function Get-Luminance([string]$Hex) {
    $r = [Convert]::ToInt32($Hex.Substring(0, 2), 16)
    $g = [Convert]::ToInt32($Hex.Substring(2, 2), 16)
    $b = [Convert]::ToInt32($Hex.Substring(4, 2), 16)
    (0.299 * $r + 0.587 * $g + 0.114 * $b) / 255.0
}

# Returns an RRGGBB string, or $null when the colour cannot be resolved (indexed/auto).
function Resolve-Color($Node, $Theme) {
    if (-not $Node) { return $null }
    if ($Node.HasAttribute('rgb')) {
        $v = $Node.GetAttribute('rgb')
        return $v.Substring($v.Length - 6).ToUpper()
    }
    if ($Node.HasAttribute('theme')) {
        $i = [int]$Node.GetAttribute('theme')
        if ($i -ge @($Theme).Count) { return $null }
        $tint = 0.0
        if ($Node.HasAttribute('tint')) { $tint = [double]::Parse($Node.GetAttribute('tint'), $script:Inv) }
        return (Set-Tint $Theme[$i] $tint)
    }
    $null
}

# ---------- number and date formats ----------

# Kind: general | date | number | unsupported. Net is a .NET custom date format.
function Get-FormatInfo([int]$Id, [string]$Code, [string]$DateOverride) {
    $info = [pscustomobject]@{ Kind = 'general'; Net = ''; Dec = 0; Thousands = $false; Pct = $false; Pre = ''; Post = ''; Code = $Code; Id = $Id }
    $builtinNum = @{ 1 = '0'; 2 = '0.00'; 3 = '#,##0'; 4 = '#,##0.00'; 9 = '0%'; 10 = '0.00%' }
    $builtinDate = @{ 14 = 'dd/MM/yyyy'; 15 = 'dd-MMM-yy'; 16 = 'dd-MMM'; 17 = 'MMM-yy'; 22 = 'dd/MM/yyyy HH:mm' }
    if ($Id -eq 0 -or $Id -eq 49) { return $info }
    if ($builtinDate.ContainsKey($Id)) {
        $info.Kind = 'date'; $info.Net = $builtinDate[$Id]; $info.Code = "builtin $Id"
        if ($DateOverride) { $info.Net = $DateOverride }
        return $info
    }
    if ($builtinNum.ContainsKey($Id)) { $Code = $builtinNum[$Id]; $info.Code = $Code }
    if (-not $Code) { $info.Kind = 'unsupported'; $info.Code = "numFmtId $Id"; return $info }

    $c = $Code.Split(';')[0]
    if ($c -match '^(?i)general$' -or $c -eq '@') { return $info }
    $c = [regex]::Replace($c, '\[\$-?[0-9A-Fa-f]*\]', '')
    $c = [regex]::Replace($c, '\[\$([^\]-]+)(?:-[^\]]*)?\]', '$1')
    $c = [regex]::Replace($c, '(?i)\[(Black|Blue|Cyan|Green|Magenta|Red|White|Yellow)\]', '')
    $c = [regex]::Replace($c, '[_*].', '')
    if ($c -match '\[') { $info.Kind = 'unsupported'; return $info }

    $plain = [regex]::Replace($c, '"[^"]*"|\\.', '')
    if ($plain -match '[yYdD]' -and $plain -notmatch '[0#?hHsS]') {
        $sb = New-Object System.Text.StringBuilder
        $i = 0
        while ($i -lt $c.Length) {
            $ch = $c.Substring($i, 1)
            if ($ch -eq '"') {
                $j = $c.IndexOf('"', $i + 1); if ($j -lt 0) { $j = $c.Length }
                [void]$sb.Append("'" + $c.Substring($i + 1, $j - $i - 1) + "'"); $i = $j + 1; continue
            }
            if ($ch -eq '\') {
                if ($i + 1 -lt $c.Length) { [void]$sb.Append("'" + $c.Substring($i + 1, 1) + "'") }
                $i += 2; continue
            }
            $lc = $ch.ToLower()
            if ($lc -eq 'y' -or $lc -eq 'm' -or $lc -eq 'd') {
                $j = $i
                while ($j -lt $c.Length -and $c.Substring($j, 1).ToLower() -eq $lc) { $j++ }
                $n = $j - $i
                if ($lc -eq 'y') { if ($n -le 2) { [void]$sb.Append('yy') } else { [void]$sb.Append('yyyy') } }
                elseif ($lc -eq 'm') { [void]$sb.Append(('M' * [Math]::Min($n, 4))) }
                else { [void]$sb.Append(('d' * [Math]::Min($n, 4))) }
                $i = $j; continue
            }
            if ('/-.: ,'.Contains($ch)) { [void]$sb.Append($ch) } else { [void]$sb.Append("'" + $ch + "'") }
            $i++
        }
        $net = $sb.ToString()
        if ($net.Length -eq 1) { $net = '%' + $net }
        $info.Kind = 'date'; $info.Net = $net
        if ($DateOverride) { $info.Net = $DateOverride }
        return $info
    }

    $lit = [regex]::Replace($c, '"([^"]*)"', '$1')
    $lit = [regex]::Replace($lit, '\\(.)', '$1')
    if ($lit -match '^(?<pre>[^#0?.,%]*?)(?<int>[#0?,]+)(?:\.(?<dec>[0#?]+))?(?<pct>%)?(?<post>[^#0?.,%]*)$') {
        $info.Kind = 'number'
        $info.Pre = $Matches['pre']; $info.Post = $Matches['post']
        $info.Thousands = $Matches['int'].Contains(',')
        $info.Pct = [bool]$Matches['pct']
        if ($Matches['dec']) { $info.Dec = $Matches['dec'].Length }
        return $info
    }
    $info.Kind = 'unsupported'
    $info
}

function Format-NumberValue([double]$Value, $Fmt, $Epoch) {
    if ($Fmt.Kind -eq 'date') { return $Epoch.AddDays($Value).ToString($Fmt.Net, $script:Inv) }
    if ($Fmt.Kind -eq 'number') {
        $v = $Value
        if ($Fmt.Pct) { $v = $v * 100 }
        $spec = 'F'
        if ($Fmt.Thousands) { $spec = 'N' }
        $pct = ''
        if ($Fmt.Pct) { $pct = '%' }
        return $Fmt.Pre + $v.ToString($spec + $Fmt.Dec, $script:Inv) + $pct + $Fmt.Post
    }
    $Value.ToString('G11', $script:Inv)
}

# ---------- workbook ----------

function New-XmlPart([string]$Text) {
    $doc = New-Object System.Xml.XmlDocument
    $doc.LoadXml($Text)
    $ns = New-Object System.Xml.XmlNamespaceManager($doc.NameTable)
    $ns.AddNamespace('m', 'http://schemas.openxmlformats.org/spreadsheetml/2006/main')
    $ns.AddNamespace('r', 'http://schemas.openxmlformats.org/officeDocument/2006/relationships')
    $ns.AddNamespace('pr', 'http://schemas.openxmlformats.org/package/2006/relationships')
    $ns.AddNamespace('a', 'http://schemas.openxmlformats.org/drawingml/2006/main')
    @{ Doc = $doc; Ns = $ns }
}

function Read-ZipText($Zip, [string]$Name, [switch]$Optional) {
    $entry = $Zip.GetEntry($Name)
    if (-not $entry) {
        if ($Optional) { return $null }
        throw "Part '$Name' not found in the workbook"
    }
    $reader = New-Object System.IO.StreamReader($entry.Open(), [System.Text.Encoding]::UTF8)
    try { $reader.ReadToEnd() } finally { $reader.Dispose() }
}

function Resolve-PartPath([string]$Base, [string]$Target) {
    if ($Target.StartsWith('/')) { return $Target.TrimStart('/') }
    $parts = New-Object System.Collections.ArrayList
    foreach ($p in ($Base + '/' + $Target).Split('/')) {
        if ($p -eq '' -or $p -eq '.') { continue }
        if ($p -eq '..') { if ($parts.Count) { $parts.RemoveAt($parts.Count - 1) }; continue }
        [void]$parts.Add($p)
    }
    $parts -join '/'
}

function Test-FlagNode($Node) {
    if (-not $Node) { return $false }
    if ($Node.HasAttribute('val')) { return -not (@('0', 'false') -contains $Node.GetAttribute('val').ToLower()) }
    $true
}

function Read-Styles($Part, $Theme, [string]$DateOverride) {
    $ns = $Part.Ns; $doc = $Part.Doc
    $codes = @{}
    foreach ($nf in $doc.SelectNodes('//m:numFmts/m:numFmt', $ns)) { $codes[[int]$nf.GetAttribute('numFmtId')] = $nf.GetAttribute('formatCode') }
    $fills = New-Object System.Collections.ArrayList
    foreach ($f in $doc.SelectNodes('//m:fills/m:fill', $ns)) {
        $hex = $null
        $fg = $f.SelectSingleNode('m:patternFill[@patternType="solid"]/m:fgColor', $ns)
        if ($fg) { $hex = Resolve-Color $fg $Theme }
        [void]$fills.Add($hex)
    }
    $fonts = New-Object System.Collections.ArrayList
    foreach ($f in $doc.SelectNodes('//m:fonts/m:font', $ns)) {
        $hex = Resolve-Color ($f.SelectSingleNode('m:color', $ns)) $Theme
        [void]$fonts.Add(@{ Bold = (Test-FlagNode $f.SelectSingleNode('m:b', $ns)); Italic = (Test-FlagNode $f.SelectSingleNode('m:i', $ns)); Hex = $hex })
    }
    $xfs = New-Object System.Collections.ArrayList
    foreach ($xf in $doc.SelectNodes('//m:cellXfs/m:xf', $ns)) {
        $al = $xf.SelectSingleNode('m:alignment', $ns)
        $ha = 'general'; $va = 'bottom'; $wrap = $false
        if ($al) {
            if ($al.HasAttribute('horizontal')) { $ha = $al.GetAttribute('horizontal') }
            if ($al.HasAttribute('vertical')) { $va = $al.GetAttribute('vertical') }
            $wrap = ($al.GetAttribute('wrapText') -eq '1' -or $al.GetAttribute('wrapText') -eq 'true')
        }
        $numId = 0
        if ($xf.HasAttribute('numFmtId')) { $numId = [int]$xf.GetAttribute('numFmtId') }
        $code = $null
        if ($codes.ContainsKey($numId)) { $code = $codes[$numId] }
        $fillIdx = 0; if ($xf.HasAttribute('fillId')) { $fillIdx = [int]$xf.GetAttribute('fillId') }
        $fontIdx = 0; if ($xf.HasAttribute('fontId')) { $fontIdx = [int]$xf.GetAttribute('fontId') }
        $font = $fonts[$fontIdx]
        [void]$xfs.Add([pscustomobject]@{
                Fmt = (Get-FormatInfo $numId $code $DateOverride)
                FillHex = $fills[$fillIdx]
                Ha = $ha; Va = $va; Wrap = $wrap
                Bold = $font.Bold; Italic = $font.Italic; FontHex = $font.Hex
            })
    }
    $xfs
}

# Loads everything needed from one worksheet. Safe while Excel has the file open (shared read).
function Read-Workbook([string]$Path, $Sheet = 1, [string]$DateOverride = '') {
    $fs = New-Object System.IO.FileStream($Path, 'Open', 'Read', 'ReadWrite')
    $zip = New-Object System.IO.Compression.ZipArchive($fs, 'Read')
    try {
        $wb = New-XmlPart (Read-ZipText $zip 'xl/workbook.xml')
        $rels = New-XmlPart (Read-ZipText $zip 'xl/_rels/workbook.xml.rels')
        $sheetNodes = @($wb.Doc.SelectNodes('//m:sheets/m:sheet', $wb.Ns))
        $names = @($sheetNodes | ForEach-Object { $_.GetAttribute('name') })
        $idx = -1
        if ("$Sheet" -match '^\d+$') { $idx = [int]"$Sheet" - 1 }
        else { for ($i = 0; $i -lt $names.Count; $i++) { if ($names[$i] -ieq "$Sheet") { $idx = $i } } }
        if ($idx -lt 0 -or $idx -ge $names.Count) { throw ("Sheet '$Sheet' not found. Sheets: " + ($names -join ', ')) }
        $rid = $sheetNodes[$idx].GetAttribute('id', 'http://schemas.openxmlformats.org/officeDocument/2006/relationships')
        $rel = $rels.Doc.SelectSingleNode("//pr:Relationship[@Id='$rid']", $rels.Ns)
        if (-not $rel) { throw "Relationship $rid not found for sheet '$($names[$idx])'" }
        $sheetPath = Resolve-PartPath 'xl' $rel.GetAttribute('Target')
        $sheetPart = New-XmlPart (Read-ZipText $zip $sheetPath)

        $slash = $sheetPath.LastIndexOf('/')
        $relPath = $sheetPath.Substring(0, $slash) + '/_rels/' + $sheetPath.Substring($slash + 1) + '.rels'
        $sheetRelText = Read-ZipText $zip $relPath -Optional
        $sheetRelTypes = @()
        if ($sheetRelText) {
            $sr = New-XmlPart $sheetRelText
            $sheetRelTypes = @($sr.Doc.SelectNodes('//pr:Relationship', $sr.Ns) | ForEach-Object { $_.GetAttribute('Type').Substring($_.GetAttribute('Type').LastIndexOf('/') + 1) })
        }

        $theme = @()
        $themeText = Read-ZipText $zip 'xl/theme/theme1.xml' -Optional
        if ($themeText) {
            $t = New-XmlPart $themeText
            foreach ($nm in 'lt1', 'dk1', 'lt2', 'dk2', 'accent1', 'accent2', 'accent3', 'accent4', 'accent5', 'accent6', 'hlink', 'folHlink') {
                $node = $t.Doc.SelectSingleNode("//a:clrScheme/a:$nm/*", $t.Ns)
                $hex = '000000'
                if ($node) {
                    if ($node.LocalName -eq 'srgbClr') { $hex = $node.GetAttribute('val') }
                    elseif ($node.HasAttribute('lastClr')) { $hex = $node.GetAttribute('lastClr') }
                }
                $theme += $hex.ToUpper()
            }
        }

        $strings = New-Object System.Collections.Generic.List[string]
        $richCount = 0
        $ssText = Read-ZipText $zip 'xl/sharedStrings.xml' -Optional
        if ($ssText) {
            $ss = New-XmlPart $ssText
            foreach ($si in $ss.Doc.SelectNodes('//m:sst/m:si', $ss.Ns)) {
                $strings.Add((($si.SelectNodes('m:t|m:r/m:t', $ss.Ns) | ForEach-Object { $_.InnerText }) -join ''))
                if ($si.SelectSingleNode('m:r', $ss.Ns)) { $richCount++ }
            }
        }

        $stylesPart = New-XmlPart (Read-ZipText $zip 'xl/styles.xml')
        $xfs = Read-Styles $stylesPart $theme $DateOverride

        $printArea = $null
        foreach ($dn in $wb.Doc.SelectNodes('//m:definedNames/m:definedName[@name="_xlnm.Print_Area"]', $wb.Ns)) {
            if (-not $dn.HasAttribute('localSheetId') -or [int]$dn.GetAttribute('localSheetId') -eq $idx) { $printArea = $dn.InnerText }
        }
        $wbPr = $wb.Doc.SelectSingleNode('//m:workbookPr', $wb.Ns)
        $epoch = [datetime]'1899-12-30'
        if ($wbPr -and (@('1', 'true') -contains $wbPr.GetAttribute('date1904'))) { $epoch = [datetime]'1904-01-01' }
    }
    finally { $zip.Dispose(); $fs.Dispose() }

    $cells = @{}
    foreach ($c in $sheetPart.Doc.SelectNodes('//m:sheetData/m:row/m:c', $sheetPart.Ns)) { $cells[$c.GetAttribute('r')] = $c }

    [pscustomobject]@{
        Path = $Path; SheetNames = $names; SheetName = $names[$idx]; SheetIndex = $idx
        Sheet = $sheetPart.Doc; Ns = $sheetPart.Ns; Cells = $cells
        Strings = $strings; RichStrings = $richCount; Xfs = $xfs; Theme = $theme
        SheetRelTypes = $sheetRelTypes; PrintArea = $printArea; Epoch = $epoch
    }
}

# Text of one cell as it should appear on the page (dates/numbers formatted, strings resolved).
function Get-CellText($Node, $Wb) {
    if (-not $Node) { return '' }
    $t = $Node.GetAttribute('t')
    if ($t -eq 'inlineStr') { return (($Node.SelectNodes('m:is//m:t', $Wb.Ns) | ForEach-Object { $_.InnerText }) -join '') }
    $vNode = $Node.SelectSingleNode('m:v', $Wb.Ns)
    if (-not $vNode) { return '' }
    $v = $vNode.InnerText
    if ($t -eq 's') { return $Wb.Strings[[int]$v] }
    if ($t -eq 'b') { if ($v -eq '1') { return 'TRUE' } else { return 'FALSE' } }
    if ($t -eq 'e' -or $t -eq 'str') { return $v }
    $sIdx = 0
    if ($Node.HasAttribute('s')) { $sIdx = [int]$Node.GetAttribute('s') }
    $d = 0.0
    if (-not [double]::TryParse($v, [System.Globalization.NumberStyles]::Float, $script:Inv, [ref]$d)) { return $v }
    Format-NumberValue $d $Wb.Xfs[$sIdx].Fmt $Wb.Epoch
}

function Get-CellXf($Node, $Wb) {
    $sIdx = 0
    if ($Node -and $Node.HasAttribute('s')) { $sIdx = [int]$Node.GetAttribute('s') }
    $Wb.Xfs[$sIdx]
}

# Excel alignment -> CSS. Shared so the builder and the verifier agree on what "as defined in the xlsx" means.
$script:VaCss = @{ center = 'middle'; top = 'top'; bottom = 'bottom'; justify = 'middle'; distributed = 'middle' }
$script:HaCss = @{ center = 'center'; left = 'left'; right = 'right'; general = 'start'; fill = 'center'; justify = 'center'; centerContinuous = 'center'; distributed = 'center' }
function Get-CssAlignment($Xf) {
    $ha = $script:HaCss[$Xf.Ha]; if (-not $ha) { $ha = 'center' }
    $va = $script:VaCss[$Xf.Va]; if (-not $va) { $va = 'middle' }
    @{ Ha = $ha; Va = $va }
}

# Resolves the requested range (defaults: the sheet's used range) into column indexes and rows.
function Get-RangeSpec($O, $Wb) {
    $dim = @{ MinCol = 1; MinRow = 1; MaxCol = 1; MaxRow = 1 }
    $dimNode = $Wb.Sheet.SelectSingleNode('//m:dimension', $Wb.Ns)
    if ($dimNode) {
        $parts = $dimNode.GetAttribute('ref').Split(':')
        $a = Split-Ref $parts[0]; $b = $a
        if ($parts.Count -gt 1) { $b = Split-Ref $parts[1] }
        $dim = @{ MinCol = $a.Col; MinRow = $a.Row; MaxCol = $b.Col; MaxRow = $b.Row }
    }
    $keep = @(Expand-ColumnSpec $O.columns)
    if ($keep.Count -eq 0) { $keep = @($dim.MinCol..$dim.MaxCol) }
    $first = $dim.MinRow; if ([int]$O.firstRow -gt 0) { $first = [int]$O.firstRow }
    $last = $dim.MaxRow; if ([int]$O.lastRow -gt 0) { $last = [int]$O.lastRow }
    if ($last -lt $first) { throw "lastRow ($last) is before firstRow ($first)" }
    $hdr = [int]$O.headerRows
    if ($hdr -lt 0 -or $hdr -ge ($last - $first + 1)) { throw "headerRows ($hdr) must be between 0 and the number of rows minus one" }
    [pscustomobject]@{
        Keep = $keep; ColLetters = @($keep | ForEach-Object { ConvertTo-ColLetters $_ })
        FirstRow = $first; LastRow = $last; HeaderRows = $hdr; HeaderEnd = $first + $hdr - 1; Dim = $dim
    }
}

# Page count, page size (pt) of the first page, from the raw PDF. Cross-checks /Type /Page against /Count.
function Get-PdfInfo([string]$Path) {
    $txt = [System.Text.Encoding]::GetEncoding('latin1').GetString([System.IO.File]::ReadAllBytes($Path))
    $pages = ([regex]::Matches($txt, '/Type\s*/Page(?!s)')).Count
    $count = -1
    $cm = [regex]::Match($txt, '/Type\s*/Pages\s*/Count\s+(\d+)')
    if ($cm.Success) { $count = [int]$cm.Groups[1].Value }
    $mb = [regex]::Match($txt, '/MediaBox\s*\[\s*([0-9.]+)\s+([0-9.]+)\s+([0-9.]+)\s+([0-9.]+)\s*\]')
    $w = 0.0; $h = 0.0
    if ($mb.Success) { $w = [double]::Parse($mb.Groups[3].Value, $script:Inv); $h = [double]::Parse($mb.Groups[4].Value, $script:Inv) }
    if ($count -ge 0 -and $count -ne $pages) { throw "PDF page-count cross-check failed: $pages page objects vs /Count $count" }
    [pscustomobject]@{ Pages = $pages; Width = $w; Height = $h }
}

# Reads and validates the options file; relative paths resolve against the options file's folder.
function Read-Options([string]$OptionsPath) {
    $OptionsPath = (Resolve-Path -LiteralPath $OptionsPath).Path
    $dir = Split-Path -Parent $OptionsPath
    $raw = [System.IO.File]::ReadAllText($OptionsPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
    $known = 'xlsx', 'out', 'pdf', 'sheet', 'columns', 'firstRow', 'lastRow', 'headerRows', 'direction', 'lang', 'dateFormat',
    'title', 'heading', 'notes', 'pdfHeader', 'pdfFooter', 'orientation', 'density', 'fillStyle', 'printPt', 'minPt', 'fallback', 'fillRoles', 'fillBorrow', 'backup'
    foreach ($p in $raw.PSObject.Properties) {
        if ($known -notcontains $p.Name) { throw "Unknown option '$($p.Name)'. Known options: $($known -join ', ')" }
    }
    $o = @{
        xlsx = ''; out = ''; pdf = ''; sheet = 1; columns = @(); firstRow = 0; lastRow = 0; headerRows = 1
        direction = 'auto'; lang = ''; dateFormat = ''; title = ''; heading = ''; notes = @(); pdfHeader = ''; pdfFooter = ''
        orientation = 'auto'; density = 'auto'; fillStyle = 'lightened'; printPt = 8.5; minPt = 6; fallback = 'warn'; fillRoles = @{}; fillBorrow = @{}; backup = $true
    }
    foreach ($p in $raw.PSObject.Properties) {
        if ($p.Name -eq 'fillRoles') {
            $m = @{}
            foreach ($q in $p.Value.PSObject.Properties) { $m[$q.Name.TrimStart('#').ToUpper()] = [string]$q.Value }
            $o.fillRoles = $m
        }
        elseif ($p.Name -eq 'fillBorrow') {
            $m = @{}
            foreach ($q in $p.Value.PSObject.Properties) { $m[$q.Name.ToUpper()] = ([string]$q.Value).ToUpper() }
            $o.fillBorrow = $m
        }
        else { $o[$p.Name] = $p.Value }
    }
    if (-not $o.xlsx) { throw "Option 'xlsx' is required" }
    $resolve = {
        param($p)
        if (-not $p) { return '' }
        if ([System.IO.Path]::IsPathRooted($p)) { return $p }
        [System.IO.Path]::GetFullPath((Join-Path $dir $p))
    }
    $o.xlsx = & $resolve $o.xlsx
    if (-not (Test-Path -LiteralPath $o.xlsx)) { throw "Workbook not found: $($o.xlsx)" }
    $stem = [System.IO.Path]::GetFileNameWithoutExtension($o.xlsx)
    $xdir = Split-Path -Parent $o.xlsx
    if ($o.out) { $o.out = & $resolve $o.out } else { $o.out = Join-Path $xdir ($stem + '.html') }
    if ($o.pdf) { $o.pdf = & $resolve $o.pdf } else { $o.pdf = Join-Path $xdir ($stem + '.pdf') }
    if (@('auto', 'rtl', 'ltr') -notcontains "$($o.direction)") { throw "direction must be auto, rtl or ltr" }
    if (@('auto', 'portrait', 'landscape') -notcontains "$($o.orientation)") { throw "orientation must be auto, portrait or landscape" }
    if (@('auto', 'normal', 'compact') -notcontains "$($o.density)") { throw "density must be auto, normal or compact" }
    if (@('lightened', 'exact') -notcontains "$($o.fillStyle)") { throw "fillStyle must be lightened or exact" }
    if (@('warn', 'stop', 'try-other-orientation') -notcontains "$($o.fallback)") { throw "fallback must be warn, stop or try-other-orientation" }
    $o.notes = @($o.notes)
    $o
}
