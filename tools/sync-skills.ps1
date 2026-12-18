<#
.SYNOPSIS
  Mirror the published skills from ~/.claude/skills into this repository, then check them.

.DESCRIPTION
  One-way copy: the live skill folders are the source, the repository is the copy.
  After mirroring, two checks run over every published text file and the script exits 1 on any hit:
    1. Leak check  - personal paths, email, institution and course-code patterns
                     (Hebrew only under extras/, since xlsx-to-a4-table handles RTL text on purpose).
    2. Copy check  - any 8-word phrase shared with the built-in Claude skills on this machine.
  Review `git status` / `git diff` afterwards, then commit and push yourself.

.PARAMETER NoMirror
  Run only the checks, without copying (used to test the checks themselves).
#>
param([switch]$NoMirror)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$live = Join-Path $env:USERPROFILE '.claude\skills'

# name -> folder in this repository. Only these are ever copied.
$published = [ordered]@{
    'citation-verification'   = 'skills'
    'html-print-layout'       = 'skills'
    'math-lecture-qa'         = 'skills'
    'teaching-code-review'    = 'skills'
    'teaching-example-design' = 'skills'
    'xlsx-to-a4-table'        = 'skills'
    'dataviz-extras'          = 'extras'
    'pptx-extras'             = 'extras'
    'doctor-extras'           = 'extras'
}

if (-not $NoMirror) {
    foreach ($name in $published.Keys) {
        $src = Join-Path $live $name
        $dst = Join-Path $repo (Join-Path $published[$name] $name)
        if (-not (Test-Path (Join-Path $src 'SKILL.md'))) { throw "Missing live skill: $src" }
        robocopy $src $dst /MIR /XD __pycache__ /XF *.pyc /NFL /NDL /NJH /NJS /NP | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "robocopy failed for $name (exit $LASTEXITCODE)" }
        Write-Host "mirrored  $name -> $($published[$name])/$name"
    }
}

$textExt = '.md', '.txt', '.py', '.ps1', '.json', '.js', '.mjs', '.html', '.css', '.yml', '.yaml'
$files = foreach ($name in $published.Keys) {
    Get-ChildItem -Recurse -File (Join-Path $repo (Join-Path $published[$name] $name)) |
        Where-Object { $textExt -contains $_.Extension -and $_.Name -notmatch '^LICEN[SC]E' }
}

# 1. Leak check
$leakPatterns = @(
    '[A-Za-z]:[\\/]+Users[\\/]+',   # Windows home paths
    '/home/[a-z]', '/Users/[A-Za-z]',
    'Dropbox', 'OneDrive',
    '@gmail\.com',
    'Zachi(?! Shtain)',             # first name outside the author credit
    '\b0[1-9]\d{4}\b'                # six-digit course codes (0 then a non-zero digit)
)
# Patterns that would themselves reveal private details live outside the repository.
$privateFile = Join-Path $env:USERPROFILE '.claude\skill-publish\private-patterns.txt'
if (Test-Path $privateFile) {
    $leakPatterns += Get-Content $privateFile | Where-Object { $_ -and $_ -notmatch '^\s*#' }
} else {
    Write-Warning "No private pattern file at $privateFile; checking public patterns only."
}
$hebrew = '[{0}-{1}]' -f [char]0x0590, [char]0x05FF   # Hebrew block
$leaks = foreach ($f in $files) {
    $patterns = $leakPatterns
    if ($f.FullName -like "$repo\extras\*") { $patterns += $hebrew }
    $n = 0
    foreach ($line in [IO.File]::ReadAllLines($f.FullName)) {
        $n++
        foreach ($p in $patterns) {
            if ($line -match $p) { '{0}:{1}  [{2}]  {3}' -f $f.FullName.Substring($repo.Length + 1), $n, $p, $line.Trim(); break }
        }
    }
}

# 2. Copy check against built-in skills
function Get-Shingles([string]$text, [int]$k = 8) {
    $w = ($text.ToLower() -replace '[^a-z0-9 ]', ' ') -split '\s+' | Where-Object { $_ }
    $set = New-Object 'System.Collections.Generic.HashSet[string]'
    for ($i = 0; $i -le $w.Count - $k; $i++) { [void]$set.Add(($w[$i..($i + $k - 1)] -join ' ')) }
    , $set
}
$builtinRoots = @(Get-ChildItem (Join-Path $live 'synced') -Directory -ErrorAction SilentlyContinue) +
                @(Get-ChildItem (Join-Path $env:TEMP 'claude\bundled-skills') -Directory -ErrorAction SilentlyContinue)
$builtinFiles = $builtinRoots | ForEach-Object { Get-ChildItem -Recurse -File $_.FullName -Include *.md } |
                Where-Object { $_.Name -notmatch '^LICEN[SC]E' }
if (-not $builtinFiles) { throw 'No built-in skills found to compare against; the copy check cannot run.' }
$builtin = Get-Shingles (($builtinFiles | ForEach-Object { [IO.File]::ReadAllText($_.FullName) }) -join ' ')
$copies = foreach ($f in $files | Where-Object Extension -eq '.md') {
    $mine = Get-Shingles ([IO.File]::ReadAllText($f.FullName))   # assign first: piping the call directly passes the set as ONE object
    $shared = @($mine | Where-Object { $builtin.Contains($_) })
    if ($shared.Count) { '{0}: {1} shared phrase(s), e.g. "{2}"' -f $f.FullName.Substring($repo.Length + 1), $shared.Count, $shared[0] }
}

Write-Host ''
Write-Host ("checked {0} files; built-in reference: {1} files, {2} phrases" -f @($files).Count, @($builtinFiles).Count, $builtin.Count)
if ($leaks)  { Write-Host "LEAK CHECK FAILED:"; $leaks  | ForEach-Object { Write-Host "  $_" } }
if ($copies) { Write-Host "COPY CHECK FAILED:"; $copies | ForEach-Object { Write-Host "  $_" } }
if (Test-Path (Join-Path $repo '.git')) { Write-Host ''; git -C $repo status --short }
if ($leaks -or $copies) { exit 1 }
Write-Host 'checks passed'
exit 0   # robocopy leaves $LASTEXITCODE at 1 ("files copied") otherwise
