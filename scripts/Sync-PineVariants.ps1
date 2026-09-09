[CmdletBinding()]
param(
    [switch]$Check
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$canonicalPath = Join-Path $repoRoot 'SPX_Implied_Sigma_Map.pine'
$commentedPath = Join-Path $repoRoot 'Implied_Sigma_Map_Commented.pine'
$compactPath = Join-Path $repoRoot 'Implied_Sigma_Map_Compact.pine'
$strictUtf8 = [System.Text.UTF8Encoding]::new($false, $true)
$writeUtf8 = [System.Text.UTF8Encoding]::new($false)

function Read-StrictUtf8 {
    param([Parameter(Mandatory)][string]$Path)

    return $strictUtf8.GetString([System.IO.File]::ReadAllBytes($Path))
}

function Get-CompactPine {
    param([Parameter(Mandatory)][string]$Source)

    $newline = "`n"
    if ($Source.Contains("`r`n")) {
        $newline = "`r`n"
    }

    $compactLines = [System.Collections.Generic.List[string]]::new()
    foreach ($line in [regex]::Split($Source, '\r?\n')) {
        $trimmed = $line.Trim()
        if ($trimmed.Length -eq 0) {
            continue
        }
        if ($trimmed.StartsWith('//') -and $trimmed -ne '//@version=6') {
            continue
        }
        $compactLines.Add($line.TrimEnd())
    }

    $result = $compactLines -join $newline
    if ($Source.EndsWith("`n")) {
        $result += $newline
    }
    return $result
}

function Test-ExpectedContent {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Expected
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return $false
    }
    return (Read-StrictUtf8 $Path) -ceq $Expected
}

function Write-IfChanged {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Expected
    )

    if (-not (Test-ExpectedContent $Path $Expected)) {
        [System.IO.File]::WriteAllText($Path, $Expected, $writeUtf8)
        Write-Output "Updated $([System.IO.Path]::GetFileName($Path))"
    }
}

$canonical = Read-StrictUtf8 $canonicalPath
$expectedCommented = $canonical
$expectedCompact = Get-CompactPine $canonical

if ($Check) {
    $drifted = [System.Collections.Generic.List[string]]::new()
    if (-not (Test-ExpectedContent $commentedPath $expectedCommented)) {
        $drifted.Add([System.IO.Path]::GetFileName($commentedPath))
    }
    if (-not (Test-ExpectedContent $compactPath $expectedCompact)) {
        $drifted.Add([System.IO.Path]::GetFileName($compactPath))
    }

    if ($drifted.Count -gt 0) {
        Write-Error ("Pine variant drift: " + ($drifted -join ', '))
        exit 1
    }

    Write-Output 'Pine variants are synchronized.'
    exit 0
}

Write-IfChanged $commentedPath $expectedCommented
Write-IfChanged $compactPath $expectedCompact
Write-Output 'Pine variants synchronized from SPX_Implied_Sigma_Map.pine.'
