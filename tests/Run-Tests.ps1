[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$canonicalPath = Join-Path $repoRoot 'SPX_Implied_Sigma_Map.pine'
$commentedPath = Join-Path $repoRoot 'Implied_Sigma_Map_Commented.pine'
$compactPath = Join-Path $repoRoot 'Implied_Sigma_Map_Compact.pine'
$readmePath = Join-Path $repoRoot 'README.md'
$changelogPath = Join-Path $repoRoot 'CHANGELOG.md'
$syncScriptPath = Join-Path $repoRoot 'scripts\Sync-PineVariants.ps1'
$baselineFixturePath = Join-Path $repoRoot 'tests\fixtures\baseline-1.5.4\SPX_Implied_Sigma_Map.pine.fixture'
$baselineHashPath = Join-Path $repoRoot 'tests\fixtures\baseline-1.5.4\SPX_Implied_Sigma_Map.pine.fixture.sha256'
$baselineDataPath = Join-Path $repoRoot 'tests\fixtures\ui-overhaul-baseline.json'
$overhaulEvidencePath = Join-Path $repoRoot 'docs\validation\ui-overhaul-2.0.0.md'

$script:passed = 0
$script:failed = 0

function Read-StrictUtf8 {
    param([Parameter(Mandatory)][string]$Path)

    $encoding = [System.Text.UTF8Encoding]::new($false, $true)
    $text = $encoding.GetString([System.IO.File]::ReadAllBytes($Path))
    return $text.Replace("`r`n", "`n").Replace("`r", "`n")
}

function Assert-True {
    param(
        [Parameter(Mandatory)][bool]$Condition,
        [Parameter(Mandatory)][string]$Message
    )

    if (-not $Condition) {
        throw $Message
    }
}

function Assert-Equal {
    param(
        [AllowNull()]$Actual,
        [AllowNull()]$Expected,
        [Parameter(Mandatory)][string]$Message
    )

    if ($Actual -ne $Expected) {
        $details = " Expected '$Expected', received '$Actual'."
        if ($Actual -is [string] -and $Expected -is [string] -and ($Actual.Length -gt 200 -or $Expected.Length -gt 200)) {
            $details = ''
        }
        throw ($Message + $details)
    }
}

function Assert-Near {
    param(
        [Parameter(Mandatory)][double]$Actual,
        [Parameter(Mandatory)][double]$Expected,
        [Parameter(Mandatory)][double]$Tolerance,
        [Parameter(Mandatory)][string]$Message
    )

    if ([Math]::Abs($Actual - $Expected) -gt $Tolerance) {
        throw "$Message Expected '$Expected' +/- '$Tolerance', received '$Actual'."
    }
}

function Assert-Matches {
    param(
        [Parameter(Mandatory)][string]$Actual,
        [Parameter(Mandatory)][string]$Pattern,
        [Parameter(Mandatory)][string]$Message
    )

    if (-not [regex]::IsMatch($Actual, $Pattern, [System.Text.RegularExpressions.RegexOptions]::Multiline)) {
        throw $Message
    }
}

function Assert-NotMatches {
    param(
        [Parameter(Mandatory)][string]$Actual,
        [Parameter(Mandatory)][string]$Pattern,
        [Parameter(Mandatory)][string]$Message
    )

    if ([regex]::IsMatch($Actual, $Pattern, [System.Text.RegularExpressions.RegexOptions]::Multiline)) {
        throw $Message
    }
}

function Invoke-ContractTest {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][scriptblock]$Body
    )

    try {
        & $Body
        $script:passed += 1
        Write-Output "PASS  $Name"
    }
    catch {
        $script:failed += 1
        Write-Output "FAIL  $Name"
        Write-Output "      $($_.Exception.Message)"
    }
}

function Get-ExecutablePine {
    param([Parameter(Mandatory)][string]$Source)

    $result = [System.Collections.Generic.List[string]]::new()
    foreach ($line in [regex]::Split($Source, '\r?\n')) {
        $trimmed = $line.Trim()
        if ($trimmed.Length -eq 0) {
            continue
        }
        if ($trimmed.StartsWith('//') -and $trimmed -ne '//@version=6') {
            continue
        }
        $result.Add($trimmed)
    }
    return $result -join "`n"
}

function Get-Sha256Hex {
    param([Parameter(Mandatory)][string]$Path)

    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToUpperInvariant()
}

function Get-PineVersion {
    param([Parameter(Mandatory)][string]$Source)

    $headerMatch = [regex]::Match($Source, '(?m)^// Version: (?<version>[^\r\n]+)$')
    $constantMatch = [regex]::Match($Source, '(?m)^const string INDICATOR_VERSION = "(?<version>[^"]+)"$')
    Assert-True $headerMatch.Success 'The Pine source has no version header.'
    Assert-True $constantMatch.Success 'The Pine source has no INDICATOR_VERSION constant.'
    Assert-Equal $constantMatch.Groups['version'].Value $headerMatch.Groups['version'].Value 'The Pine version header and dashboard constant disagree.'
    return $headerMatch.Groups['version'].Value
}

function Resolve-PineIntegerToken {
    param(
        [Parameter(Mandatory)][string]$Token,
        [Parameter(Mandatory)][string]$Source
    )

    if ($Token -match '^\d+$') {
        return [int]$Token
    }
    $constantMatch = [regex]::Match($Source, '(?m)^const int ' + [regex]::Escape($Token) + ' = (?<value>\d+)$')
    Assert-True $constantMatch.Success "Pine integer token '$Token' is not a literal or auditable constant."
    return [int]$constantMatch.Groups['value'].Value
}

function Get-SourceClassContract {
    param(
        [Parameter(Mandatory)][string]$Version,
        [Parameter(Mandatory)]$Manifest
    )

    foreach ($property in $Manifest.sourceClasses.PSObject.Properties) {
        if ($Version -match [string]$property.Value.versionPattern) {
            return $property.Value
        }
    }
    throw "No resource contract is registered for Pine version '$Version'."
}

function Get-PineAllocatedObjectInventory {
    param([Parameter(Mandatory)][string]$Source)

    $executable = Get-ExecutablePine $Source
    $lines = [regex]::Split($executable, '\r?\n')
    $counts = [ordered]@{
        lines = [regex]::Matches($executable, '\bline\.new\(').Count
        labels = [regex]::Matches($executable, '\blabel\.new\(').Count
        boxes = [regex]::Matches($executable, '\bbox\.new\(').Count
    }

    for ($index = 0; $index -lt $lines.Count; $index++) {
        $loopMatch = [regex]::Match($lines[$index], '^for\s+\w+\s*=\s*0\s+to\s+(?<upper>\d+)$')
        if (-not $loopMatch.Success) {
            continue
        }

        $upperBound = [int]$loopMatch.Groups['upper'].Value
        for ($bodyIndex = $index + 1; $bodyIndex -lt $lines.Count; $bodyIndex++) {
            $bodyLine = $lines[$bodyIndex]
            if ($bodyLine -match '\bline\.new\(') {
                $counts.lines += $upperBound
                break
            }
            if ($bodyLine -match '\blabel\.new\(') {
                $counts.labels += $upperBound
                break
            }
            if ($bodyLine -match '\bbox\.new\(') {
                $counts.boxes += $upperBound
                break
            }
            if ($bodyLine -match '^for\s+' -or $bodyLine -match '^[A-Za-z_]') {
                break
            }
        }
    }

    return [pscustomobject]$counts
}

function Get-PineDelimiterBalance {
    param([Parameter(Mandatory)][string]$Source)

    $counts = @{
        '(' = 0
        '[' = 0
        '{' = 0
    }
    $closingToOpening = @{
        ')' = '('
        ']' = '['
        '}' = '{'
    }
    $stack = [System.Collections.Generic.Stack[char]]::new()

    foreach ($line in [regex]::Split($Source, '\r?\n')) {
        $inString = $false
        $escaped = $false
        for ($index = 0; $index -lt $line.Length; $index++) {
            $character = $line[$index]
            if (-not $inString -and $character -eq '/' -and $index + 1 -lt $line.Length -and $line[$index + 1] -eq '/') {
                break
            }
            if ($character -eq '"' -and -not $escaped) {
                $inString = -not $inString
                continue
            }
            if ($inString) {
                $escaped = $character -eq '\' -and -not $escaped
                if ($character -ne '\') {
                    $escaped = $false
                }
                continue
            }

            if ($counts.ContainsKey([string]$character)) {
                $stack.Push($character)
                $counts[[string]$character] += 1
            }
            elseif ($closingToOpening.ContainsKey([string]$character)) {
                Assert-True ($stack.Count -gt 0) "Unexpected closing delimiter '$character'."
                $opening = $stack.Pop()
                Assert-Equal $opening ([char]$closingToOpening[[string]$character]) "Mismatched delimiter '$character'."
            }
        }
    }

    Assert-Equal $stack.Count 0 'One or more Pine delimiters are unclosed.'
    return $counts
}

function Test-ExchangeFallbackEligibility {
    param(
        [bool]$RegularMarketBar,
        [AllowNull()]$ActualClose,
        [long]$ConfiguredEnd,
        [bool]$ExchangeLastRegularBar,
        [bool]$Confirmed
    )

    return $RegularMarketBar -and $null -ne $ActualClose -and [long]$ActualClose -le $ConfiguredEnd -and $ExchangeLastRegularBar -and $Confirmed
}

function Test-NextSessionCboeFinalizationSupport {
    param(
        [bool]$IntradayTimeBar,
        [bool]$ExactDailyBar
    )

    return $IntradayTimeBar -or $ExactDailyBar
}

function Get-ContractValidationDateKey {
    param(
        [long]$ScheduledBarCloseDateKey,
        [long]$RealtimeDateKey,
        [bool]$Realtime,
        [bool]$Confirmed,
        [bool]$NextSession,
        [AllowNull()]$CapturedSessionDateKey
    )

    $dateKey = $ScheduledBarCloseDateKey
    if ($Realtime -and -not $Confirmed) {
        $dateKey = $RealtimeDateKey
    }
    if ($NextSession -and $null -ne $CapturedSessionDateKey) {
        $dateKey = [long]$CapturedSessionDateKey
    }
    return $dateKey
}

function Test-CboePairAlignment {
    param(
        [bool]$BothMapsSelected,
        [AllowNull()]$VixSourceTime,
        [AllowNull()]$Vix1dSourceTime,
        [double]$ToleranceMinutes
    )

    if (-not $BothMapsSelected) {
        return $true
    }
    if ($null -eq $VixSourceTime -or $null -eq $Vix1dSourceTime) {
        return $false
    }
    return ([Math]::Abs([long]$VixSourceTime - [long]$Vix1dSourceTime) / 60000.0) -le $ToleranceMinutes
}

function Get-CaptureDiagnosticFacts {
    param(
        [bool]$IvInputsValid,
        [bool]$ManualIvContextRelevant,
        [long]$CaptureTime,
        [long]$ReferenceClock,
        [double]$MaxAgeMinutes,
        [bool]$RealtimeLastBar
    )

    $eligible = $IvInputsValid -and $ManualIvContextRelevant
    $missing = $eligible -and $CaptureTime -eq 0
    $ageMinutes = $null
    if ($eligible -and -not $missing) {
        $ageMinutes = ($ReferenceClock - $CaptureTime) / 60000.0
    }
    $future = $null -ne $ageMinutes -and $ageMinutes -lt -1.0
    $stale = $null -ne $ageMinutes -and -not $future -and $ageMinutes -gt $MaxAgeMinutes
    $barRelative = $eligible -and -not $missing -and -not $RealtimeLastBar
    return [pscustomobject]@{
        Eligible = $eligible
        AgeMinutes = $ageMinutes
        Missing = $missing
        Future = $future
        Stale = $stale
        BarRelative = $barRelative
    }
}

function Get-IvDivergenceFacts {
    param(
        [AllowNull()]$CallDailyIvPercent,
        [AllowNull()]$PutDailyIvPercent,
        [double]$LimitPercent,
        [bool]$IvInputsValid,
        [bool]$ManualIvContextRelevant
    )

    $divergencePercent = $null
    if ($IvInputsValid -and $ManualIvContextRelevant -and $null -ne $CallDailyIvPercent -and $null -ne $PutDailyIvPercent) {
        $meanDailyIvPercent = ([double]$CallDailyIvPercent + [double]$PutDailyIvPercent) / 2.0
        if ($meanDailyIvPercent -gt 0.0) {
            $divergencePercent = [Math]::Abs([double]$CallDailyIvPercent - [double]$PutDailyIvPercent) / $meanDailyIvPercent * 100.0
        }
    }
    return [pscustomobject]@{
        DivergencePercent = $divergencePercent
        High = $null -ne $divergencePercent -and $divergencePercent -gt $LimitPercent
    }
}

function Resolve-ComponentAvailability {
    param(
        [bool]$Enabled,
        [bool]$Valid,
        [bool]$Waiting
    )

    if (-not $Enabled) { return 'DISABLED' }
    if ($Valid) { return 'VALID' }
    if ($Waiting) { return 'WAITING' }
    return 'BLOCKED'
}

function Resolve-AggregateOperationalState {
    param(
        [int]$EnabledMapCount,
        [int]$ValidEnabledMapCount,
        [bool]$EveryEnabledMapWaiting,
        [bool]$GlobalBlockingCondition,
        [bool]$ActiveWarning,
        [bool]$RelevantComparisonUnacceptable
    )

    if ($EnabledMapCount -eq 0 -or $GlobalBlockingCondition) { return 'INVALID' }
    if ($ValidEnabledMapCount -eq 0) {
        if ($EveryEnabledMapWaiting) { return 'WAITING' }
        return 'INVALID'
    }
    if ($ValidEnabledMapCount -lt $EnabledMapCount) { return 'PARTIAL' }
    if ($ActiveWarning -or $RelevantComparisonUnacceptable) { return 'REVIEW' }
    return 'READY'
}

function Get-PrimaryDiagnosticForFacts {
    param([Parameter(Mandatory)][hashtable]$Facts)

    function Has-Fact([string]$Name) {
        return $Facts.ContainsKey($Name) -and [bool]$Facts[$Name]
    }

    if (Has-Fact 'CHART_NON_STANDARD') { return 'CHART_NON_STANDARD' }
    if (Has-Fact 'NO_MAP_SELECTED') { return 'NO_MAP_SELECTED' }
    if (Has-Fact 'ANCHOR_TIMEFRAME_UNSUPPORTED') { return 'ANCHOR_TIMEFRAME_UNSUPPORTED' }
    if (Has-Fact 'WAIT_RTH_CLOSE') { return 'WAIT_RTH_CLOSE' }
    if (Has-Fact 'ANCHOR_INVALID') { return 'ANCHOR_INVALID' }
    if (Has-Fact 'ATM_IV_INVALID') { return 'ATM_IV_INVALID' }
    if (Has-Fact 'CBOE_FINALIZATION_TF_UNSUPPORTED') { return 'CBOE_FINALIZATION_TF_UNSUPPORTED' }
    if (Has-Fact 'CBOE_SOURCE_TF_INVALID') { return 'CBOE_SOURCE_TF_INVALID' }
    if (Has-Fact 'CBOE_FINAL_TIME_MISALIGNED') { return 'CBOE_FINAL_TIME_MISALIGNED' }
    if (Has-Fact 'VIX1D_UNAVAILABLE') { return 'VIX1D_UNAVAILABLE' }
    if (Has-Fact 'VIX_UNAVAILABLE') { return 'VIX_UNAVAILABLE' }
    if (Has-Fact 'WAIT_HOST_UPDATE') { return 'WAIT_HOST_UPDATE' }
    if (Has-Fact 'WAIT_CBOE_FINAL') { return 'WAIT_CBOE_FINAL' }
    if (Has-Fact 'EXPIRATION_MISSING') { return 'EXPIRATION_MISSING' }
    if (Has-Fact 'EXPIRATION_INVALID') { return 'EXPIRATION_INVALID' }
    if (Has-Fact 'STRIKE_REFERENCE_MISSING') { return 'STRIKE_REFERENCE_MISSING' }
    if (Has-Fact 'STRIKE_DISTANCE_EXCEEDED') { return 'STRIKE_DISTANCE_EXCEEDED' }
    if (Has-Fact 'ATTESTATION_EXPIRATION_MISSING') { return 'ATTESTATION_EXPIRATION_MISSING' }
    if (Has-Fact 'ATTESTATION_CAPTURE_MISSING') { return 'ATTESTATION_CAPTURE_MISSING' }
    if (Has-Fact 'CONTEXT_THRESHOLDS_INVALID') { return 'CONTEXT_THRESHOLDS_INVALID' }
    if (Has-Fact 'CBOE_STALE') { return 'CBOE_STALE' }
    if (Has-Fact 'CBOE_EXPECTED_DELAY') { return 'CBOE_EXPECTED_DELAY' }
    if (Has-Fact 'CBOE_SOURCE_MISMATCH') { return 'CBOE_SOURCE_MISMATCH' }
    if (Has-Fact 'CBOE_HISTORICAL_UNVERIFIED') { return 'CBOE_HISTORICAL_UNVERIFIED' }
    if (Has-Fact 'CUSTOM_VOL_SOURCE') { return 'CUSTOM_VOL_SOURCE' }
    if (Has-Fact 'CAPTURE_TIME_MISSING') { return 'CAPTURE_TIME_MISSING' }
    if (Has-Fact 'CAPTURE_TIME_FUTURE') { return 'CAPTURE_TIME_FUTURE' }
    if (Has-Fact 'CAPTURE_TIME_STALE') { return 'CAPTURE_TIME_STALE' }
    if (Has-Fact 'IV_DIVERGENCE_HIGH') { return 'IV_DIVERGENCE_HIGH' }
    if (Has-Fact 'CAPTURE_TIME_BAR_RELATIVE') { return 'CAPTURE_TIME_BAR_RELATIVE' }
    if (Has-Fact 'AUTO_FEED_BEST_EFFORT') { return 'AUTO_FEED_BEST_EFFORT' }
    if (Has-Fact 'BENCHMARK_CONTEXT_ONLY') { return 'BENCHMARK_CONTEXT_ONLY' }
    return ''
}

function Get-LevelPresetMask {
    param(
        [Parameter(Mandatory)][string]$Preset,
        [bool[]]$CustomMajor = @($false, $false, $false, $false, $false)
    )

    $magnitudes = @(0.25, 0.50, 0.75, 1.00, 1.25, 1.50, 1.75, 2.00, 2.50, 3.00)
    $customByMagnitude = @{
        '0.5' = [bool]$CustomMajor[0]
        '1' = [bool]$CustomMajor[1]
        '1.5' = [bool]$CustomMajor[2]
        '2' = [bool]$CustomMajor[3]
        '3' = [bool]$CustomMajor[4]
    }
    return @($magnitudes | ForEach-Object {
        $magnitude = [double]$_
        switch ($Preset) {
            'Core' { $magnitude -in @(1.00, 2.00, 3.00) }
            'Execution' { $magnitude -in @(0.50, 1.00, 1.50, 2.00, 3.00) }
            'Full' { $true }
            'Custom Major' { $customByMagnitude[[string]$magnitude] }
            default { $false }
        }
    })
}

function Get-TwoNearestAtmCandidateIndices {
    param(
        [Parameter(Mandatory)][object[]]$Candidates,
        [Parameter(Mandatory)][double]$CurrentPrice
    )

    return @($Candidates |
        Where-Object { $_.Eligible } |
        Sort-Object `
            @{ Expression = { [Math]::Abs([double]$_.Price - $CurrentPrice) }; Ascending = $true },
            @{ Expression = { [Math]::Abs([double]$_.Magnitude) }; Ascending = $true },
            @{ Expression = { [double]$_.Price }; Ascending = $true },
            @{ Expression = { [int]$_.Index }; Ascending = $true } |
        Select-Object -First 2 |
        ForEach-Object { [int]$_.Index })
}

function Get-AtmScopeMask {
    param(
        [Parameter(Mandatory)][object[]]$Candidates,
        [Parameter(Mandatory)][double]$CurrentPrice,
        [Parameter(Mandatory)][string]$Scope,
        [double]$MaxSigmaDistance = 1.5
    )

    $nearest = @(Get-TwoNearestAtmCandidateIndices $Candidates $CurrentPrice)
    return @($Candidates | ForEach-Object {
        $candidate = $_
        if (-not $candidate.Eligible) { return $false }
        switch ($Scope) {
            'All Enabled' { return $true }
            'Nearest Pair' { return $nearest -contains [int]$candidate.Index }
            'Within Distance' { return [Math]::Abs([double]$candidate.Price - $CurrentPrice) -le $MaxSigmaDistance * [double]$candidate.OneSigmaPoints }
            default { return $false }
        }
    })
}

function Get-ZoneSlotMask {
    param([Parameter(Mandatory)][string]$Selection)

    $lastVisibleSlot = switch ($Selection) {
        'Balance' { 0 }
        'Through 1σ' { 2 }
        'Through 2σ' { 6 }
        'Full Map' { 8 }
        default { -1 }
    }
    return @(0..8 | ForEach-Object { $_ -le $lastVisibleSlot })
}

function Get-Task9RoleStyle {
    param(
        [Parameter(Mandatory)][string]$Family,
        [double]$Magnitude = 0.0
    )

    if ($Family -eq 'ANCHOR') { return [pscustomobject]@{ Pattern='Solid'; Width=3; Transparency=8 } }
    if ($Family -eq 'VIX1D') { return [pscustomobject]@{ Pattern='Dashed'; Width=1; Transparency=20 } }
    if ($Family -eq 'VIX') { return [pscustomobject]@{ Pattern='Dotted'; Width=1; Transparency=28 } }
    if ($Family -eq 'PRIOR_DAY') { return [pscustomobject]@{ Pattern='Dashed'; Width=1; Transparency=35 } }
    if ($Family -eq 'PREMARKET') { return [pscustomobject]@{ Pattern='Dotted'; Width=1; Transparency=40 } }
    if ($Magnitude -in @(0.50, 1.50)) { return [pscustomobject]@{ Pattern='Dashed'; Width=1; Transparency=25 } }
    if ($Magnitude -eq 1.00) { return [pscustomobject]@{ Pattern='Solid'; Width=2; Transparency=8 } }
    if ($Magnitude -eq 2.00) { return [pscustomobject]@{ Pattern='Dashed'; Width=2; Transparency=18 } }
    if ($Magnitude -eq 3.00) { return [pscustomobject]@{ Pattern='Dotted'; Width=1; Transparency=30 } }
    return [pscustomobject]@{ Pattern='Dotted'; Width=1; Transparency=55 }
}

function Get-Task9LinePlan {
    param(
        [Parameter(Mandatory)][bool[]]$MagnitudeMask,
        [string]$Scope = 'All Enabled',
        [double]$CurrentPrice = 100.0,
        [double]$Anchor = 100.0,
        [double]$UpperOneSigma = 10.0,
        [double]$LowerOneSigma = 10.0,
        [bool]$AtmEnabled = $true,
        [bool]$AtmValid = $true,
        [bool]$Vix1dEnabled = $true,
        [bool]$Vix1dValid = $true,
        [double]$Vix1dOneSigma = 8.0,
        [bool]$VixEnabled = $true,
        [bool]$VixValid = $true,
        [double]$VixOneSigma = 9.0,
        [bool]$ShowAnchor = $true,
        [bool]$ChartContextSupported = $true,
        [bool]$HighlightNearest = $true,
        [double]$MaxSigmaDistance = 1.5,
        [hashtable]$References = @{ PDH = 120.0; PDL = 80.0; PMH = 115.0; PML = 85.0 },
        [hashtable]$ReferenceToggles = @{ PDH = $true; PDL = $true; PMH = $true; PML = $true },
        [int]$LeftBar = 400,
        [int]$RightBar = 507
    )

    $magnitudes = @(0.25, 0.50, 0.75, 1.00, 1.25, 1.50, 1.75, 2.00, 2.50, 3.00)
    $plan = @(0..64 | ForEach-Object {
        [pscustomobject]@{
            Slot = [int]$_; Family = 'HIDDEN'; Magnitude = 0.0; Side = ''
            Price = [double]$CurrentPrice; Visible = $false; Left = $LeftBar; Right = $RightBar
            Pattern = 'Solid'; Width = 1; Transparency = 100; Emphasized = $false
        }
    })

    $anchorStyle = Get-Task9RoleStyle -Family 'ANCHOR'
    $plan[0] = [pscustomobject]@{
        Slot=0; Family='ANCHOR'; Magnitude=0.0; Side=''; Price=$Anchor
        Visible=($ChartContextSupported -and $ShowAnchor -and $Anchor -gt 0.0)
        Left=$LeftBar; Right=$RightBar; Pattern=$anchorStyle.Pattern; Width=$anchorStyle.Width
        Transparency=$anchorStyle.Transparency; Emphasized=$false
    }

    $atmCandidates = [System.Collections.Generic.List[object]]::new()
    foreach ($index in 0..9) {
        $magnitude = [double]$magnitudes[$index]
        $enabled = [bool]$MagnitudeMask[$index]
        $atmCandidates.Add([pscustomobject]@{ Index=$index * 2; Price=$Anchor + $UpperOneSigma * $magnitude; Magnitude=$magnitude; OneSigmaPoints=$UpperOneSigma; Eligible=$ChartContextSupported -and $AtmEnabled -and $AtmValid -and $enabled })
        $atmCandidates.Add([pscustomobject]@{ Index=$index * 2 + 1; Price=$Anchor - $LowerOneSigma * $magnitude; Magnitude=-$magnitude; OneSigmaPoints=$LowerOneSigma; Eligible=$ChartContextSupported -and $AtmEnabled -and $AtmValid -and $enabled })
    }
    $scopeMask = @(Get-AtmScopeMask -Candidates @($atmCandidates) -CurrentPrice $CurrentPrice -Scope $Scope -MaxSigmaDistance $MaxSigmaDistance)
    $survivors = @(0..19 | ForEach-Object {
        $candidate = $atmCandidates[$_]
        [pscustomobject]@{ Index=$candidate.Index; Price=$candidate.Price; Magnitude=$candidate.Magnitude; OneSigmaPoints=$candidate.OneSigmaPoints; Eligible=[bool]$scopeMask[$_] }
    })
    $emphasizedIndices = if ($HighlightNearest) { @(Get-TwoNearestAtmCandidateIndices -Candidates $survivors -CurrentPrice $CurrentPrice) } else { @() }

    foreach ($index in 0..9) {
        $magnitude = [double]$magnitudes[$index]
        $atmStyle = Get-Task9RoleStyle -Family 'ATM' -Magnitude $magnitude
        foreach ($sideIndex in 0..1) {
            $candidateIndex = $index * 2 + $sideIndex
            $candidate = $atmCandidates[$candidateIndex]
            $emphasized = [bool]$scopeMask[$candidateIndex] -and $emphasizedIndices -contains $candidateIndex
            $plan[1 + $candidateIndex] = [pscustomobject]@{
                Slot=1 + $candidateIndex; Family='ATM'; Magnitude=$magnitude; Side=$(if ($sideIndex -eq 0) { 'UPPER' } else { 'LOWER' }); Price=$candidate.Price
                Visible=[bool]$scopeMask[$candidateIndex]; Left=$LeftBar; Right=$RightBar; Pattern=$atmStyle.Pattern
                Width=$(if ($emphasized) { [Math]::Min(4, $atmStyle.Width + 1) } else { $atmStyle.Width })
                Transparency=$(if ($emphasized) { [Math]::Max(0, $atmStyle.Transparency - 12) } else { $atmStyle.Transparency })
                Emphasized=$emphasized
            }
        }

        foreach ($familyFacts in @(
            [pscustomobject]@{ Family='VIX1D'; Start=21; Enabled=$Vix1dEnabled; Valid=$Vix1dValid; OneSigma=$Vix1dOneSigma },
            [pscustomobject]@{ Family='VIX'; Start=41; Enabled=$VixEnabled; Valid=$VixValid; OneSigma=$VixOneSigma }
        )) {
            $familyStyle = Get-Task9RoleStyle -Family $familyFacts.Family
            foreach ($sideIndex in 0..1) {
                $signedDistance = $familyFacts.OneSigma * $magnitude * $(if ($sideIndex -eq 0) { 1.0 } else { -1.0 })
                $slot = $familyFacts.Start + $index * 2 + $sideIndex
                $plan[$slot] = [pscustomobject]@{
                    Slot=$slot; Family=$familyFacts.Family; Magnitude=$magnitude; Side=$(if ($sideIndex -eq 0) { 'UPPER' } else { 'LOWER' }); Price=$Anchor + $signedDistance
                    Visible=($ChartContextSupported -and $familyFacts.Enabled -and $familyFacts.Valid -and [bool]$MagnitudeMask[$index]); Left=$LeftBar; Right=$RightBar
                    Pattern=$familyStyle.Pattern; Width=$familyStyle.Width; Transparency=$familyStyle.Transparency; Emphasized=$false
                }
            }
        }
    }

    $referenceSlots = [ordered]@{ PDH=61; PDL=62; PMH=63; PML=64 }
    foreach ($name in $referenceSlots.Keys) {
        $family = if ($name -in @('PDH','PDL')) { 'PRIOR_DAY' } else { 'PREMARKET' }
        $style = Get-Task9RoleStyle -Family $family
        $hasValue = $References.ContainsKey($name) -and $null -ne $References[$name]
        $plan[$referenceSlots[$name]] = [pscustomobject]@{
            Slot=$referenceSlots[$name]; Family=$name; Magnitude=0.0; Side=''; Price=$(if ($hasValue) { [double]$References[$name] } else { $CurrentPrice })
            Visible=($ChartContextSupported -and [bool]$ReferenceToggles[$name] -and $hasValue); Left=$LeftBar; Right=$RightBar
            Pattern=$style.Pattern; Width=$style.Width; Transparency=$style.Transparency; Emphasized=$false
        }
    }
    return $plan
}

function Get-Task9ZonePlan {
    param(
        [Parameter(Mandatory)][string]$Selection,
        [double]$Anchor = 100.0,
        [double]$UpperOneSigma = 12.0,
        [double]$LowerOneSigma = 8.0,
        [bool]$AtmEnabled = $true,
        [bool]$AtmValid = $true,
        [bool]$CustomStyle = $false,
        [int]$Transparency = 92,
        [int]$LeftBar = 400,
        [int]$RightBar = 507
    )

    $upper = @{ '0.5'=$Anchor + $UpperOneSigma * 0.5; '1'=$Anchor + $UpperOneSigma; '1.5'=$Anchor + $UpperOneSigma * 1.5; '2'=$Anchor + $UpperOneSigma * 2; '3'=$Anchor + $UpperOneSigma * 3 }
    $lower = @{ '0.5'=$Anchor - $LowerOneSigma * 0.5; '1'=$Anchor - $LowerOneSigma; '1.5'=$Anchor - $LowerOneSigma * 1.5; '2'=$Anchor - $LowerOneSigma * 2; '3'=$Anchor - $LowerOneSigma * 3 }
    $bounds = @(
        @($upper['0.5'],$lower['0.5'],'ATM_EXECUTION'),
        @($upper['1'],$upper['0.5'],'ATM_PRIMARY'), @($lower['0.5'],$lower['1'],'ATM_PRIMARY'),
        @($upper['1.5'],$upper['1'],'ATM_EXECUTION'), @($lower['1'],$lower['1.5'],'ATM_EXECUTION'),
        @($upper['2'],$upper['1.5'],'ATM_SECONDARY'), @($lower['1.5'],$lower['2'],'ATM_SECONDARY'),
        @($upper['3'],$upper['2'],'ATM_TERTIARY'), @($lower['2'],$lower['3'],'ATM_TERTIARY')
    )
    $mask = @(Get-ZoneSlotMask -Selection $Selection)
    return @(0..8 | ForEach-Object {
        [pscustomobject]@{
            Slot=$_; Visible=($AtmEnabled -and $AtmValid -and [bool]$mask[$_]); Top=[double]$bounds[$_][0]; Bottom=[double]$bounds[$_][1]
            Left=$LeftBar; Right=$RightBar; Role=$(if ($CustomStyle) { 'CUSTOM_SIGMA' } else { [string]$bounds[$_][2] })
            Transparency=$Transparency; BorderTransparency=100
        }
    })
}

function Resolve-ThemeContrast {
    param(
        [Parameter(Mandatory)][string]$Selection,
        [Parameter(Mandatory)][int]$Red,
        [Parameter(Mandatory)][int]$Green,
        [Parameter(Mandatory)][int]$Blue
    )

    if ($Selection -ne 'Auto') { return $Selection }
    $brightness = ($Red + $Green + $Blue) / (3.0 * 255.0)
    if ($brightness -gt 0.50) { return 'Light' }
    return 'Dark'
}

function New-DashboardPlanRow {
    param(
        [Parameter(Mandatory)][string]$Kind,
        [Parameter(Mandatory)][string]$Field,
        [AllowEmptyString()][string]$Value = '',
        [AllowEmptyString()][string]$Context = '',
        [Parameter(Mandatory)][string]$Role
    )

    $alignment = switch ($Kind) {
        'HEADER' { 'Left|Center' }
        'METRIC' { 'Left|Right|Left' }
        'SIGMA' { 'Left|Right|Right' }
        'REFERENCE' { 'Left|Right|Right' }
        default { 'Left|Left|Left' }
    }
    return [pscustomobject]@{
        Kind = $Kind
        Field = $Field
        Value = $Value
        Context = $Context
        Role = $Role
        Alignment = $alignment
    }
}

function Add-BoundedDashboardPlanRow {
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()][System.Collections.Generic.List[object]]$Rows,
        [Parameter(Mandatory)][object]$Row,
        [Parameter(Mandatory)][ValidateRange(1, 60)][int]$Limit
    )

    if ($Rows.Count -lt $Limit) {
        $Rows.Add($Row)
        return
    }

    $Rows[$Limit - 1] = New-DashboardPlanRow `
        -Kind 'LAYOUT_ERROR' `
        -Field '× LAYOUT ERROR' `
        -Value 'Dashboard content exceeded its bound.' `
        -Context 'Configuration must not be published.' `
        -Role 'INVALID'
}

function Get-CompactDashboardPlan {
    param([Parameter(Mandatory)][hashtable]$Facts)

    $rows = [System.Collections.Generic.List[object]]::new()
    $limit = 9
    $add = {
        param([object]$Row)
        Add-BoundedDashboardPlanRow -Rows $rows -Row $Row -Limit $limit
    }

    & $add (New-DashboardPlanRow -Kind 'HEADER' -Field "$($Facts.Ticker) SIGMA MAP · $($Facts.SessionTag)" -Value "$($Facts.Symbol) $($Facts.State)" -Role $Facts.State)

    if ($Facts.State -ne 'READY') {
        if ($Facts.State -eq 'REVIEW' -and -not $Facts.ShowReviewWarnings) {
            & $add (New-DashboardPlanRow -Kind 'STATUS' -Field 'Notices' -Value "$($Facts.WarningCount) hidden" -Context 'Enable review warnings to inspect.' -Role 'REVIEW')
        }
        else {
            $field = $Facts.Action
            $value = $Facts.PrimaryMessage
            $context = if ($Facts.State -eq 'PARTIAL') { $Facts.ComponentSummary } elseif ($Facts.WarningDetail -eq 'Expanded') { $Facts.PrimaryEffect } else { '' }
            if ($Facts.State -in @('WAITING', 'INVALID')) {
                $messageParts = @($Facts.PrimaryMessage -split ' · ', 2)
                $value = $messageParts[0]
                $context = if ($messageParts.Count -gt 1) { $messageParts[1] } else { '' }
            }
            if ($Facts.State -eq 'PARTIAL' -and $Facts.PrimaryScope -in @('ATM', 'VIX1D', 'VIX')) {
                $field = "$($Facts.PrimaryScope) ×"
            }
            & $add (New-DashboardPlanRow -Kind 'STATUS' -Field $field -Value $value -Context $context -Role $Facts.State)
        }
    }

    if ($Facts.State -eq 'INVALID') {
        & $add (New-DashboardPlanRow -Kind 'STATUS' -Field 'Context' -Value $Facts.InvalidContext -Context 'Maps hidden' -Role 'INVALID')
        & $add (New-DashboardPlanRow -Kind 'COMPONENT' -Field 'Components' -Value $Facts.ComponentSummary -Context 'Global blocker' -Role 'INVALID')
        return @($rows)
    }

    if ($Facts.State -eq 'WAITING') {
        & $add (New-DashboardPlanRow -Kind 'STATUS' -Field 'Session' -Value $Facts.SessionTagTitle -Context $Facts.WaitingContext -Role 'WAITING')
        & $add (New-DashboardPlanRow -Kind 'COMPONENT' -Field 'Components' -Value $Facts.ComponentSummary -Context 'No carried values' -Role 'WAITING')
        return @($rows)
    }

    & $add (New-DashboardPlanRow -Kind 'METRIC' -Field 'Session' -Value $Facts.SessionValue -Context $Facts.EnabledMaps -Role 'NEUTRAL')
    if ($Facts.AnchorValid) {
        & $add (New-DashboardPlanRow -Kind 'METRIC' -Field 'Anchor' -Value $Facts.AnchorValue -Context $Facts.AnchorContext -Role 'NEUTRAL')
    }

    if ($Facts.AtmEnabled) {
        if ($Facts.AtmState -eq 'VALID') {
            & $add (New-DashboardPlanRow -Kind 'METRIC' -Field 'ATM IV' -Value $Facts.AtmIvValue -Context $Facts.AtmIvContext -Role 'NEUTRAL')
            & $add (New-DashboardPlanRow -Kind 'METRIC' -Field 'ATM Move' -Value $Facts.AtmMoveValue -Context $Facts.AtmMoveContext -Role 'NEUTRAL')
        }
        else {
            & $add (New-DashboardPlanRow -Kind 'STATUS' -Field 'ATM' -Value "$($Facts.AtmSymbol) $($Facts.AtmState)" -Context 'See action above' -Role $Facts.AtmState)
        }
    }

    foreach ($family in @('Vix1d', 'Vix')) {
        if (-not $Facts["${family}Enabled"]) { continue }
        $label = if ($family -eq 'Vix1d') { 'VIX1D' } else { 'VIX 30D' }
        if ($Facts["${family}State"] -eq 'VALID') {
            & $add (New-DashboardPlanRow -Kind 'METRIC' -Field $label -Value $Facts["${family}Value"] -Context $Facts["${family}Context"] -Role 'NEUTRAL')
        }
        else {
            & $add (New-DashboardPlanRow -Kind 'STATUS' -Field $label -Value "$($Facts["${family}Symbol"]) $($Facts["${family}State"])" -Context 'See action above' -Role $Facts["${family}State"])
        }
    }

    if ($Facts.LocationValid) {
        & $add (New-DashboardPlanRow -Kind 'METRIC' -Field 'Location' -Value $Facts.LocationValue -Context $Facts.LocationContext -Role 'NEUTRAL')
    }
    return @($rows)
}

function New-CompactReadyFacts {
    return @{
        Ticker = 'SPX'; SessionTag = 'CURRENT'; SessionTagTitle = 'Current'; Symbol = '✓'; State = 'READY'
        Action = ''; PrimaryScope = ''; PrimaryMessage = ''; PrimaryEffect = ''; WarningDetail = 'Concise'; ShowReviewWarnings = $true; WarningCount = 0
        ComponentSummary = 'ATM ✓ · 1D ✓ · VIX ✓'; InvalidContext = ''; WaitingContext = ''
        SessionValue = '2026-09-05 · 1DTE'; EnabledMaps = 'ATM · 1D · VIX'
        AnchorValid = $true; AnchorValue = '5740.00'; AnchorContext = 'Auto · Prev RTH'
        AtmEnabled = $true; AtmState = 'VALID'; AtmSymbol = '✓'; AtmIvValue = '0.8500%'; AtmIvContext = '14:42 · 3.0 min'; AtmMoveValue = '±48.79 pt'; AtmMoveContext = '0.85% · 5691.21/5788.79'
        Vix1dEnabled = $true; Vix1dState = 'VALID'; Vix1dSymbol = '✓'; Vix1dValue = '±39.02 pt'; Vix1dContext = '10.80 · 0.6800%'
        VixEnabled = $true; VixState = 'VALID'; VixSymbol = '✓'; VixValue = '±52.48 pt'; VixContext = '17.50 · 0.9145%'
        LocationValid = $true; LocationValue = '+0.35σ'; LocationContext = 'BALANCE · ATM'
    }
}

function Get-CalendarDte {
    param(
        [Parameter(Mandatory)][datetime]$ReferenceDate,
        [Parameter(Mandatory)][datetime]$ExpirationDate
    )

    return [int]($ExpirationDate.Date - $ReferenceDate.Date).TotalDays
}

function Add-DashboardSectionRows {
    param(
        [Parameter(Mandatory)][AllowEmptyCollection()][System.Collections.Generic.List[object]]$Plan,
        [Parameter(Mandatory)][ValidateRange(1, 60)][int]$Limit,
        [Parameter(Mandatory)][string]$Name,
        [AllowEmptyString()][string]$Value = '',
        [AllowEmptyString()][string]$Context = '',
        [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$SectionRows
    )

    if ($SectionRows.Count -eq 0) { return }
    Add-BoundedDashboardPlanRow -Rows $Plan -Limit $Limit -Row (New-DashboardPlanRow -Kind 'SECTION' -Field $Name -Value $Value -Context $Context -Role 'NEUTRAL')
    foreach ($row in $SectionRows) {
        Add-BoundedDashboardPlanRow -Rows $Plan -Limit $Limit -Row $row
    }
}

function Get-ExpandedDashboardPlan {
    param([Parameter(Mandatory)][hashtable]$Facts)

    $mode = [string]$Facts.Mode
    $standard = $mode -eq 'Standard'
    $advanced = $mode -eq 'Advanced'
    $custom = $mode -eq 'Custom'
    $limit = if ($standard) { 24 } else { 60 }
    $plan = [System.Collections.Generic.List[object]]::new()

    Add-BoundedDashboardPlanRow -Rows $plan -Limit $limit -Row (New-DashboardPlanRow -Kind 'HEADER' -Field "$($Facts.Ticker) SIGMA MAP · $($Facts.SessionTag)" -Value "$($Facts.Symbol) $($Facts.State)" -Role $Facts.State)

    if ($Facts.State -ne 'READY') {
        $primaryOwnerEnabled = -not $custom -or $Facts.PrimaryBlocking -or ($Facts.PrimaryOwner -eq 'VALIDATION' -and $Facts.CustomValidation) -or ($Facts.PrimaryOwner -eq 'DIAGNOSTICS' -and $Facts.CustomDiagnostics)
        if ($Facts.State -eq 'REVIEW' -and (-not $Facts.ShowReviewWarnings -or -not $primaryOwnerEnabled)) {
            Add-BoundedDashboardPlanRow -Rows $plan -Limit $limit -Row (New-DashboardPlanRow -Kind 'STATUS' -Field 'Notices' -Value "$($Facts.WarningCount) hidden" -Context 'Enable the owning category and review warnings to inspect.' -Role 'REVIEW')
        }
        else {
            $messageParts = @($Facts.PrimaryMessage -split ' · ', 2)
            $value = if ($Facts.State -in @('WAITING', 'INVALID')) { $messageParts[0] } else { $Facts.PrimaryMessage }
            $context = if ($Facts.State -in @('WAITING', 'INVALID')) {
                if ($messageParts.Count -gt 1) { $messageParts[1] } else { '' }
            }
            elseif ($Facts.WarningDetail -eq 'Expanded') { $Facts.PrimaryEffect }
            else { $Facts.PrimaryScope }
            Add-BoundedDashboardPlanRow -Rows $plan -Limit $limit -Row (New-DashboardPlanRow -Kind 'STATUS' -Field $Facts.Action -Value $value -Context $context -Role $Facts.State)
        }
    }

    if ($Facts.State -eq 'INVALID') {
        Add-BoundedDashboardPlanRow -Rows $plan -Limit $limit -Row (New-DashboardPlanRow -Kind 'STATUS' -Field 'Context' -Value $Facts.InvalidContext -Context 'Maps hidden' -Role 'INVALID')
        Add-BoundedDashboardPlanRow -Rows $plan -Limit $limit -Row (New-DashboardPlanRow -Kind 'COMPONENT' -Field 'Components' -Value $Facts.ComponentValue -Context $Facts.ComponentContext -Role 'INVALID')
        return @($plan)
    }
    if ($Facts.State -eq 'WAITING') {
        Add-BoundedDashboardPlanRow -Rows $plan -Limit $limit -Row (New-DashboardPlanRow -Kind 'STATUS' -Field 'Session' -Value $Facts.SessionTitle -Context $Facts.WaitingContext -Role 'WAITING')
        Add-BoundedDashboardPlanRow -Rows $plan -Limit $limit -Row (New-DashboardPlanRow -Kind 'COMPONENT' -Field 'Components' -Value $Facts.ComponentValue -Context 'No carried values' -Role 'WAITING')
        return @($plan)
    }

    $componentRelevant = ($standard -and $Facts.State -ne 'READY') -or $advanced -or ($custom -and $Facts.CustomValidation)
    if ($componentRelevant) {
        Add-BoundedDashboardPlanRow -Rows $plan -Limit $limit -Row (New-DashboardPlanRow -Kind 'COMPONENT' -Field 'Components' -Value $Facts.ComponentValue -Context $Facts.ComponentContext -Role $Facts.State)
    }

    if (-not $custom -or $Facts.CustomSession) {
        Add-DashboardSectionRows -Plan $plan -Limit $limit -Name 'SESSION & CONTRACT' -SectionRows @($Facts.SessionRows)
    }
    if (-not $custom -or $Facts.CustomIv) {
        Add-DashboardSectionRows -Plan $plan -Limit $limit -Name 'IV & EXPECTED MOVE' -SectionRows @($Facts.IvRows)
    }
    if (-not $custom -or $Facts.CustomSigma) {
        $sigmaRows = @($Facts.SigmaRows | Where-Object { $_.Selected -and (-not $standard -or $_.Major) } | ForEach-Object { $_.Row })
        Add-DashboardSectionRows -Plan $plan -Limit $limit -Name 'SIGMA LEVELS' -Value 'LOWER' -Context 'UPPER' -SectionRows $sigmaRows
    }
    if (-not $custom -or $Facts.CustomReferences) {
        Add-DashboardSectionRows -Plan $plan -Limit $limit -Name 'REFERENCE LEVELS' -Value 'LOW' -Context 'HIGH' -SectionRows @($Facts.ReferenceRows)
    }

    if ($standard) {
        Add-DashboardSectionRows -Plan $plan -Limit $limit -Name 'COMPARISON' -SectionRows @($Facts.ComparisonRows | Select-Object -First 1)
    }
    elseif ($advanced -or ($custom -and $Facts.CustomDiagnostics)) {
        Add-DashboardSectionRows -Plan $plan -Limit $limit -Name 'COMPARISON' -SectionRows @($Facts.ComparisonRows)
        Add-DashboardSectionRows -Plan $plan -Limit $limit -Name 'SOURCES' -Context "v$($Facts.Version)" -SectionRows @($Facts.SourceRows)
    }

    if ($advanced -or $custom) {
        $seenCodes = @{}
        $diagnosticRows = [System.Collections.Generic.List[object]]::new()
        foreach ($diagnostic in @($Facts.Diagnostics)) {
            if ($diagnostic.Code -eq $Facts.PrimaryCode -or $seenCodes.ContainsKey($diagnostic.Code)) { continue }
            $ownerEnabled = $advanced -or $diagnostic.Blocking -or ($diagnostic.Owner -eq 'VALIDATION' -and $Facts.CustomValidation) -or ($diagnostic.Owner -eq 'DIAGNOSTICS' -and $Facts.CustomDiagnostics)
            $severityVisible = $diagnostic.Blocking -or $diagnostic.Severity -eq 'INFO' -or $Facts.ShowReviewWarnings
            if ($ownerEnabled -and $severityVisible) {
                $seenCodes[$diagnostic.Code] = $true
                $diagnosticRows.Add($diagnostic.Row)
            }
        }
        Add-DashboardSectionRows -Plan $plan -Limit $limit -Name 'DIAGNOSTICS' -SectionRows @($diagnosticRows)
    }

    if (($advanced -or ($custom -and $Facts.CustomDiagnostics)) -and $null -ne $Facts.AlertRow) {
        Add-BoundedDashboardPlanRow -Rows $plan -Limit $limit -Row $Facts.AlertRow
    }
    return @($plan)
}

function New-ExpandedDashboardFacts {
    $sigmaRows = @()
    foreach ($magnitude in @('0.25', '0.50', '0.75', '1.00', '1.25', '1.50', '1.75', '2.00', '2.50', '3.00')) {
        $sigmaRows += [pscustomobject]@{
            Major = $magnitude -in @('1.00', '2.00', '3.00')
            Selected = $true
            Row = New-DashboardPlanRow -Kind 'SIGMA' -Field "${magnitude}σ" -Value "ATM 5700.00`n1D 5690.00`nVIX 5680.00" -Context "ATM 5800.00`n1D 5810.00`nVIX 5820.00" -Role 'NEUTRAL'
        }
    }

    return @{
        Mode = 'Standard'; Version = '2.0.0-rc.5'; Ticker = 'SPX'; SessionTag = 'CURRENT'; SessionTitle = 'Current'; Symbol = '!'; State = 'REVIEW'
        Action = 'Verify'; PrimaryCode = 'ATTESTATION_EXPIRATION_MISSING'; PrimaryScope = 'ATM'; PrimaryOwner = 'VALIDATION'; PrimaryBlocking = $false
        PrimaryMessage = 'UNVERIFIED · Confirm IV matches Expiration.'; PrimaryEffect = 'Geometry unchanged; comparison remains unavailable.'; WarningDetail = 'Concise'; ShowReviewWarnings = $true; WarningCount = 2
        InvalidContext = 'Non-standard chart'; WaitingContext = 'Await confirmed Anchor'; ComponentValue = 'ATM ✓'; ComponentContext = '1D ✓ · VIX ✓'
        CustomSession = $true; CustomIv = $true; CustomSigma = $true; CustomReferences = $true; CustomValidation = $true; CustomDiagnostics = $true
        SessionRows = @(
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'Session' -Value 'Current' -Context 'ATM · 1D · VIX' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'Anchor' -Value '5740.00' -Context 'Previous Session Close' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'Expiration' -Value '2026-09-05' -Context '1DTE' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'ATM Strike' -Value '5740.00 · 0.00%' -Context 'Underlying at IV Capture 5740.00' -Role 'NEUTRAL')
        )
        IvRows = @(
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'IV Snapshot' -Value 'Direct Daily IV' -Context '2026-09-04 14:42 · 3.0 min' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'ATM IV' -Value '0.8500%' -Context 'C 0.8000% · P 0.9000%' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'ATM Move' -Value '±48.79 pt' -Context '0.85% · 5691.21/5788.79' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'VIX1D' -Value '±39.02 pt' -Context '10.80 · 0.6800%' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'VIX 30D' -Value '±52.48 pt' -Context '17.50 · 0.9145%' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'Location' -Value '+0.35σ' -Context '35.0% · ATM · 5748.00' -Role 'NEUTRAL')
        )
        SigmaRows = $sigmaRows
        ReferenceRows = @(
            (New-DashboardPlanRow -Kind 'REFERENCE' -Field 'Previous Day' -Value 'PDL 5700.00' -Context 'PDH 5800.00' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'REFERENCE' -Field 'Premarket' -Value 'PML 5720.00' -Context 'PMH 5760.00' -Role 'NEUTRAL')
        )
        ComparisonRows = @(
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'Context' -Value 'USER-ATTESTED / TIMING ACCEPTABLE' -Context 'All enabled comparisons usable' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'ATM / VIX1D' -Value '1.25×' -Context 'EXPIRATION VOL PREMIUM' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'ATM / VIX' -Value '0.93×' -Context '-0.0645% · ALIGNED' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'VIX1D / VIX' -Value '0.74×' -Context 'NEAR-TERM VOL DISCOUNT' -Role 'NEUTRAL')
        )
        SourceRows = @(
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'Source Contract' -Value '1 min · Auto' -Context 'VALID · SPX-LINKED — AUTO' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'Finalization' -Value '0931-1615' -Context 'America/New_York · ALIGNED' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'VIX1D Source' -Value 'CBOE:VIX1D' -Context 'Annualized % · 1 min' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'VIX1D Timing' -Value '2026-09-04 15:59' -Context 'CURRENT · 1.0 min' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'VIX Source' -Value 'CBOE:VIX' -Context 'Annualized % · 1 min' -Role 'NEUTRAL'),
            (New-DashboardPlanRow -Kind 'METRIC' -Field 'VIX Timing' -Value '2026-09-04 15:59' -Context 'CURRENT · 1.0 min' -Role 'NEUTRAL')
        )
        Diagnostics = @(
            [pscustomobject]@{ Code='CAPTURE_TIME_STALE'; Owner='VALIDATION'; Severity='WARNING'; Blocking=$false; Row=(New-DashboardPlanRow -Kind 'DIAGNOSTIC' -Field '! CAPTURE_TIME_STALE' -Value 'STALE · Refresh the manual IV capture.' -Context 'Presentation warning only.' -Role 'WARNING') },
            [pscustomobject]@{ Code='AUTO_FEED_BEST_EFFORT'; Owner='DIAGNOSTICS'; Severity='INFO'; Blocking=$false; Row=(New-DashboardPlanRow -Kind 'DIAGNOSTIC' -Field 'i Info' -Value 'AUTO FEED · VIX CONTEXT' -Context 'No validity change.' -Role 'INFO') }
        )
        AlertRow = New-DashboardPlanRow -Kind 'METRIC' -Field 'Alerts' -Value '3 enabled' -Context 'Bar Close · configuration only, not delivery' -Role 'NEUTRAL'
    }
}

$canonical = Read-StrictUtf8 $canonicalPath
$commented = Read-StrictUtf8 $commentedPath
$compact = Read-StrictUtf8 $compactPath

Invoke-ContractTest 'Frozen 1.5.4 fixture and manifest are exact and immutable' {
    Assert-True (Test-Path -LiteralPath $baselineFixturePath -PathType Leaf) 'The frozen 1.5.4 Pine fixture is missing.'
    Assert-True (Test-Path -LiteralPath $baselineHashPath -PathType Leaf) 'The frozen 1.5.4 SHA-256 companion is missing.'
    Assert-True (Test-Path -LiteralPath $baselineDataPath -PathType Leaf) 'The machine-readable baseline manifest is missing.'

    $fixture = Read-StrictUtf8 $baselineFixturePath
    $manifest = Read-StrictUtf8 $baselineDataPath | ConvertFrom-Json
    Assert-Equal $manifest.schemaVersion 2 'The UI-overhaul fixture schema is not the source-aware version.'
    Assert-Equal (Get-PineVersion $fixture) $manifest.baseline.version 'The frozen fixture version disagrees with its manifest.'
    Assert-Equal (Get-Sha256Hex $baselineFixturePath) $manifest.baseline.sha256 'The frozen fixture SHA-256 disagrees with its manifest.'
    Assert-True ((Read-StrictUtf8 $baselineHashPath).StartsWith($manifest.baseline.sha256)) 'The companion hash does not identify the frozen fixture.'
    Assert-Equal (Get-Item -LiteralPath $baselineFixturePath).Length $manifest.baseline.bytes 'The frozen fixture byte count changed.'
    Assert-Equal (Get-Content -LiteralPath $baselineFixturePath).Count $manifest.baseline.lines 'The frozen fixture line count changed.'

    if ((Get-PineVersion $canonical) -eq $manifest.baseline.version) {
        Assert-Equal (Get-Sha256Hex $canonicalPath) $manifest.baseline.sha256 'The pre-edit canonical source no longer matches the approved baseline. Stop before successor work.'
    }
}

Invoke-ContractTest 'Golden fixture units and calculations are explicit and reproducible' {
    $manifest = Read-StrictUtf8 $baselineDataPath | ConvertFrom-Json
    Assert-Equal $manifest.numericCases.Count 4 'Exactly four frozen numeric cases are required.'

    foreach ($case in $manifest.numericCases) {
        Assert-True ($case.PSObject.Properties.Name -contains 'inputUnits') "Numeric case '$($case.id)' has no explicit input units."
        Assert-True ($case.PSObject.Properties.Name -contains 'expectedUnits') "Numeric case '$($case.id)' has no explicit expected units."
        Assert-Equal @($case.inputs.PSObject.Properties).Count @($case.inputUnits.PSObject.Properties).Count "Numeric case '$($case.id)' does not define every input unit."
        Assert-Equal @($case.expected.PSObject.Properties).Count @($case.expectedUnits.PSObject.Properties).Count "Numeric case '$($case.id)' does not define every expected unit."

        switch ($case.kind) {
            'direct-symmetric-atm' {
                $dailyIvPercent = ([double]$case.inputs.callDailyIvPercent + [double]$case.inputs.putDailyIvPercent) / 2.0
                $sigmaPoints = [double]$case.inputs.anchorPoints * ($dailyIvPercent / 100.0)
                Assert-Near $dailyIvPercent $case.expected.averageDailyIvPercent $case.tolerance.ivPercent "Numeric case '$($case.id)' daily IV changed."
                Assert-Near $sigmaPoints $case.expected.oneSigmaPoints $case.tolerance.points "Numeric case '$($case.id)' sigma points changed."
            }
            'annualized-atm' {
                $dailyIvPercent = (([double]$case.inputs.callAnnualIvPercent / [Math]::Sqrt([double]$case.inputs.tradingDaysPerYear)) + ([double]$case.inputs.putAnnualIvPercent / [Math]::Sqrt([double]$case.inputs.tradingDaysPerYear))) / 2.0
                Assert-Near $dailyIvPercent $case.expected.averageDailyIvPercent $case.tolerance.ivPercent "Numeric case '$($case.id)' annualized conversion changed."
            }
            { $_ -in @('vix1d-business-day', 'vix-calendar-day') } {
                $dailyVolDecimal = ([double]$case.inputs.indexValuePercent / 100.0) / [Math]::Sqrt([double]$case.inputs.annualizationDays)
                $sigmaPoints = [double]$case.inputs.anchorPoints * $dailyVolDecimal
                Assert-Near $dailyVolDecimal $case.expected.dailyVolDecimal $case.tolerance.dailyVolDecimal "Numeric case '$($case.id)' daily volatility changed."
                Assert-Near $sigmaPoints $case.expected.oneSigmaPoints $case.tolerance.points "Numeric case '$($case.id)' sigma points changed."
            }
            default {
                throw "Numeric case '$($case.id)' uses unknown kind '$($case.kind)'."
            }
        }
    }
}

Invoke-ContractTest 'Source-aware topology distinguishes baseline and successor contracts' {
    $manifest = Read-StrictUtf8 $baselineDataPath | ConvertFrom-Json
    $sources = @(
        [pscustomobject]@{ Name = 'frozen baseline'; Text = Read-StrictUtf8 $baselineFixturePath },
        [pscustomobject]@{ Name = 'current canonical'; Text = $canonical }
    )

    foreach ($source in $sources) {
        $version = Get-PineVersion $source.Text
        $contract = Get-SourceClassContract $version $manifest
        $executable = Get-ExecutablePine $source.Text
        $inventory = Get-PineAllocatedObjectInventory $source.Text
        Assert-Equal $inventory.lines $contract.allocatedLines "$($source.Name) allocated-line inventory violates its source class."
        Assert-Equal $inventory.labels $contract.allocatedLabels "$($source.Name) allocated-label inventory violates its source class."
        Assert-Equal $inventory.boxes $contract.allocatedBoxes "$($source.Name) allocated-box inventory violates its source class."
        Assert-Equal ([regex]::Matches($executable, 'request\.security\(').Count) $contract.requestSecurityCalls "$($source.Name) request topology changed."
        Assert-Equal ([regex]::Matches($executable, 'lookahead = barmerge\.lookahead_off').Count) $contract.lookaheadOffUses "$($source.Name) lookahead_off topology changed."
        Assert-Equal ([regex]::Matches($executable, 'barmerge\.lookahead_on').Count) $contract.lookaheadOnUses "$($source.Name) may not use lookahead_on."
        Assert-Equal ([regex]::Matches($executable, '(?m)^alertcondition\(').Count) $contract.alertConditions "$($source.Name) public alert topology changed."
        $inputCallCount = [regex]::Matches($executable, '\binput\.\w+\(').Count
        if ($contract.inputCallsRule -eq 'exact') {
            Assert-Equal $inputCallCount $contract.inputCalls "$($source.Name) input-call inventory violates its source class."
        }
        elseif ($contract.inputCallsRule -eq 'maximum') {
            Assert-True ($inputCallCount -le $contract.inputCalls) "$($source.Name) has $inputCallCount input calls; its source class permits at most $($contract.inputCalls)."
        }
        else {
            throw "$($source.Name) has unknown input-call rule '$($contract.inputCallsRule)'."
        }

        $tableMatch = [regex]::Match($executable, 'table\.new\([^,]+,\s*(?<columns>\d+|[A-Z][A-Z0-9_]*),\s*(?<rows>\d+|[A-Z][A-Z0-9_]*)')
        Assert-True $tableMatch.Success "$($source.Name) has no statically auditable table dimensions."
        Assert-Equal (Resolve-PineIntegerToken $tableMatch.Groups['columns'].Value $source.Text) $contract.tableColumns "$($source.Name) dashboard column capacity changed."
        Assert-Equal (Resolve-PineIntegerToken $tableMatch.Groups['rows'].Value $source.Text) $contract.tableRows "$($source.Name) dashboard row capacity changed."

        $limitsMatch = [regex]::Match($source.Text, 'max_lines_count = (?<lines>\d+), max_labels_count = (?<labels>\d+), max_boxes_count = (?<boxes>\d+)')
        Assert-True $limitsMatch.Success "$($source.Name) has no declared drawing maxima."
        Assert-Equal ([int]$limitsMatch.Groups['lines'].Value) $contract.declaredMaxLines "$($source.Name) max_lines_count changed."
        Assert-Equal ([int]$limitsMatch.Groups['labels'].Value) $contract.declaredMaxLabels "$($source.Name) max_labels_count changed."
        Assert-Equal ([int]$limitsMatch.Groups['boxes'].Value) $contract.declaredMaxBoxes "$($source.Name) max_boxes_count changed."

        if ($contract.requiresStatusBadge) {
            Assert-Equal ([regex]::Matches($executable, '(?im)^.*status.*badge.*label\.new\(').Count) 1 'The successor-only 66th label must be owned exclusively by one status badge allocation.'
        }
    }
}

Invoke-ContractTest 'Frozen alert titles messages thresholds order and gates remain exact' {
    $manifest = Read-StrictUtf8 $baselineDataPath | ConvertFrom-Json
    $alertSources = [ordered]@{
        'frozen baseline' = Read-StrictUtf8 $baselineFixturePath
        'current canonical' = $canonical
    }
    foreach ($sourceName in $alertSources.Keys) {
        $executable = Get-ExecutablePine $alertSources[$sourceName]
        $alertMatches = [regex]::Matches($executable, '(?m)^alertcondition\((?<condition>[^,\r\n]+),\s*"(?<title>[^"]+)",\s*"(?<message>[^"]+)"\)$')
        Assert-Equal $alertMatches.Count $manifest.alerts.Count "$sourceName alertcondition count disagrees with the manifest."

        foreach ($alert in ($manifest.alerts | Sort-Object order)) {
            $match = $alertMatches[[int]$alert.order - 1]
            $expectedCondition = "$($alert.selector) and alertEventAllowed and $($alert.event)"
            Assert-Equal $match.Groups['condition'].Value $expectedCondition "$sourceName alert $($alert.order) selector, eligibility gate, event, or order changed."
            Assert-Equal $match.Groups['title'].Value $alert.title "$sourceName alert $($alert.order) title changed."
            Assert-Equal $match.Groups['message'].Value $alert.message "$sourceName alert $($alert.order) message changed."
            Assert-Matches $executable "^bool $([regex]::Escape([string]$alert.event)) = $([regex]::Escape([string]$alert.eventExpression))$" "$sourceName alert $($alert.order) direction or threshold changed."
        }
    }
}

Invoke-ContractTest 'UI-overhaul evidence ledger has exact gate and traceability schemas' {
    Assert-True (Test-Path -LiteralPath $overhaulEvidencePath -PathType Leaf) 'The successor G0-G11 evidence ledger is missing.'
    $ledger = Read-StrictUtf8 $overhaulEvidencePath
    $allowedStatuses = @('NOT RUN', 'PASS', 'FAIL', 'BLOCKED', 'NOT APPLICABLE', 'WAIVED')
    $gateRows = [regex]::Matches($ledger, '(?m)^\| (?<gate>G(?:[0-9]|1[01])) \| (?<name>[^|]+) \| `(?<status>[^`]+)` \| `(?<source>SRC-[^`]+)` \|')
    Assert-Equal $gateRows.Count 12 'The ledger must contain one stable status row for every gate G0-G11.'
    for ($index = 0; $index -lt 12; $index++) {
        Assert-Equal $gateRows[$index].Groups['gate'].Value "G$index" 'The ledger gate order or identity changed.'
        Assert-True ($allowedStatuses -contains $gateRows[$index].Groups['status'].Value) "Gate G$index uses a prohibited evidence status."
        $sourceId = $gateRows[$index].Groups['source'].Value
        $sourcePattern = '(?m)^\| `' + [regex]::Escape($sourceId) + '` \|'
        Assert-Matches $ledger $sourcePattern "Gate G$index points to an undefined exact-source record."
    }

    foreach ($requiredField in @('Canonical file', 'Version', 'SHA-256', 'Bytes', 'Lines', 'Generated hashes', 'Git state', 'Context', 'Fixture', 'Timestamp', 'Observer', 'Limitations', 'Artifacts')) {
        Assert-True ($ledger.Contains($requiredField)) "The evidence schema is missing '$requiredField'."
    }

    foreach ($requirementRange in @('IE-01..IE-20', 'VS-01..VS-22', 'DP-01..DP-23', 'DU-01..DU-15', 'CU-01..CU-24', 'CC-001..CC-005', 'VM-01..VM-28')) {
        Assert-True ($ledger.Contains("``$requirementRange``")) "The traceability matrix does not map '$requirementRange'."
    }
}

Invoke-ContractTest 'RC identity and exact ten-group input inventory are present' {
    Assert-Equal (Get-PineVersion $canonical) '2.0.0-rc.5' 'Current working source must carry the approved 2.0.0-rc.5 release-candidate identity.'
    Assert-Matches $canonical '^indicator\("Implied Sigma Map", shorttitle = "Implied Sigma Map",' 'The stable public title or short title changed.'

    $expectedGroups = @(
        '01 · Quick Setup',
        '02 · Dashboard & Display',
        '03 · Sigma Map',
        '04 · Reference Levels',
        '05 · Labels & Chart',
        '06 · Validation & Warnings',
        '07 · CBOE Reference Maps',
        '08 · Advanced Calculation',
        '09 · Appearance',
        '10 · Alerts'
    )
    $mojibakeMiddleDot = ([string][char]0x00C2) + ([char]0x00B7)
    $mojibakeSigma = ([string][char]0x00CF) + ([char]0x0192)
    $expectedGroups = @($expectedGroups | ForEach-Object { $_.Replace($mojibakeMiddleDot, [string][char]0x00B7) })
    $groupMatches = [regex]::Matches($canonical, '(?m)^const string GROUP_\w+ = "(?<name>[^"]+)"$')
    Assert-Equal $groupMatches.Count $expectedGroups.Count 'The successor must declare exactly ten input groups.'
    $expectedGroupConstants = @('GROUP_QUICK', 'GROUP_DASHBOARD', 'GROUP_SIGMA', 'GROUP_REFERENCES', 'GROUP_LABELS', 'GROUP_VALIDATION', 'GROUP_CBOE', 'GROUP_ADVANCED', 'GROUP_APPEARANCE', 'GROUP_ALERTS')
    $previousFirstUse = -1
    for ($index = 0; $index -lt $expectedGroups.Count; $index++) {
        Assert-Equal $groupMatches[$index].Groups['name'].Value $expectedGroups[$index] "Input group $($index + 1) is out of order or renamed."
        $firstUse = $canonical.IndexOf("group = $($expectedGroupConstants[$index])", [StringComparison]::Ordinal)
        Assert-True ($firstUse -gt $previousFirstUse) "Input group $($index + 1) does not first appear in the approved order."
        $previousFirstUse = $firstUse
    }

    $expectedLabels = @(
        'Session Map', 'Anchor Source', 'Manual Anchor', 'ATM IV Input Method', 'ATM Straddle Mid (pts)', 'Call Daily IV (%)', 'Put Daily IV (%)', 'Call Annualized IV (%)', 'Put Annualized IV (%)', 'Expiration Preset', 'Option Expiration (YYYY-MM-DD)', 'Strike Validation Reference', 'ATM Strike', 'Underlying at IV Capture', 'IV Capture Time', 'IV Matches Selected Expiration', 'IV Entered From Current Capture',
        'Show Dashboard', 'Dashboard Detail', 'Dashboard Position', 'Dashboard Text Size', 'Custom · Session & Contract', 'Custom · IV & Expected Move', 'Custom · Sigma Levels', 'Custom · Reference Levels', 'Custom · Validation', 'Custom · Diagnostics',
        'Show ATM Sigma Map', 'Sigma Symmetry', 'Sigma Level Preset', 'Show Anchor Line', 'Custom · 0.50σ', 'Custom · 1.00σ', 'Custom · 1.50σ', 'Custom · 2.00σ', 'Custom · 3.00σ',
        'Previous Day High (PDH)', 'Previous Day Low (PDL)', 'Premarket High (PMH)', 'Premarket Low (PML)', 'Premarket Session', 'Premarket Timezone',
        'Level Label Content', 'Label Density', 'Label Size', 'Right Label Offset (bars)', 'Show Distance to Price', 'Highlight Nearest Sigma Pair', 'Chart Level Scope', 'Max Visible Distance (σ)', 'Sigma Zone Fill', 'Zone Transparency', 'Show Reference Labels',
        'IV Capture Max Age (minutes)', 'Call/Put IV Divergence Limit (%)', 'ATM Strike Max Distance (%)', 'Anchor/Capture Drift Limit (%)', 'Maximum Daily ATM IV (%)', 'On-Chart Status', 'Warning Detail', 'Show Review Warnings in Dashboard',
        'Show VIX1D Reference Map', 'VIX1D Symbol', 'Show VIX1D Labels', 'Show VIX 30D Reference Map', 'VIX Symbol', 'Show VIX Labels', 'VIX Benchmark Applicability', 'CBOE Feed Profile', 'CBOE Source Timeframe', 'Freshness Buffer (minutes)', 'Delayed Feed (minutes)', 'Catch-Up Buffer (minutes)', 'CBOE Final Session', 'CBOE Timezone', 'Vol Discount Ratio', 'Vol Premium Ratio',
        'Automatic RTH Session', 'Automatic RTH Timezone', 'Annualization Basis (trading days)', 'Sigma Projection Model', 'Movement Metric Reference', 'Preview Next-Session Movement Metrics',
        'Visual Style', 'Theme Contrast', 'Anchor Color', 'Sigma Color', 'Intermediate Sigma Color', 'Sigma Line Pattern', 'Sigma Line Weight', 'Sigma Transparency', 'VIX1D Color', 'VIX Color', 'Previous Day Color', 'Premarket Color', 'Reference Line Pattern', 'Reference Line Weight', 'Reference Transparency', 'Dashboard Background Transparency',
        'Alert Confirmation', 'Cross Above +0.50σ', 'Cross Below -0.50σ', 'Cross Above +1.00σ', 'Cross Below -1.00σ', 'Cross Above +1.50σ', 'Cross Below -1.50σ', 'Cross Above +2.00σ', 'Cross Below -2.00σ', 'Re-entry Below +1.00σ', 'Re-entry Above -1.00σ'
    )
    $expectedLabels = @($expectedLabels | ForEach-Object { $_.Replace($mojibakeMiddleDot, [string][char]0x00B7).Replace($mojibakeSigma, [string][char]0x03C3) })
    Assert-Equal $expectedLabels.Count 110 'The test inventory itself must contain exactly 110 approved labels.'
    $inputLines = @([regex]::Matches($canonical, '(?m)^(?:bool|int|float|string|color) \w+ = input\.\w+\([^\r\n]*\)$') | ForEach-Object Value)
    Assert-Equal $inputLines.Count 110 'The successor must expose exactly 110 input calls.'
    $inputText = $inputLines -join "`n"
    foreach ($label in $expectedLabels) {
        Assert-Equal ([regex]::Matches($inputText, '"' + [regex]::Escape($label) + '"').Count) 1 "Approved input label '$label' is missing or duplicated."
    }
}

Invoke-ContractTest 'RC inputs use exact display inline row and dependency contracts' {
    $inputMatches = [regex]::Matches($canonical, '(?m)^(?:bool|int|float|string|color) (?<variable>\w+) = input\.\w+\((?<arguments>[^\r\n]*)\)$')
    Assert-Equal $inputMatches.Count 110 'Input contract inspection requires the complete 110-call successor surface.'
    $inputByVariable = @{}
    foreach ($match in $inputMatches) {
        $variable = $match.Groups['variable'].Value
        Assert-True (-not $inputByVariable.ContainsKey($variable)) "Input variable '$variable' is duplicated."
        $inputByVariable[$variable] = $match.Groups['arguments'].Value
        Assert-True ($match.Groups['arguments'].Value.Contains('display = display.none')) "Input '$variable' does not explicitly suppress status-line output."
        Assert-True ($match.Groups['arguments'].Value.Contains('tooltip =')) "Input '$variable' has no approved tooltip."
    }

    $activeContracts = [ordered]@{
        manualAnchorPrice = 'usingManualAnchor'
        atmStraddleMidPts = 'usingStraddleInputMethod'
        callDailyIvPct = 'usingDirectInputMethod'
        putDailyIvPct = 'usingDirectInputMethod'
        callAnnualIvPct = 'usingAnnualizedInputMethod'
        putAnnualIvPct = 'usingAnnualizedInputMethod'
        expirationLabel = 'usingCustomExpiration'
        ivSnapshotUnderlyingPrice = 'usingCapturedUnderlyingReference'
        dashboardDetail = 'enableDashboard'
        dashboardPositionInput = 'enableDashboard'
        dashboardSize = 'enableDashboard'
        customDashboardSession = 'customDashboardActive'
        customDashboardIv = 'customDashboardActive'
        customDashboardSigma = 'customDashboardActive'
        customDashboardReferences = 'customDashboardActive'
        customDashboardValidation = 'customDashboardActive'
        customDashboardDiagnostics = 'customDashboardActive'
        atmMapShape = 'atmShapeInputActive'
        levelPreset = 'anyVolatilityMapEnabled'
        customShow050 = 'customSigmaInputsActive'
        customShow100 = 'customSigmaInputsActive'
        customShow150 = 'customSigmaInputsActive'
        customShow200 = 'customSigmaInputsActive'
        customShow300 = 'customSigmaInputsActive'
        premarketSession = 'premarketInputsActive'
        premarketTimezone = 'premarketInputsActive'
        labelDensity = 'labelsEnabled'
        labelSize = 'labelsEnabled'
        rightSideOffset = 'labelsEnabled'
        showPriceDistance = 'labelsEnabled'
        highlightNearestSigmaPair = 'showAtmMap'
        chartLevelScope = 'showAtmMap'
        maxVisibleDistanceSigma = 'withinDistanceScopeActive'
        sigmaZoneFill = 'showAtmMap'
        zoneTransparency = 'zoneFillActive'
        showMarketStructureLabels = 'anyReferenceLevelEnabled'
        ivCaptureMaxAgeMinutes = 'captureTimeProvided'
        callPutIvDivergenceLimitPct = 'selectedIvInputsNumericallyValid'
        atmStrikeDistanceThresholdPct = 'atmStrikeProvidedInput'
        anchorCaptureDriftLimitPct = 'captureUnderlyingProvidedInput'
        showReviewWarningsInDashboard = 'enableDashboard'
        vix1dSymbol = 'showVix1dMap'
        showVix1dLabels = 'showVix1dMap'
        vixSymbol = 'showVixMap'
        showVixLabels = 'showVixMap'
        vixBenchmarkApplicabilityInput = 'anyCboeMapEnabled'
        cboeFeedMode = 'anyCboeMapEnabled'
        cboeSourceTimeframe = 'anyCboeMapEnabled'
        freshnessBufferMinutes = 'anyCboeMapEnabled'
        delayedFeedMinutes = 'delayedFeedInputActive'
        catchUpBufferMinutes = 'nextSessionCboeInputsActive'
        cboeFinalSession = 'nextSessionCboeInputsActive'
        cboeTimezone = 'nextSessionCboeInputsActive'
        volDiscountThreshold = 'anyCboeMapEnabled'
        volPremiumThreshold = 'anyCboeMapEnabled'
        automaticRthSession = 'automaticAnchorInputActive'
        automaticRthTimezone = 'automaticAnchorInputActive'
        tradingDaysPerYear = 'usingAnnualizedInputMethod'
        previewNextSessionMovementMetrics = 'nextSessionSelected'
        customAnchorColor = 'customVisualStyle'
        customSigmaColor = 'customVisualStyle'
        customIntermediateColor = 'customVisualStyle'
        sigmaPattern = 'customVisualStyle'
        sigmaWeight = 'customVisualStyle'
        sigmaTransparency = 'customVisualStyle'
        customVix1dColor = 'customVix1dStyleActive'
        customVixColor = 'customVixStyleActive'
        customPreviousDayColor = 'customPriorDayStyleActive'
        customPremarketColor = 'customPremarketStyleActive'
        referencePattern = 'customVisualStyle'
        referenceWeight = 'customVisualStyle'
        referenceTransparency = 'customVisualStyle'
        dashboardBackgroundTransparency = 'enableDashboard'
        alertConfirmationMode = 'showAtmMap'
        enableCrossAbove050 = 'showAtmMap'
        enableCrossBelow050 = 'showAtmMap'
        enableCrossAbove100 = 'showAtmMap'
        enableCrossBelow100 = 'showAtmMap'
        enableCrossAbove150 = 'showAtmMap'
        enableCrossBelow150 = 'showAtmMap'
        enableCrossAbove200 = 'showAtmMap'
        enableCrossBelow200 = 'showAtmMap'
        enableReentryBelow100 = 'showAtmMap'
        enableReentryAbove100 = 'showAtmMap'
    }

    foreach ($variable in $inputByVariable.Keys) {
        $activeMatch = [regex]::Match($inputByVariable[$variable], 'active = (?<expression>[A-Za-z_]\w*)')
        if ($activeContracts.Contains($variable)) {
            Assert-True $activeMatch.Success "Input '$variable' is missing its active dependency."
            Assert-Equal $activeMatch.Groups['expression'].Value $activeContracts[$variable] "Input '$variable' uses the wrong active dependency."
        }
        else {
            Assert-True (-not $activeMatch.Success) "Top-level input '$variable' must remain editable without an active dependency."
        }
    }

    $expectedInlineIds = @('anchor', 'iv_method', 'daily_iv', 'annual_iv', 'expiration', 'contract', 'attestations', 'dashboard_layout', 'custom_1', 'custom_2', 'custom_3', 'custom_sigma_1', 'custom_sigma_2', 'prior_day', 'premarket', 'premarket_config', 'freshness', 'cboe_final', 'ratios', 'alert_050', 'alert_100', 'alert_150', 'alert_200', 'alert_reentry')
    $inlineConstants = @{}
    foreach ($match in [regex]::Matches($canonical, '(?m)^const string (?<constant>INLINE_\w+) = "(?<id>[a-z0-9_]+)"$')) {
        $inlineConstants[$match.Groups['constant'].Value] = $match.Groups['id'].Value
    }
    $inlineIds = @($inputMatches | ForEach-Object {
        $match = [regex]::Match($_.Groups['arguments'].Value, 'inline = (?<token>INLINE_\w+|"[a-z0-9_]+")')
        if ($match.Success) {
            $token = $match.Groups['token'].Value
            if ($token.StartsWith('"')) { $token.Trim('"') } else { Assert-True $inlineConstants.ContainsKey($token) "Undefined inline constant '$token'."; $inlineConstants[$token] }
        }
    } | Sort-Object -Unique)
    Assert-Equal ($inlineIds -join ',') (($expectedInlineIds | Sort-Object) -join ',') 'Inline identifiers changed or are incomplete.'

    $rowKeys = [System.Collections.Generic.HashSet[string]]::new()
    $quickRowKeys = [System.Collections.Generic.HashSet[string]]::new()
    $inlineCounts = @{}
    for ($index = 0; $index -lt $inputMatches.Count; $index++) {
        $arguments = $inputMatches[$index].Groups['arguments'].Value
        $groupMatch = [regex]::Match($arguments, 'group = (?<group>GROUP_\w+)')
        Assert-True $groupMatch.Success "Input '$($inputMatches[$index].Groups['variable'].Value)' has no group."
        $group = $groupMatch.Groups['group'].Value
        $inlineMatch = [regex]::Match($arguments, 'inline = (?<token>INLINE_\w+|"[a-z0-9_]+")')
        $rowKey = "$group/single-$index"
        if ($inlineMatch.Success) {
            $inlineToken = $inlineMatch.Groups['token'].Value
            $inlineId = if ($inlineToken.StartsWith('"')) { $inlineToken.Trim('"') } else { $inlineConstants[$inlineToken] }
            $rowKey = "$group/$inlineId"
            if (-not $inlineCounts.ContainsKey($rowKey)) { $inlineCounts[$rowKey] = 0 }
            $inlineCounts[$rowKey] += 1
        }
        $null = $rowKeys.Add($rowKey)
        if ($group -eq 'GROUP_QUICK') { $null = $quickRowKeys.Add($rowKey) }
    }
    Assert-Equal $quickRowKeys.Count 10 'Quick Setup must render in exactly ten semantic rows.'
    Assert-Equal $rowKeys.Count 86 'The approved inline layout must resolve to 86 semantic rows.'
    Assert-True ($rowKeys.Count -le [Math]::Floor(131 * 0.70)) 'Rendered input rows were not reduced by at least 30 percent.'
    foreach ($count in $inlineCounts.Values) { Assert-True ($count -le 4) 'An inline row exceeds the four-control maximum.' }
    Assert-NotMatches ($inputMatches.Value -join "`n") 'Configuration Level|Disable Strict Validation' 'Prohibited configuration-bypass inputs were introduced.'
}

Invoke-ContractTest 'RC calculation inputs retain approved units defaults options and limits' {
    foreach ($requiredContract in @(
        'input.string(MAP_CURRENT, "Session Map", options = [MAP_CURRENT, MAP_NEXT]',
        'input.string(ANCHOR_AUTO, "Anchor Source", options = [ANCHOR_AUTO, ANCHOR_MANUAL]',
        'input.float(0.0, "Manual Anchor", minval = 0.0, step = 0.01',
        'input.string(METHOD_DIRECT, "ATM IV Input Method", options = [METHOD_DIRECT, METHOD_ANNUAL, METHOD_STRADDLE]',
        'input.float(0.0, "ATM Straddle Mid (pts)", minval = 0.0, step = 0.05',
        'input.float(0.0, "Call Daily IV (%)", minval = 0.0, step = 0.0001',
        'input.float(0.0, "Put Daily IV (%)", minval = 0.0, step = 0.0001',
        'input.float(0.0, "Call Annualized IV (%)", minval = 0.0, step = 0.01',
        'input.float(0.0, "Put Annualized IV (%)", minval = 0.0, step = 0.01',
        'input.string(EXPIRATION_MODE_CUSTOM, "Expiration Preset", options = [EXPIRATION_MODE_CUSTOM, EXPIRATION_MODE_0DTE, EXPIRATION_MODE_1DTE]',
        'input.string("", "Option Expiration (YYYY-MM-DD)"',
        'input.string(SNAPSHOT_REFERENCE_MANUAL, "Strike Validation Reference", options = [SNAPSHOT_REFERENCE_MANUAL, SNAPSHOT_REFERENCE_ANCHOR]',
        'input.float(0.0, "ATM Strike", minval = 0.0, step = 0.01',
        'input.float(0.0, "Underlying at IV Capture", minval = 0.0, step = 0.01',
        'input.time(0, "IV Capture Time"',
        'input.int(15, "IV Capture Max Age (minutes)", minval = 1, maxval = 240',
        'input.float(25.0, "Call/Put IV Divergence Limit (%)", minval = 0.0, maxval = 200.0, step = 1.0',
        'input.float(0.50, "ATM Strike Max Distance (%)", minval = 0.05, maxval = 10.0, step = 0.05',
        'input.float(0.75, "Anchor/Capture Drift Limit (%)", minval = 0.05, maxval = 10.0, step = 0.05',
        'input.float(10.0, "Maximum Daily ATM IV (%)", minval = 0.10, maxval = 100.0, step = 0.10',
        'input.timeframe("1", "CBOE Source Timeframe", options = ["1", "3", "5"]',
        'input.int(2, "Freshness Buffer (minutes)", minval = 0, maxval = 15',
        'input.int(15, "Delayed Feed (minutes)", minval = 1, maxval = 60',
        'input.int(2, "Catch-Up Buffer (minutes)", minval = 0, maxval = 15',
        'input.session("0931-1615", "CBOE Final Session"',
        'input.float(0.80, "Vol Discount Ratio", minval = 0.01, step = 0.05',
        'input.float(1.20, "Vol Premium Ratio", minval = 0.01, step = 0.05',
        'input.session("0930-1600", "Automatic RTH Session"',
        'input.int(252, "Annualization Basis (trading days)", minval = 1, maxval = 366',
        'input.string(PROJECTION_LINEAR, "Sigma Projection Model", options = [PROJECTION_LINEAR, PROJECTION_LOGNORMAL]'
    )) {
        Assert-True ($canonical.Contains($requiredContract)) "Missing calculation-bearing input contract: $requiredContract"
    }
    Assert-Matches $canonical '^const string ANCHOR_AUTO = "Automatic RTH Close"$' 'Automatic Anchor option copy is not exact.'
    Assert-Matches $canonical '^const string ANCHOR_MANUAL = "Manual Price"$' 'Manual Anchor option copy is not exact.'
    Assert-Matches $canonical '^const string METHOD_DIRECT = "Direct Daily IV"$' 'Direct IV option copy is not exact.'
    Assert-Matches $canonical '^const string METHOD_ANNUAL = "Annualized IV"$' 'Annualized IV option copy is not exact.'
    Assert-Matches $canonical '^const string SNAPSHOT_REFERENCE_MANUAL = "Underlying at IV Capture"$' 'Strike reference option copy is not exact.'
}

Invoke-ContractTest 'Manual IV capture diagnostics honor exact temporal boundaries' {
    $referenceClock = 2000000000000L
    $minute = 60000L

    $unset = Get-CaptureDiagnosticFacts $true $true 0L $referenceClock 15.0 $true
    Assert-True $unset.Missing 'An unset eligible capture time must emit CAPTURE_TIME_MISSING.'
    Assert-True (-not $unset.Future -and -not $unset.Stale -and -not $unset.BarRelative) 'A missing capture time must suppress future, stale, and bar-relative facts.'

    $atLimit = Get-CaptureDiagnosticFacts $true $true ($referenceClock - 15L * $minute) $referenceClock 15.0 $true
    Assert-Near $atLimit.AgeMinutes 15.0 0.0000001 'Exact capture-age calculation changed.'
    Assert-True (-not $atLimit.Stale) 'Age exactly at the configured limit must remain acceptable.'

    $pastLimit = Get-CaptureDiagnosticFacts $true $true ($referenceClock - 900001L) $referenceClock 15.0 $true
    Assert-True $pastLimit.Stale 'Age above the configured limit must emit CAPTURE_TIME_STALE.'

    $aheadOneMinute = Get-CaptureDiagnosticFacts $true $true ($referenceClock + $minute) $referenceClock 15.0 $true
    Assert-Near $aheadOneMinute.AgeMinutes -1.0 0.0000001 'The future-age sign must not be clamped.'
    Assert-True (-not $aheadOneMinute.Future) 'Exactly one minute ahead must remain within the fixed tolerance.'

    $aheadPastTolerance = Get-CaptureDiagnosticFacts $true $true ($referenceClock + $minute + 1L) $referenceClock 15.0 $true
    Assert-True $aheadPastTolerance.Future 'More than one minute ahead must emit CAPTURE_TIME_FUTURE.'
    Assert-True (-not $aheadPastTolerance.Stale) 'A future timestamp must not also emit stale.'

    $historical = Get-CaptureDiagnosticFacts $true $true ($referenceClock - 5L * $minute) $referenceClock 15.0 $false
    Assert-True $historical.BarRelative 'Historical/replay age must emit CAPTURE_TIME_BAR_RELATIVE.'
    Assert-True (-not $historical.Stale -and -not $historical.Future) 'A within-limit historical timestamp should add only its bar-relative disclosure.'

    $invalidIv = Get-CaptureDiagnosticFacts $false $true 0L $referenceClock 15.0 $true
    Assert-True (-not $invalidIv.Eligible -and -not $invalidIv.Missing -and $null -eq $invalidIv.AgeMinutes) 'Invalid selected IV must suppress all capture-time diagnostics.'
}

Invoke-ContractTest 'Call Put divergence uses resolved daily legs and strict greater-than limits' {
    $equal = Get-IvDivergenceFacts 2.0 2.0 0.0 $true $true
    Assert-Near $equal.DivergencePercent 0.0 0.0000001 'Equal Call and Put IV must resolve to zero divergence.'
    Assert-True (-not $equal.High) 'Divergence equal to the limit must not warn.'

    $forty = Get-IvDivergenceFacts 2.0 3.0 40.0 $true $true
    Assert-Near $forty.DivergencePercent 40.0 0.0000001 'Call 2 percent and Put 3 percent must resolve to 40 percent divergence.'
    Assert-True (-not $forty.High) 'Divergence exactly at 40 percent must not warn at a 40 percent limit.'

    $above = Get-IvDivergenceFacts 2.0 3.0 39.999 $true $true
    Assert-True $above.High 'Divergence above the configured limit must emit IV_DIVERGENCE_HIGH.'

    $annualCall = 15.0 / [Math]::Sqrt(252.0)
    $annualPut = 17.0 / [Math]::Sqrt(252.0)
    $annual = Get-IvDivergenceFacts $annualCall $annualPut 12.5 $true $true
    Assert-Near $annual.DivergencePercent 12.5 0.0000001 'Annualized legs must be converted individually before divergence.'
    Assert-True (-not $annual.High) 'Annualized divergence exactly at the limit must not warn.'

    $invalid = Get-IvDivergenceFacts $null 3.0 25.0 $false $true
    Assert-True ($null -eq $invalid.DivergencePercent -and -not $invalid.High) 'An invalid selected leg must suppress divergence diagnostics.'
}

Invoke-ContractTest 'Manual IV warning facts are centralized and cannot gate calculations' {
    foreach ($code in @('CAPTURE_TIME_MISSING', 'CAPTURE_TIME_STALE', 'CAPTURE_TIME_FUTURE', 'CAPTURE_TIME_BAR_RELATIVE', 'IV_DIVERGENCE_HIGH')) {
        $codePattern = '^const string DIAG_' + $code + ' = "' + $code + '"$'
        Assert-Matches $canonical $codePattern "Diagnostic code '$code' is not centrally defined."
    }
    Assert-Matches $canonical '^int ivCaptureReferenceClock = barstate\.isrealtime and barstate\.islast \? timenow : time_close$' 'Capture age must use timenow only on the realtime last bar and time_close otherwise.'
    Assert-Matches $canonical '^\s*ivCaptureAgeMinutes := \(ivCaptureReferenceClock - ivCaptureTime\) / 60000\.0$' 'Capture age must preserve its signed unrounded minute value.'
    Assert-Matches $canonical '^bool captureTimeFuture = .*ivCaptureAgeMinutes < -1\.0$' 'The future threshold must be strictly below negative one minute.'
    Assert-Matches $canonical '^bool captureTimeStale = .*not captureTimeFuture.*ivCaptureAgeMinutes > ivCaptureMaxAgeMinutes$' 'The stale threshold must be strict and suppressed by future classification.'
    Assert-Matches $canonical '^\s*ivDivergencePct := math\.abs\(callDailyAtmIvPct - putDailyAtmIvPct\) / finalDailyAtmIvPct \* 100\.0$' 'Divergence must use resolved daily legs and their unrounded mean.'
    Assert-Matches $canonical '^bool ivDivergenceHigh = .*ivDivergencePct > callPutIvDivergenceLimitPct$' 'Divergence warning must use a strict greater-than boundary.'
    Assert-Matches $canonical 'MISSING . Add IV Capture Time\.' 'Missing-capture copy changed.'
    Assert-Matches $canonical 'MISMATCH . IV Capture Time is ahead of the reference clock\.' 'Future-capture copy changed.'
    Assert-Matches $canonical 'INFO . IV age is bar-relative; live freshness unverified\.' 'Historical/replay disclosure copy changed.'
    Assert-Matches $canonical 'DIVERGENCE . Call/Put IV differs by ' 'Divergence copy changed.'

    foreach ($frozenAssignment in @('anchorValid', 'ivInputsValid', 'atmSigmaSymmetricPoints', 'atmUpperSigmaPoints', 'atmLowerSigmaPoints', 'atmMapValid', 'comparisonInputsAcceptable', 'comparisonTimingAcceptable', 'comparisonAcceptable', 'mapIsValid', 'alertEventAllowed')) {
        $assignment = [regex]::Match($canonical, "(?m)^(?:bool|float) $frozenAssignment = (?<expression>[^\r\n]+)$")
        Assert-True $assignment.Success "Frozen assignment '$frozenAssignment' is no longer directly auditable."
        Assert-NotMatches $assignment.Groups['expression'].Value '(?i)capture|divergence|diagnostic|warning|aggregate|status' "Warning-only facts leaked into frozen assignment '$frozenAssignment'."
    }
}

Invoke-ContractTest 'Component and aggregate resolvers cover the operational truth table' {
    Assert-Equal (Resolve-ComponentAvailability $false $false $false) 'DISABLED' 'An unselected component must be DISABLED.'
    Assert-Equal (Resolve-ComponentAvailability $true $true $false) 'VALID' 'A selected valid component must be VALID.'
    Assert-Equal (Resolve-ComponentAvailability $true $false $true) 'WAITING' 'A selected temporal-only component must be WAITING.'
    Assert-Equal (Resolve-ComponentAvailability $true $false $false) 'BLOCKED' 'A selected non-temporal failure must be BLOCKED.'
    Assert-Equal (Resolve-ComponentAvailability $false $true $true) 'DISABLED' 'Disabled must take precedence over stale internal flags.'

    $aggregateCases = @(
        @{ Id = 'all-valid'; Enabled = 3; Valid = 3; AllWaiting = $false; Global = $false; Warning = $false; Comparison = $false; Expected = 'READY' },
        @{ Id = 'no-map'; Enabled = 0; Valid = 0; AllWaiting = $false; Global = $false; Warning = $false; Comparison = $false; Expected = 'INVALID' },
        @{ Id = 'global-block'; Enabled = 2; Valid = 2; AllWaiting = $false; Global = $true; Warning = $false; Comparison = $false; Expected = 'INVALID' },
        @{ Id = 'all-waiting'; Enabled = 2; Valid = 0; AllWaiting = $true; Global = $false; Warning = $false; Comparison = $false; Expected = 'WAITING' },
        @{ Id = 'wait-plus-block'; Enabled = 2; Valid = 0; AllWaiting = $false; Global = $false; Warning = $false; Comparison = $false; Expected = 'INVALID' },
        @{ Id = 'atm-block-vix-valid'; Enabled = 2; Valid = 1; AllWaiting = $false; Global = $false; Warning = $false; Comparison = $true; Expected = 'PARTIAL' },
        @{ Id = 'atm-valid-vix-wait'; Enabled = 2; Valid = 1; AllWaiting = $false; Global = $false; Warning = $true; Comparison = $true; Expected = 'PARTIAL' },
        @{ Id = 'all-valid-warning'; Enabled = 2; Valid = 2; AllWaiting = $false; Global = $false; Warning = $true; Comparison = $false; Expected = 'REVIEW' },
        @{ Id = 'all-valid-comparison'; Enabled = 2; Valid = 2; AllWaiting = $false; Global = $false; Warning = $false; Comparison = $true; Expected = 'REVIEW' },
        @{ Id = 'info-only'; Enabled = 1; Valid = 1; AllWaiting = $false; Global = $false; Warning = $false; Comparison = $false; Expected = 'READY' }
    )
    foreach ($case in $aggregateCases) {
        $actual = Resolve-AggregateOperationalState $case.Enabled $case.Valid $case.AllWaiting $case.Global $case.Warning $case.Comparison
        Assert-Equal $actual $case.Expected "Aggregate case '$($case.Id)' failed."
    }
}

Invoke-ContractTest 'Primary diagnostic priority enforces every critical cascade suppression' {
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ CHART_NON_STANDARD = $true; ATM_IV_INVALID = $true; CBOE_STALE = $true }) 'CHART_NON_STANDARD' 'The global chart blocker must suppress derivative diagnostics.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ NO_MAP_SELECTED = $true; ATM_IV_INVALID = $true }) 'NO_MAP_SELECTED' 'NO_MAP_SELECTED must suppress component diagnostics.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ ANCHOR_TIMEFRAME_UNSUPPORTED = $true; ANCHOR_INVALID = $true }) 'ANCHOR_TIMEFRAME_UNSUPPORTED' 'Unsupported Anchor timeframe must suppress generic Anchor invalid.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ WAIT_RTH_CLOSE = $true; ANCHOR_INVALID = $true }) 'WAIT_RTH_CLOSE' 'Expected RTH wait must suppress generic Anchor invalid.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ ATM_IV_INVALID = $true; CAPTURE_TIME_MISSING = $true; IV_DIVERGENCE_HIGH = $true }) 'ATM_IV_INVALID' 'Invalid ATM IV must suppress capture and divergence noise.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ CBOE_SOURCE_TF_INVALID = $true; CBOE_FINAL_TIME_MISALIGNED = $true; WAIT_CBOE_FINAL = $true; VIX_UNAVAILABLE = $true; CBOE_STALE = $true; CBOE_SOURCE_MISMATCH = $true }) 'CBOE_SOURCE_TF_INVALID' 'Invalid CBOE source timeframe must suppress all dependent CBOE symptoms.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ CBOE_FINALIZATION_TF_UNSUPPORTED = $true; WAIT_HOST_UPDATE = $true; VIX1D_UNAVAILABLE = $true }) 'CBOE_FINALIZATION_TF_UNSUPPORTED' 'Unsupported finalization timeframe must suppress waits and unavailability.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ CBOE_FINAL_TIME_MISALIGNED = $true; WAIT_CBOE_FINAL = $true; VIX_UNAVAILABLE = $true }) 'CBOE_FINAL_TIME_MISALIGNED' 'Misaligned final time must suppress final wait and unavailable copy.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ WAIT_HOST_UPDATE = $true; WAIT_CBOE_FINAL = $true; CBOE_STALE = $true }) 'WAIT_HOST_UPDATE' 'Host-update wait must suppress final-observation and stale symptoms for the waiting component.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ WAIT_CBOE_FINAL = $true; CBOE_STALE = $true }) 'WAIT_CBOE_FINAL' 'Final-observation wait must suppress generic stale symptoms for the waiting component.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ VIX1D_UNAVAILABLE = $true; WAIT_CBOE_FINAL = $true }) 'VIX1D_UNAVAILABLE' 'A blocked component must precede an independent component wait.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ VIX1D_UNAVAILABLE = $true; CBOE_STALE = $true; CUSTOM_VOL_SOURCE = $true }) 'VIX1D_UNAVAILABLE' 'Component unavailability must suppress stale and custom-source warnings.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ STRIKE_REFERENCE_MISSING = $true; STRIKE_DISTANCE_EXCEEDED = $true }) 'STRIKE_REFERENCE_MISSING' 'Missing strike reference must suppress distance copy.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ CAPTURE_TIME_MISSING = $true; CAPTURE_TIME_FUTURE = $true; CAPTURE_TIME_STALE = $true; CAPTURE_TIME_BAR_RELATIVE = $true }) 'CAPTURE_TIME_MISSING' 'Missing capture time must suppress all derived time facts.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ CAPTURE_TIME_FUTURE = $true; CAPTURE_TIME_STALE = $true }) 'CAPTURE_TIME_FUTURE' 'Future capture time must suppress stale.'
    Assert-Equal (Get-PrimaryDiagnosticForFacts @{ CUSTOM_VOL_SOURCE = $true; VIX_UNAVAILABLE = $true }) 'VIX_UNAVAILABLE' 'Custom-source verification must be deferred while its component is blocked.'
}

Invoke-ContractTest 'Diagnostic catalog and status pipeline are centralized and one way' {
    $diagnosticCodes = @(
        'CHART_NON_STANDARD', 'ANCHOR_TIMEFRAME_UNSUPPORTED', 'NO_MAP_SELECTED', 'WAIT_RTH_CLOSE', 'ANCHOR_INVALID',
        'ATM_IV_INVALID', 'EXPIRATION_MISSING', 'EXPIRATION_INVALID', 'STRIKE_REFERENCE_MISSING', 'STRIKE_DISTANCE_EXCEEDED', 'ATTESTATION_EXPIRATION_MISSING', 'ATTESTATION_CAPTURE_MISSING', 'CAPTURE_TIME_MISSING', 'CAPTURE_TIME_STALE', 'CAPTURE_TIME_FUTURE', 'CAPTURE_TIME_BAR_RELATIVE', 'IV_DIVERGENCE_HIGH', 'ANCHOR_CAPTURE_DRIFT', 'INTRADAY_RTH_ALIGNMENT',
        'CBOE_FINALIZATION_TF_UNSUPPORTED', 'CBOE_SOURCE_TF_INVALID', 'CBOE_FINAL_TIME_MISALIGNED', 'WAIT_HOST_UPDATE', 'WAIT_CBOE_FINAL', 'VIX1D_UNAVAILABLE', 'VIX_UNAVAILABLE', 'CBOE_STALE', 'CBOE_EXPECTED_DELAY', 'CBOE_SOURCE_MISMATCH', 'CBOE_HISTORICAL_UNVERIFIED', 'CUSTOM_VOL_SOURCE',
        'CONTEXT_THRESHOLDS_INVALID', 'AUTO_FEED_BEST_EFFORT', 'BENCHMARK_CONTEXT_ONLY'
    )
    Assert-Equal ($diagnosticCodes | Sort-Object -Unique).Count 34 'The approved catalog must contain 34 unique codes.'
    Assert-Equal ([regex]::Matches($canonical, '(?m)^const string DIAG_[A-Z0-9_]+ = "[A-Z0-9_]+"$').Count) 34 'The Pine catalog must define exactly 34 stable diagnostic codes.'
    foreach ($code in $diagnosticCodes) {
        $definition = '^const string DIAG_' + $code + ' = "' + $code + '"$'
        Assert-Matches $canonical $definition "Diagnostic '$code' is missing or renamed."
        Assert-True ([regex]::Matches($canonical, "\bDIAG_$code\b").Count -ge 5) "Diagnostic '$code' lacks centralized scope, severity, action, message, effect, or selection coverage."
    }

    foreach ($state in @('READY', 'WAITING', 'REVIEW', 'PARTIAL', 'INVALID')) {
        Assert-Matches $canonical ('^const string AGGREGATE_' + $state + ' = "' + $state + '"$') "Aggregate state '$state' is missing."
    }
    foreach ($component in @('DISABLED', 'VALID', 'WAITING', 'BLOCKED')) {
        Assert-Matches $canonical ('^const string COMPONENT_' + $component + ' = "' + $component + '"$') "Component state '$component' is missing."
    }
    Assert-Matches $canonical '^\s*if stateValue == SEVERITY_INFO$' 'The semantic symbol resolver must distinguish informational state.'
    Assert-Matches $canonical '^\s*result := "i"$' 'The informational semantic symbol is missing.'
    foreach ($functionName in @('f_component_availability', 'f_aggregate_state', 'f_state_symbol', 'f_diagnostic_scope', 'f_diagnostic_severity', 'f_diagnostic_action', 'f_diagnostic_message', 'f_diagnostic_effect')) {
        Assert-Matches $canonical ("^$functionName\(") "Central resolver '$functionName' is missing."
    }
    Assert-Matches $canonical '^string atmComponentAvailability = f_component_availability\(displayAtmMap, atmMapValid, atmComponentWaiting\)$' 'ATM availability is not derived from frozen truth.'
    Assert-Matches $canonical '^string vix1dComponentAvailability = f_component_availability\(displayVix1dMap, vix1dMapValid, vix1dComponentWaiting\)$' 'VIX1D availability is not derived from frozen truth.'
    Assert-Matches $canonical '^string vixComponentAvailability = f_component_availability\(displayVixMap, vixMapValid, vixComponentWaiting\)$' 'VIX availability is not derived from frozen truth.'
    Assert-Matches $canonical '^string aggregateState = f_aggregate_state\(enabledMapCount, validEnabledMapCount, everyEnabledMapWaiting, globalBlockingCondition, activeWarningDiagnostic, relevantComparisonUnacceptable\)$' 'Aggregate state does not follow the approved one-way resolver boundary.'

    Assert-Matches $canonical '^bool atmComponentWaiting = displayAtmMap and waitingForRthClose and ivInputsValid$' 'ATM WAITING must mean the Anchor wait is the sole blocking cause.'
    Assert-Matches $canonical '^bool vix1dComponentWaiting = displayVix1dMap and \(\(waitingForRthClose and vix1dDataValid\) or waitingForVix1dFinal\)$' 'VIX1D WAITING must exclude independent data/configuration blockers.'
    Assert-Matches $canonical '^bool vixComponentWaiting = displayVixMap and \(\(waitingForRthClose and vixDataValid\) or waitingForVixFinal\)$' 'VIX WAITING must exclude independent data/configuration blockers.'
    Assert-Matches $canonical '^bool diagnosticAtmIvInvalid = manualIvContextRelevant and not ivInputsValid$' 'ATM IV invalid must remain visible as a comparison-only blocker when only a CBOE map is enabled.'
    Assert-Matches $canonical '^bool diagnosticVix1dUnavailable = vix1dComponentAvailability == COMPONENT_BLOCKED$' 'VIX1D unavailable must exclude its expected temporal waits.'
    Assert-Matches $canonical '^bool diagnosticVixUnavailable = vixComponentAvailability == COMPONENT_BLOCKED$' 'VIX unavailable must exclude its expected temporal waits.'

    $primaryBlock = [regex]::Match($canonical, '(?ms)^// Stable priority order.*?^string primaryDiagnosticScope =').Value
    Assert-True ($primaryBlock.Length -gt 0) 'The primary diagnostic resolver is not statically auditable.'
    Assert-Matches $primaryBlock '^else if diagnosticAtmIvInvalid and displayAtmMap$' 'Enabled ATM invalid must be treated as a component blocker.'
    Assert-Equal ([regex]::Matches($primaryBlock, 'primaryDiagnosticCode := DIAG_ATM_IV_INVALID').Count) 2 'ATM IV invalid needs one enabled-component tier and one comparison-only tier.'
    Assert-True ($primaryBlock.IndexOf('primaryDiagnosticCode := DIAG_VIX1D_UNAVAILABLE', [StringComparison]::Ordinal) -lt $primaryBlock.IndexOf('primaryDiagnosticCode := DIAG_WAIT_HOST_UPDATE', [StringComparison]::Ordinal)) 'Component blockers must precede independent component waits.'

    $scopeBlock = [regex]::Match($canonical, '(?ms)^f_diagnostic_scope\(.*?^f_diagnostic_severity\(').Value
    Assert-Matches $scopeBlock 'DIAG_CBOE_SOURCE_MISMATCH or diagnosticCode == DIAG_CBOE_HISTORICAL_UNVERIFIED or diagnosticCode == DIAG_CONTEXT_THRESHOLDS_INVALID' 'Comparison-only CBOE diagnostics must use comparison scope.'

    foreach ($frozenAssignment in @('anchorValid', 'atmMapValid', 'vix1dMapValid', 'vixMapValid', 'comparisonAcceptable', 'mapIsValid', 'alertEventAllowed')) {
        $assignment = [regex]::Match($canonical, "(?m)^bool $frozenAssignment = (?<expression>[^\r\n]+)$")
        Assert-True $assignment.Success "Frozen assignment '$frozenAssignment' is no longer directly auditable."
        Assert-NotMatches $assignment.Groups['expression'].Value '(?i)aggregate|componentAvailability|diagnostic|warningDetail|showReviewWarnings|onChartStatus|statusBadge|validationMessage|validationColor' "Presentation state leaked backward into '$frozenAssignment'."
    }
}

Invoke-ContractTest 'Dashboard field policies match the approved four-mode matrix' {
    $policyCases = @(
        @{ Field = 'STATUS_OVERALL'; Compact = 'FIELD_POLICY_ALWAYS'; Standard = 'FIELD_POLICY_ALWAYS'; Advanced = 'FIELD_POLICY_ALWAYS'; Custom = 'FIELD_POLICY_ALWAYS' },
        @{ Field = 'STATUS_PRIMARY_ACTION'; Compact = 'FIELD_POLICY_ATTENTION'; Standard = 'FIELD_POLICY_ATTENTION'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'FIELD_POLICY_CUSTOM_PRIMARY' },
        @{ Field = 'STATUS_COMPONENTS'; Compact = 'FIELD_POLICY_PARTIAL'; Standard = 'FIELD_POLICY_ATTENTION'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customValidation ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'SESSION_MAP'; Compact = 'FIELD_POLICY_ALWAYS'; Standard = 'FIELD_POLICY_ALWAYS'; Advanced = 'FIELD_POLICY_ALWAYS'; Custom = 'customSession ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'SESSION_ENABLED_MAPS'; Compact = 'FIELD_POLICY_NO'; Standard = 'FIELD_POLICY_ALWAYS'; Advanced = 'FIELD_POLICY_ALWAYS'; Custom = 'customSession ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'ANCHOR_SUMMARY'; Compact = 'FIELD_POLICY_ALWAYS'; Standard = 'FIELD_POLICY_ALWAYS'; Advanced = 'FIELD_POLICY_ALWAYS'; Custom = 'customSession ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'ANCHOR_DETAIL'; Compact = 'FIELD_POLICY_MANUAL_OR_ATTENTION'; Standard = 'FIELD_POLICY_ALWAYS'; Advanced = 'FIELD_POLICY_ALWAYS'; Custom = 'customSession ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'CONTRACT_EXPIRATION_DTE'; Compact = 'FIELD_POLICY_RELEVANT'; Standard = 'FIELD_POLICY_RELEVANT'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customSession ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'CONTRACT_STRIKE'; Compact = 'FIELD_POLICY_PRIMARY_ONLY'; Standard = 'FIELD_POLICY_SUPPLIED_OR_ATTENTION'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customSession ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'CONTRACT_STRIKE_REFERENCE'; Compact = 'FIELD_POLICY_NO'; Standard = 'FIELD_POLICY_SUPPLIED'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customSession ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'IV_METHOD'; Compact = 'FIELD_POLICY_NO'; Standard = 'FIELD_POLICY_RELEVANT'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customIv ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'IV_CAPTURE'; Compact = 'FIELD_POLICY_RELEVANT'; Standard = 'FIELD_POLICY_RELEVANT'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customIv ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'IV_ATM_SUMMARY'; Compact = 'FIELD_POLICY_RELEVANT'; Standard = 'FIELD_POLICY_RELEVANT'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customIv ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'IV_CALL_PUT_LEGS'; Compact = 'FIELD_POLICY_ENCODED_IN_SUMMARY'; Standard = 'FIELD_POLICY_ASYMMETRIC_OR_ATTENTION'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customIv ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'IV_DIVERGENCE'; Compact = 'FIELD_POLICY_PRIMARY_ONLY'; Standard = 'FIELD_POLICY_ATTENTION'; Advanced = 'FIELD_POLICY_CALCULABLE'; Custom = 'customIv ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'MOVE_ATM'; Compact = 'FIELD_POLICY_RELEVANT'; Standard = 'FIELD_POLICY_RELEVANT'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customIv ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'RANGE_ATM_1SIGMA'; Compact = 'FIELD_POLICY_RELEVANT'; Standard = 'FIELD_POLICY_RELEVANT'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customIv ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'CBOE_VIX1D_SUMMARY'; Compact = 'FIELD_POLICY_RELEVANT'; Standard = 'FIELD_POLICY_RELEVANT'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customIv ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'CBOE_VIX_SUMMARY'; Compact = 'FIELD_POLICY_RELEVANT'; Standard = 'FIELD_POLICY_RELEVANT'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customIv ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'LOCATION_SUMMARY'; Compact = 'FIELD_POLICY_RELEVANT'; Standard = 'FIELD_POLICY_RELEVANT'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customIv ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'MOVEMENT_REFERENCE_DETAIL'; Compact = 'FIELD_POLICY_ENCODED_IN_SUMMARY'; Standard = 'FIELD_POLICY_RELEVANT'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customIv ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'LOCATION_DISTANCE'; Compact = 'FIELD_POLICY_NO'; Standard = 'FIELD_POLICY_RELEVANT'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customIv ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'LOCATION_CURRENT_PRICE'; Compact = 'FIELD_POLICY_NO'; Standard = 'FIELD_POLICY_NO'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customIv ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'SIGMA_MAJOR_PAIRS'; Compact = 'FIELD_POLICY_NO'; Standard = 'FIELD_POLICY_SELECTED_MAJOR'; Advanced = 'FIELD_POLICY_SELECTED'; Custom = 'customSigma ? FIELD_POLICY_SELECTED : FIELD_POLICY_NO' },
        @{ Field = 'SIGMA_INTERMEDIATE_PAIRS'; Compact = 'FIELD_POLICY_NO'; Standard = 'FIELD_POLICY_NO'; Advanced = 'FIELD_POLICY_SELECTED'; Custom = 'customSigma ? FIELD_POLICY_SELECTED : FIELD_POLICY_NO' },
        @{ Field = 'REFERENCES_ENABLED'; Compact = 'FIELD_POLICY_NO'; Standard = 'FIELD_POLICY_RELEVANT'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customReferences ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'COMPARISON_SUMMARY'; Compact = 'FIELD_POLICY_PRIMARY_ONLY'; Standard = 'FIELD_POLICY_RELEVANT'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customDiagnostics ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'COMPARISON_DETAILS'; Compact = 'FIELD_POLICY_NO'; Standard = 'FIELD_POLICY_NO'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customDiagnostics ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'CBOE_CONFIGURATION'; Compact = 'FIELD_POLICY_NO'; Standard = 'FIELD_POLICY_ATTENTION'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customDiagnostics ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'CBOE_VIX1D_DETAILS'; Compact = 'FIELD_POLICY_NO'; Standard = 'FIELD_POLICY_ATTENTION'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customDiagnostics ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'CBOE_VIX_DETAILS'; Compact = 'FIELD_POLICY_NO'; Standard = 'FIELD_POLICY_ATTENTION'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customDiagnostics ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'VALIDATION_COMPONENTS'; Compact = 'FIELD_POLICY_PARTIAL'; Standard = 'FIELD_POLICY_ATTENTION'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'customValidation ? FIELD_POLICY_RELEVANT : FIELD_POLICY_NO' },
        @{ Field = 'DIAGNOSTICS_ACTIVE'; Compact = 'FIELD_POLICY_PRIMARY_ONLY'; Standard = 'FIELD_POLICY_ATTENTION'; Advanced = 'FIELD_POLICY_RELEVANT'; Custom = 'FIELD_POLICY_CUSTOM_DIAGNOSTICS' },
        @{ Field = 'ALERTS_SUMMARY'; Compact = 'FIELD_POLICY_NO'; Standard = 'FIELD_POLICY_NO'; Advanced = 'FIELD_POLICY_ALERTS_ENABLED'; Custom = 'customDiagnostics ? FIELD_POLICY_ALERTS_ENABLED : FIELD_POLICY_NO' }
    )

    Assert-Equal $policyCases.Count 34 'The field-policy fixture must cover 32 bundles plus the two approved detail variants.'
    Assert-Equal ([regex]::Matches($canonical, '(?m)^const string DASH_FIELD_[A-Z0-9_]+ = "[a-z0-9_.]+"$').Count) 34 'The Pine field registry must contain exactly 34 stable identifiers.'
    $policyBlock = [regex]::Match($canonical, '(?ms)^f_dashboard_field_policy\(.*?^f_resolve_theme\(').Value
    Assert-True ($policyBlock.Length -gt 0) 'The dashboard field-policy resolver is missing or not auditable.'

    foreach ($case in $policyCases) {
        $fieldConstant = 'DASH_FIELD_' + $case.Field
        Assert-Matches $canonical ('^const string ' + $fieldConstant + ' = "') "Field constant '$fieldConstant' is missing."
        $branchPattern = '(?ms)^\s*(?:if|else if) fieldId == ' + [regex]::Escape($fieldConstant) + '$\n(?<body>.*?)(?=^\s*else if fieldId == |^\s*string resolvedPolicy = )'
        $branch = [regex]::Match($policyBlock, $branchPattern)
        Assert-True $branch.Success "Field '$fieldConstant' has no explicit four-mode policy branch."
        foreach ($mode in @('Compact', 'Standard', 'Advanced', 'Custom')) {
            $variable = $mode.ToLowerInvariant() + 'Policy'
            $expected = [string]$case[$mode]
            Assert-Matches $branch.Groups['body'].Value ('^\s*' + $variable + ' := ' + [regex]::Escape($expected) + '$') "Field '$fieldConstant' has the wrong $mode policy."
        }
    }
}

Invoke-ContractTest 'Magnitude ATM scope and zone resolvers match exact deterministic masks' {
    $core = @(Get-LevelPresetMask 'Core')
    $execution = @(Get-LevelPresetMask 'Execution')
    $full = @(Get-LevelPresetMask 'Full')
    $customEmpty = @(Get-LevelPresetMask 'Custom Major' @($false, $false, $false, $false, $false))
    $customSparse = @(Get-LevelPresetMask 'Custom Major' @($true, $false, $true, $false, $true))
    Assert-Equal (($core | ForEach-Object { [int]$_ }) -join '') '0001000101' 'Core magnitude mask changed.'
    Assert-Equal (($execution | ForEach-Object { [int]$_ }) -join '') '0101010101' 'Execution magnitude mask changed.'
    Assert-Equal (($full | ForEach-Object { [int]$_ }) -join '') '1111111111' 'Full magnitude mask changed.'
    Assert-Equal (($customEmpty | ForEach-Object { [int]$_ }) -join '') '0000000000' 'Empty Custom Major must remain empty.'
    Assert-Equal (($customSparse | ForEach-Object { [int]$_ }) -join '') '0100010001' 'Custom Major may select only its five exposed magnitudes.'

    $magnitudeExpressions = [ordered]@{
        presetShows025 = 'fullLevelPreset'
        presetShows050 = 'fullLevelPreset or executionLevelPreset or customLevelPreset and customShow050'
        presetShows075 = 'fullLevelPreset'
        presetShows100 = 'fullLevelPreset or coreLevelPreset or executionLevelPreset or customLevelPreset and customShow100'
        presetShows125 = 'fullLevelPreset'
        presetShows150 = 'fullLevelPreset or executionLevelPreset or customLevelPreset and customShow150'
        presetShows175 = 'fullLevelPreset'
        presetShows200 = 'fullLevelPreset or coreLevelPreset or executionLevelPreset or customLevelPreset and customShow200'
        presetShows250 = 'fullLevelPreset'
        presetShows300 = 'fullLevelPreset or coreLevelPreset or executionLevelPreset or customLevelPreset and customShow300'
    }
    foreach ($name in $magnitudeExpressions.Keys) {
        Assert-Matches $canonical ('^bool ' + $name + ' = ' + [regex]::Escape($magnitudeExpressions[$name]) + '$') "Resolved magnitude '$name' has the wrong mask expression."
    }
    Assert-NotMatches $canonical '^bool show(?:025|050|075|100|125|150|175|200|250|300) = ' 'Legacy magnitude aliases must not coexist with the resolved mask.'
    Assert-Matches $canonical '^var array<bool> sigmaVisibility = array\.from\(presetShows025, presetShows050, presetShows075, presetShows100, presetShows125, presetShows150, presetShows175, presetShows200, presetShows250, presetShows300\)$' 'All map families must consume the one canonical magnitude mask.'

    $symmetric = @(
        [pscustomobject]@{ Index = 0; Price = 95.0; Magnitude = 0.5; OneSigmaPoints = 10.0; Eligible = $true },
        [pscustomobject]@{ Index = 1; Price = 105.0; Magnitude = 0.5; OneSigmaPoints = 10.0; Eligible = $true },
        [pscustomobject]@{ Index = 2; Price = 90.0; Magnitude = 1.0; OneSigmaPoints = 10.0; Eligible = $true },
        [pscustomobject]@{ Index = 3; Price = 110.0; Magnitude = 1.0; OneSigmaPoints = 10.0; Eligible = $true }
    )
    Assert-Equal ((Get-TwoNearestAtmCandidateIndices $symmetric 100.0) -join ',') '0,1' 'Equal-distance ATM tie must choose smaller magnitude then lower price.'
    Assert-Equal ((Get-TwoNearestAtmCandidateIndices $symmetric 107.0) -join ',') '1,3' 'Nearest Pair must choose true point distance.'
    Assert-Equal ((Get-TwoNearestAtmCandidateIndices $symmetric 130.0) -join ',') '3,1' 'Both nearest lines may remain on one side of price.'
    $oneCandidate = @($symmetric | ForEach-Object { [pscustomobject]@{ Index = $_.Index; Price = $_.Price; Magnitude = $_.Magnitude; OneSigmaPoints = $_.OneSigmaPoints; Eligible = ($_.Index -eq 2) } })
    Assert-Equal ((Get-TwoNearestAtmCandidateIndices $oneCandidate 100.0) -join ',') '2' 'One eligible candidate must remain one candidate.'

    $thresholdCases = @(
        [pscustomobject]@{ Index = 0; Price = 115.0; Magnitude = 1.5; OneSigmaPoints = 10.0; Eligible = $true },
        [pscustomobject]@{ Index = 1; Price = 115.0001; Magnitude = 1.5; OneSigmaPoints = 10.0; Eligible = $true },
        [pscustomobject]@{ Index = 2; Price = 92.0; Magnitude = 1.0; OneSigmaPoints = 5.0; Eligible = $true }
    )
    Assert-Equal (((Get-AtmScopeMask $thresholdCases 100.0 'Within Distance' 1.5) | ForEach-Object { [int]$_ }) -join '') '100' 'Within Distance must include equality, exclude just outside, and use side-aware 1 sigma points.'

    foreach ($functionName in @('f_sigma_role', 'f_label_density_candidate', 'f_two_nearest_indices', 'f_atm_scope_visible', 'f_zone_role', 'f_zone_selected')) {
        Assert-Matches $canonical ("^$functionName\(") "Selection resolver '$functionName' is missing."
    }
    Assert-Matches $canonical 'candidateDistance < bestDistance or candidateDistance == bestDistance and \(candidateMagnitude < bestMagnitude or candidateMagnitude == bestMagnitude and \(candidatePrice < bestPrice or candidatePrice == bestPrice and candidateIndex < bestIndex\)\)' 'Nearest Pair tie-break must be distance, magnitude, lower price, then stable slot.'
    Assert-Matches $canonical 'math\.abs\(candidatePrice - currentPrice\) <= maximumSigmaDistance \* sideOneSigmaPoints' 'Within Distance must include exact equality and use the candidate side one-sigma distance.'
    Assert-Matches $canonical '^\s*result := role == ROLE_ATM_PRIMARY \? STYLE_SOLID : role == ROLE_ATM_SECONDARY or role == ROLE_ATM_EXECUTION \? STYLE_DASHED : STYLE_DOTTED$' 'Hierarchical Custom sigma patterns changed.'
    Assert-Equal (((Get-ZoneSlotMask 'Off') | ForEach-Object { [int]$_ }) -join '') '000000000' 'Off zone mask changed.'
    Assert-Equal (((Get-ZoneSlotMask 'Balance') | ForEach-Object { [int]$_ }) -join '') '100000000' 'Balance zone mask changed.'
    Assert-Equal (((Get-ZoneSlotMask 'Through 1σ') | ForEach-Object { [int]$_ }) -join '') '111000000' 'Through 1 sigma zone mask changed.'
    Assert-Equal (((Get-ZoneSlotMask 'Through 2σ') | ForEach-Object { [int]$_ }) -join '') '111111100' 'Through 2 sigma zone mask changed.'
    Assert-Equal (((Get-ZoneSlotMask 'Full Map') | ForEach-Object { [int]$_ }) -join '') '111111111' 'Full Map zone mask changed.'
}

Invoke-ContractTest 'Theme palettes and role style tokens are exact bounded and orthogonal' {
    Assert-Equal (Resolve-ThemeContrast 'Auto' 128 127 127) 'Dark' 'Auto theme must keep brightness at or below 0.50 dark.'
    Assert-Equal (Resolve-ThemeContrast 'Auto' 128 128 127) 'Light' 'Auto theme must classify brightness above 0.50 light.'
    Assert-Equal (Resolve-ThemeContrast 'Dark' 255 255 255) 'Dark' 'Explicit Dark must override a light background.'
    Assert-Equal (Resolve-ThemeContrast 'Light' 0 0 0) 'Light' 'Explicit Light must override a dark background.'

    $palette = [ordered]@{
        COLOR_MINIMAL_DARK_ANCHOR = @(209,213,219); COLOR_MINIMAL_LIGHT_ANCHOR = @(55,65,81); COLOR_DATA_DARK_ANCHOR = @(229,231,235); COLOR_DATA_LIGHT_ANCHOR = @(31,41,55)
        COLOR_MINIMAL_DARK_ATM_EXECUTION = @(86,180,233); COLOR_MINIMAL_LIGHT_ATM_EXECUTION = @(0,114,178); COLOR_DATA_DARK_ATM_EXECUTION = @(78,161,217); COLOR_DATA_LIGHT_ATM_EXECUTION = @(33,97,140)
        COLOR_MINIMAL_DARK_ATM_PRIMARY = @(86,180,233); COLOR_MINIMAL_LIGHT_ATM_PRIMARY = @(0,114,178); COLOR_DATA_DARK_ATM_PRIMARY = @(0,180,216); COLOR_DATA_LIGHT_ATM_PRIMARY = @(0,109,156)
        COLOR_MINIMAL_DARK_ATM_SECONDARY = @(86,180,233); COLOR_MINIMAL_LIGHT_ATM_SECONDARY = @(0,114,178); COLOR_DATA_DARK_ATM_SECONDARY = @(230,180,34); COLOR_DATA_LIGHT_ATM_SECONDARY = @(138,101,0)
        COLOR_MINIMAL_DARK_ATM_TERTIARY = @(86,180,233); COLOR_MINIMAL_LIGHT_ATM_TERTIARY = @(0,114,178); COLOR_DATA_DARK_ATM_TERTIARY = @(204,121,167); COLOR_DATA_LIGHT_ATM_TERTIARY = @(143,63,117)
        COLOR_MINIMAL_DARK_ATM_INTERMEDIATE = @(143,168,184); COLOR_MINIMAL_LIGHT_ATM_INTERMEDIATE = @(100,116,139); COLOR_DATA_DARK_ATM_INTERMEDIATE = @(143,168,184); COLOR_DATA_LIGHT_ATM_INTERMEDIATE = @(89,107,122)
        COLOR_MINIMAL_DARK_VIX1D = @(24,182,140); COLOR_MINIMAL_LIGHT_VIX1D = @(0,122,94); COLOR_DATA_DARK_VIX1D = @(24,182,140); COLOR_DATA_LIGHT_VIX1D = @(0,107,82)
        COLOR_MINIMAL_DARK_VIX = @(204,121,167); COLOR_MINIMAL_LIGHT_VIX = @(143,63,117); COLOR_DATA_DARK_VIX = @(199,125,187); COLOR_DATA_LIGHT_VIX = @(124,58,112)
        COLOR_MINIMAL_DARK_PRIOR_DAY = @(156,163,175); COLOR_MINIMAL_LIGHT_PRIOR_DAY = @(75,85,99); COLOR_DATA_DARK_PRIOR_DAY = @(176,183,195); COLOR_DATA_LIGHT_PRIOR_DAY = @(68,80,95)
        COLOR_MINIMAL_DARK_PREMARKET = @(167,139,250); COLOR_MINIMAL_LIGHT_PREMARKET = @(109,75,178); COLOR_DATA_DARK_PREMARKET = @(167,139,250); COLOR_DATA_LIGHT_PREMARKET = @(91,59,158)
        COLOR_DASHBOARD_DARK_SURFACE = @(11,18,32); COLOR_DASHBOARD_LIGHT_SURFACE = @(248,250,252); COLOR_DASHBOARD_DARK_PRIMARY_TEXT = @(243,244,246); COLOR_DASHBOARD_LIGHT_PRIMARY_TEXT = @(17,24,39)
        COLOR_DASHBOARD_DARK_MUTED_TEXT = @(184,192,204); COLOR_DASHBOARD_LIGHT_MUTED_TEXT = @(71,85,105); COLOR_DASHBOARD_DARK_DIVIDER = @(51,65,85); COLOR_DASHBOARD_LIGHT_DIVIDER = @(203,213,225)
    }
    foreach ($name in $palette.Keys) {
        $rgb = $palette[$name]
        Assert-Matches $canonical ('^const color ' + $name + ' = color\.rgb\(' + $rgb[0] + ', ' + $rgb[1] + ', ' + $rgb[2] + '\)$') "Palette token '$name' is missing or changed."
    }

    foreach ($role in @('ANCHOR', 'ATM_EXECUTION', 'ATM_PRIMARY', 'ATM_SECONDARY', 'ATM_TERTIARY', 'ATM_INTERMEDIATE', 'VIX1D', 'VIX', 'PRIOR_DAY', 'PREMARKET')) {
        Assert-Matches $canonical ('^const string ROLE_' + $role + ' = ') "Semantic role '$role' is missing."
    }
    foreach ($functionName in @('f_resolve_theme', 'f_role_color', 'f_role_pattern', 'f_role_width', 'f_role_transparency')) {
        Assert-Matches $canonical ("^$functionName\(") "Style resolver '$functionName' is missing."
    }
    Assert-Matches $canonical '^\s*result := role == ROLE_ATM_PRIMARY \? 3 : role == ROLE_ATM_INTERMEDIATE \? 1 : 2$' 'Bold Custom sigma weights changed.'
    Assert-Matches $canonical '^\s*result := role == ROLE_ATM_PRIMARY or role == ROLE_ATM_SECONDARY \? 2 : 1$' 'Standard Custom sigma weights changed.'
    Assert-Matches $canonical '^\s*result := role == ROLE_PRIOR_DAY \? 2 : 1$' 'Standard Custom reference weights changed.'
    Assert-Matches $canonical 'math\.min\(100, customSigmaTransparency \+ 35\)' 'Custom intermediate transparency must be capped at 100.'
    Assert-Matches $canonical 'math\.min\(100, customReferenceTransparency \+ 10\)' 'Custom premarket transparency must be capped at 100.'

    foreach ($frozenAssignment in @('anchorValid', 'atmMapValid', 'vix1dMapValid', 'vixMapValid', 'comparisonAcceptable', 'mapIsValid', 'alertEventAllowed')) {
        $assignment = [regex]::Match($canonical, "(?m)^bool $frozenAssignment = (?<expression>[^\r\n]+)$")
        Assert-True $assignment.Success "Frozen assignment '$frozenAssignment' is no longer auditable."
        Assert-NotMatches $assignment.Groups['expression'].Value '(?i)dashboardDetail|levelPreset|chartLevelScope|labelDensity|sigmaZoneFill|visualStyle|themeContrast|customDashboard|presetShows|resolvedTheme|ROLE_' "Display state leaked into frozen assignment '$frozenAssignment'."
    }
}

Invoke-ContractTest 'Compact dashboard READY plans and formatting match the approved row grammar' {
    $allMaps = New-CompactReadyFacts
    $plan = @(Get-CompactDashboardPlan $allMaps)
    Assert-Equal $plan.Count 8 'Compact READY with all three map families must use eight physical rows.'
    Assert-Equal (($plan | ForEach-Object Field) -join '|') 'SPX SIGMA MAP · CURRENT|Session|Anchor|ATM IV|ATM Move|VIX1D|VIX 30D|Location' 'Compact READY row order changed.'
    Assert-Equal $plan[0].Value '✓ READY' 'Compact header must expose the exact aggregate symbol and word.'
    Assert-Equal $plan[0].Alignment 'Left|Center' 'Header title and state alignment changed.'
    Assert-Equal $plan[3].Value '0.8500%' 'ATM IV must retain four-decimal percent formatting.'
    Assert-Equal $plan[4].Value '±48.79 pt' 'Symmetric ATM movement must use plus/minus and point units.'
    Assert-Equal $plan[4].Context '0.85% · 5691.21/5788.79' 'ATM range must keep lower before upper.'
    Assert-Equal $plan[7].Value '+0.35σ' 'Positive normalized location must carry an explicit sign.'
    Assert-True (@($plan | Where-Object { $_.Kind -eq 'METRIC' -and $_.Alignment -ne 'Left|Right|Left' }).Count -eq 0) 'Compact scalar metrics must align field/value/context left/right/left.'

    $atmOnly = New-CompactReadyFacts
    $atmOnly.Vix1dEnabled = $false
    $atmOnly.VixEnabled = $false
    $atmOnly.EnabledMaps = 'ATM'
    $atmOnly.ComponentSummary = 'ATM ✓'
    $atmOnlyPlan = @(Get-CompactDashboardPlan $atmOnly)
    Assert-Equal (($atmOnlyPlan | ForEach-Object Field) -join '|') 'SPX SIGMA MAP · CURRENT|Session|Anchor|ATM IV|ATM Move|Location' 'Compact ATM-only must omit disabled CBOE rows.'

    Assert-Equal (Get-CalendarDte ([datetime]'2026-03-07T12:00:00') ([datetime]'2026-03-09T12:00:00')) 2 'Calendar DTE must remain two across the spring DST transition.'
    Assert-Equal (Get-CalendarDte ([datetime]'2026-10-31T12:00:00') ([datetime]'2026-11-02T12:00:00')) 2 'Calendar DTE must remain two across the autumn DST transition.'
    Assert-Equal (Get-CalendarDte ([datetime]'2026-09-04') ([datetime]'2026-09-04')) 0 'Same-date expiration must display 0DTE.'

    foreach ($functionName in @('f_calendar_dte', 'f_compact_anchor_source', 'f_component_summary', 'f_resolve_compact_dashboard', 'f_dashboard_paint_plan')) {
        Assert-Matches $canonical ("^$functionName\(") "Compact dashboard seam '$functionName' is missing."
    }
    Assert-Matches $canonical '"Session", sessionValue, enabledMapsValue' 'Compact Session packing changed.'
    Assert-Matches $canonical 'compactSessionValue, enabledMapsDisplay, compactWaitingContext, compactInvalidContext' 'The Compact renderer must pass the preformatted Session bundle through its row-plan seam.'
    Assert-Matches $canonical '"ATM Move", atmMoveValue, atmMoveContext' 'Compact ATM Move packing changed.'
    Assert-Matches $canonical 'compactAtmIvValue, compactAtmIvContext, compactAtmMoveValue, compactAtmMoveContext' 'The Compact renderer must pass the preformatted ATM bundle through its row-plan seam.'
    Assert-Matches $canonical '"VIX 30D", vixValue, vixContext' 'Compact VIX summary label changed.'
    Assert-Matches $canonical 'f_number\(finalDailyAtmIvPct, "0\.0000"\) \+ "%"' 'Compact ATM IV must format the resolved daily percentage to four decimals.'
    Assert-Matches $canonical '"\u00B1" \+ f_number\(atmSigmaSymmetricPoints, "0\.00"\) \+ " pt"' 'Compact symmetric ATM move formatting changed.'
    Assert-Matches $canonical 'f_number\(lower100, "0\.00"\) \+ "/" \+ f_number\(upper100, "0\.00"\)' 'Compact ATM range must render lower before upper.'
    Assert-Matches $canonical 'f_signed\(currentSigmaPosition, "0\.00"\) \+ "\u03C3"' 'Compact signed location formatting changed.'
}

Invoke-ContractTest 'Compact dashboard state reductions preserve actionability and suppress stale numbers' {
    $review = New-CompactReadyFacts
    $review.State = 'REVIEW'; $review.Symbol = '!'; $review.Action = 'Verify'; $review.PrimaryScope = 'ATM'
    $review.PrimaryMessage = 'UNVERIFIED · Confirm IV matches Expiration.'; $review.PrimaryEffect = 'Geometry unchanged; comparison remains unavailable.'; $review.WarningDetail = 'Expanded'
    $reviewPlan = @(Get-CompactDashboardPlan $review)
    Assert-Equal $reviewPlan.Count 9 'Compact REVIEW with all maps must remain within nine rows.'
    Assert-Equal $reviewPlan[1].Field 'Verify' 'Compact REVIEW action class changed.'
    Assert-Equal $reviewPlan[1].Value 'UNVERIFIED · Confirm IV matches Expiration.' 'Compact REVIEW must retain the full concise action.'
    Assert-Equal $reviewPlan[1].Context $review.PrimaryEffect 'Expanded detail must use the context cell rather than another row.'

    $hidden = New-CompactReadyFacts
    $hidden.State = 'REVIEW'; $hidden.Symbol = '!'; $hidden.Action = 'Verify'; $hidden.PrimaryMessage = 'STALE · Refresh IV.'; $hidden.ShowReviewWarnings = $false; $hidden.WarningCount = 3
    $hiddenPlan = @(Get-CompactDashboardPlan $hidden)
    Assert-Equal "$($hiddenPlan[1].Field)|$($hiddenPlan[1].Value)|$($hiddenPlan[1].Context)" 'Notices|3 hidden|Enable review warnings to inspect.' 'Hidden review warnings need an explicit count and recovery action.'

    $longAction = New-CompactReadyFacts
    $longAction.State = 'REVIEW'; $longAction.Symbol = '!'; $longAction.Action = 'Verify'; $longAction.WarningDetail = 'Expanded'
    $longAction.PrimaryMessage = 'STALE · IV capture is 123.4 min old; limit 15.'
    $longAction.PrimaryEffect = "Geometry unchanged; comparison remains unavailable.`nRefresh the manual snapshot before relying on comparison context."
    $longActionPlan = @(Get-CompactDashboardPlan $longAction)
    Assert-Equal $longActionPlan[1].Value $longAction.PrimaryMessage 'Compact must not truncate an actionable catalog message.'
    Assert-Equal $longActionPlan[1].Context $longAction.PrimaryEffect 'Expanded Compact detail must preserve its single deliberate wrap.'
    Assert-Equal @($longActionPlan[1].Context -split "`n").Count 2 'Expanded Compact detail may use at most the approved two visual lines.'

    foreach ($blockedFamily in @('Atm', 'Vix1d', 'Vix')) {
        $partial = New-CompactReadyFacts
        $partial.State = 'PARTIAL'; $partial.Symbol = '!'; $partial.Action = 'Verify'
        $partial.PrimaryScope = if ($blockedFamily -eq 'Atm') { 'ATM' } elseif ($blockedFamily -eq 'Vix1d') { 'VIX1D' } else { 'VIX' }
        $partial.PrimaryMessage = "UNAVAILABLE · $($partial.PrimaryScope) data is not usable."
        $partial["${blockedFamily}State"] = 'BLOCKED'; $partial["${blockedFamily}Symbol"] = '×'
        $partial.ComponentSummary = if ($blockedFamily -eq 'Atm') { 'ATM × · 1D ✓ · VIX ✓' } elseif ($blockedFamily -eq 'Vix1d') { 'ATM ✓ · 1D × · VIX ✓' } else { 'ATM ✓ · 1D ✓ · VIX ×' }
        $partialPlan = @(Get-CompactDashboardPlan $partial)
        Assert-True ($partialPlan.Count -le 9) "Compact PARTIAL with $blockedFamily blocked exceeded nine rows."
        Assert-Equal $partialPlan[1].Context $partial.ComponentSummary "Compact PARTIAL lost the ordered component summary for $blockedFamily."
        $blockedLabel = if ($blockedFamily -eq 'Atm') { 'ATM' } elseif ($blockedFamily -eq 'Vix1d') { 'VIX1D' } else { 'VIX 30D' }
        $blockedRow = @($partialPlan | Where-Object Field -eq $blockedLabel)
        Assert-Equal $blockedRow.Count 1 "Blocked $blockedFamily must replace its natural numeric row exactly once."
        Assert-Equal $blockedRow[0].Value '× BLOCKED' "Blocked $blockedFamily leaked a stale numeric value."
        if ($blockedFamily -eq 'Atm') {
            Assert-Equal @($partialPlan | Where-Object Field -eq 'ATM Move').Count 0 'Blocked ATM must remove its dependent movement row.'
        }
    }

    $waiting = New-CompactReadyFacts
    $waiting.State = 'WAITING'; $waiting.Symbol = '…'; $waiting.Action = 'Wait'; $waiting.PrimaryMessage = 'WAITING · Confirmed RTH close not available yet.'; $waiting.SessionTag = 'NEXT'; $waiting.SessionTagTitle = 'Next'; $waiting.WaitingContext = 'Await confirmed Anchor'; $waiting.ComponentSummary = 'ATM … · 1D … · VIX …'
    $waitingPlan = @(Get-CompactDashboardPlan $waiting)
    Assert-Equal (($waitingPlan | ForEach-Object Field) -join '|') 'SPX SIGMA MAP · NEXT|Wait|Session|Components' 'WAITING must collapse dependent numeric rows.'
    Assert-Equal "$($waitingPlan[1].Value)|$($waitingPlan[1].Context)" 'WAITING|Confirmed RTH close not available yet.' 'WAITING message packing changed.'
    Assert-True (@($waitingPlan | Where-Object Kind -eq 'METRIC').Count -eq 0) 'WAITING must not retain carried metrics.'

    $invalid = New-CompactReadyFacts
    $invalid.State = 'INVALID'; $invalid.Symbol = '×'; $invalid.Action = 'Fix'; $invalid.PrimaryMessage = 'UNSUPPORTED · Use a standard price chart.'; $invalid.InvalidContext = 'Non-standard chart'; $invalid.ComponentSummary = 'ATM × · 1D × · VIX ×'
    $invalidPlan = @(Get-CompactDashboardPlan $invalid)
    Assert-Equal (($invalidPlan | ForEach-Object Field) -join '|') 'SPX SIGMA MAP · CURRENT|Fix|Context|Components' 'INVALID must retain only corrective context.'
    Assert-Equal "$($invalidPlan[1].Value)|$($invalidPlan[1].Context)" 'UNSUPPORTED|Use a standard price chart.' 'INVALID action packing changed.'
    Assert-True (@($invalidPlan | Where-Object Kind -eq 'METRIC').Count -eq 0) 'INVALID must not retain prior numeric rows.'

    $compactBlock = [regex]::Match($canonical, '(?ms)^f_resolve_compact_dashboard\(.*?^f_dashboard_paint_plan\(').Value
    Assert-True ($compactBlock.Length -gt 0) 'The Compact row planner is not statically auditable.'
    foreach ($state in @('AGGREGATE_READY', 'AGGREGATE_WAITING', 'AGGREGATE_REVIEW', 'AGGREGATE_PARTIAL', 'AGGREGATE_INVALID')) {
        Assert-Matches $compactBlock $state "Compact planner does not cover $state."
    }
    Assert-NotMatches $compactBlock 'table\.cell\(' 'Row planning must be isolated from cell painting.'
    Assert-Matches $compactBlock '"Notices", str\.tostring\(reviewWarningCount\) \+ " hidden", "Enable review warnings to inspect\."' 'Hidden REVIEW copy or count changed.'
    Assert-Matches $compactBlock '"No carried values"' 'WAITING must disclose that carried values are absent.'
    Assert-Matches $compactBlock '"See action above"' 'Blocked family rows must defer to the primary action.'
    Assert-NotMatches $compactBlock 'str\.substring\(' 'Compact row planning must not silently truncate actionable text.'
}

Invoke-ContractTest 'Dashboard lifecycle is one lazy bounded 3 by 60 module with full clearing' {
    $executable = Get-ExecutablePine $canonical
    Assert-Matches $canonical '^const int DASHBOARD_COLUMNS = 3$' 'Dashboard column constant must remain three.'
    Assert-Matches $canonical '^const int DASHBOARD_ROWS = 60$' 'Dashboard row capacity must remain sixty.'
    Assert-Matches $canonical '^const int DASHBOARD_COMPACT_MAX_ROWS = 9$' 'Compact physical ceiling must remain nine.'
    Assert-Equal ([regex]::Matches($executable, '\btable\.new\(').Count) 1 'The dashboard must own exactly one table allocation.'
    Assert-Matches $canonical '^var table dashboard = na$' 'The table handle must begin as na for lazy creation.'
    Assert-Matches $canonical '(?ms)^if enableDashboard and na\(dashboard\)$\n\s+dashboard := table\.new\(dashboardPosition, DASHBOARD_COLUMNS, DASHBOARD_ROWS,.*?^\s+table\.merge_cells\(dashboard, 0, 0, 1, 0\)$' 'Dashboard creation must be conditional, 3 by 60, and merge only header columns 0-1.'
    Assert-Matches $canonical '(?ms)^if not enableDashboard and not na\(dashboard\)$\n\s+table\.delete\(dashboard\)$\n\s+dashboard := na$' 'Dashboard disable must delete the table and reset its handle.'
    Assert-Matches $canonical '^if enableDashboard and not na\(dashboard\) and barstate\.islast$' 'Dashboard rendering must be last-bar only.'
    Assert-Matches $canonical '^\s+table\.clear\(dashboard, 0, 0, DASHBOARD_COLUMNS - 1, DASHBOARD_ROWS - 1\)$' 'Every redraw must clear all 180 cells.'
    Assert-Matches $canonical '^\s+f_resolve_compact_dashboard\(' 'The enabled renderer must consume the bounded Compact row plan.'
    Assert-Matches $canonical '^\s+f_dashboard_paint_plan\(' 'The enabled renderer must paint only the resolved row plan.'
    Assert-NotMatches $canonical '^f_dashboard_row\(' 'The legacy two-column painter must be removed.'
    Assert-NotMatches $canonical 'table\.clear\(dashboard, 0, 0, 1, 59\)' 'The legacy two-column clear leaves stale context cells.'

    $rows = [System.Collections.Generic.List[object]]::new()
    foreach ($index in 1..4) {
        Add-BoundedDashboardPlanRow -Rows $rows -Limit 3 -Row (New-DashboardPlanRow -Kind 'METRIC' -Field "Row $index" -Value "$index" -Role 'NEUTRAL')
    }
    Assert-Equal $rows.Count 3 'Bounds guard must never expand a plan past its ceiling.'
    Assert-Equal "$($rows[2].Field)|$($rows[2].Value)|$($rows[2].Context)" '× LAYOUT ERROR|Dashboard content exceeded its bound.|Configuration must not be published.' 'Overflow must fail closed in the last bounded row.'

    $paintBlock = [regex]::Match($canonical, '(?ms)^f_dashboard_paint_plan\(.*?^//=+\s*$').Value
    Assert-True ($paintBlock.Length -gt 0) 'The dashboard painter is not statically auditable.'
    Assert-Matches $paintBlock 'rowIndex >= 0 and rowIndex < DASHBOARD_ROWS' 'Every physical row write needs an explicit bounds guard.'
    Assert-NotMatches $paintBlock 'request\.security|ta\.|resolvedAnchor|SigmaPoints|comparisonAcceptable|alertEventAllowed' 'No market calculation may occur inside table-cell painting.'
}

Invoke-ContractTest 'Dashboard semantic status palettes are exact and remain opaque' {
    $palette = [ordered]@{
        COLOR_DASHBOARD_DARK_HEADER_SURFACE = @(23,43,70); COLOR_DASHBOARD_LIGHT_HEADER_SURFACE = @(220,234,247)
        COLOR_DASHBOARD_DARK_SECTION_SURFACE = @(22,32,51); COLOR_DASHBOARD_LIGHT_SECTION_SURFACE = @(232,238,245)
        COLOR_DASHBOARD_DARK_HEADER_TEXT = @(248,250,252); COLOR_DASHBOARD_LIGHT_HEADER_TEXT = @(15,23,42)
        COLOR_STATUS_DARK_POSITIVE_BG = @(18,59,42); COLOR_STATUS_DARK_POSITIVE_TEXT = @(187,247,208); COLOR_STATUS_LIGHT_POSITIVE_BG = @(220,252,231); COLOR_STATUS_LIGHT_POSITIVE_TEXT = @(20,83,45)
        COLOR_STATUS_DARK_INFO_BG = @(18,50,72); COLOR_STATUS_DARK_INFO_TEXT = @(186,230,253); COLOR_STATUS_LIGHT_INFO_BG = @(224,242,254); COLOR_STATUS_LIGHT_INFO_TEXT = @(12,74,110)
        COLOR_STATUS_DARK_PENDING_BG = @(43,37,72); COLOR_STATUS_DARK_PENDING_TEXT = @(221,214,254); COLOR_STATUS_LIGHT_PENDING_BG = @(237,233,254); COLOR_STATUS_LIGHT_PENDING_TEXT = @(76,29,149)
        COLOR_STATUS_DARK_CAUTION_BG = @(68,55,25); COLOR_STATUS_DARK_CAUTION_TEXT = @(254,243,199); COLOR_STATUS_LIGHT_CAUTION_BG = @(254,243,199); COLOR_STATUS_LIGHT_CAUTION_TEXT = @(113,63,18)
        COLOR_STATUS_DARK_CAUTION_STRONG_BG = @(74,40,24); COLOR_STATUS_DARK_CAUTION_STRONG_TEXT = @(254,215,170); COLOR_STATUS_LIGHT_CAUTION_STRONG_BG = @(255,237,213); COLOR_STATUS_LIGHT_CAUTION_STRONG_TEXT = @(124,45,18)
        COLOR_STATUS_DARK_CRITICAL_BG = @(75,29,36); COLOR_STATUS_DARK_CRITICAL_TEXT = @(254,202,202); COLOR_STATUS_LIGHT_CRITICAL_BG = @(254,226,226); COLOR_STATUS_LIGHT_CRITICAL_TEXT = @(127,29,29)
    }
    foreach ($name in $palette.Keys) {
        $rgb = $palette[$name]
        Assert-Matches $canonical ('^const color ' + $name + ' = color\.rgb\(' + $rgb[0] + ', ' + $rgb[1] + ', ' + $rgb[2] + '\)$') "Dashboard palette token '$name' is missing or changed."
    }
    foreach ($functionName in @('f_dashboard_status_background', 'f_dashboard_status_text', 'f_dashboard_header_background', 'f_dashboard_header_text')) {
        Assert-Matches $canonical ("^$functionName\(") "Dashboard semantic resolver '$functionName' is missing."
    }
    Assert-Matches $canonical '^\s*color statusBackground = f_dashboard_status_background\(rowRole, selectedTheme\)$' 'Status cells must use the semantic background resolver.'
    Assert-Matches $canonical '^\s*color statusText = f_dashboard_status_text\(rowRole, selectedTheme\)$' 'Status cells must use the semantic text resolver.'
    Assert-NotMatches $canonical 'color\.new\(statusBackground,' 'Semantic status surfaces must remain opaque.'
}

Invoke-ContractTest 'Standard dashboard is exact, bounded, and keeps paired rows stable' {
    $facts = New-ExpandedDashboardFacts
    $facts.Mode = 'Standard'
    $plan = @(Get-ExpandedDashboardPlan $facts)

    Assert-Equal $plan.Count 24 'The maximal Standard fixture must consume exactly its approved 24-row allocation.'
    Assert-Equal (($plan | Where-Object Kind -eq 'SECTION' | ForEach-Object Field) -join '|') 'SESSION & CONTRACT|IV & EXPECTED MOVE|SIGMA LEVELS|REFERENCE LEVELS|COMPARISON' 'Standard section order or eligibility changed.'
    Assert-Equal (($plan | Where-Object Kind -eq 'SIGMA' | ForEach-Object Field) -join '|') '1.00σ|2.00σ|3.00σ' 'Standard must show only selected major 1σ, 2σ, and 3σ rows.'
    Assert-True (@($plan | Where-Object Field -in @('SOURCES', 'DIAGNOSTICS', 'Alerts')).Count -eq 0) 'Standard must omit Advanced source, diagnostic-inventory, alert, and version content.'
    Assert-True (@($plan | Where-Object Context -match 'v2\.0\.0-rc\.\d+').Count -eq 0) 'Standard must omit the release version.'

    $asymmetric = New-ExpandedDashboardFacts
    $asymmetric.Mode = 'Standard'
    $asymmetric.IvRows[1] = (New-DashboardPlanRow -Kind 'METRIC' -Field 'ATM IV' -Value 'C 0.8000% / P 0.9000%' -Context '11.8% divergence' -Role 'NEUTRAL')
    $asymmetric.IvRows[2] = (New-DashboardPlanRow -Kind 'METRIC' -Field 'ATM Move' -Value "+45.92 / $([char]0x2212)51.66 pt" -Context '0.80% / 0.90% · 5688.34/5785.92' -Role 'NEUTRAL')
    $asymmetricPlan = @(Get-ExpandedDashboardPlan $asymmetric)
    $asymmetricFields = ($asymmetricPlan | ForEach-Object Field) -join '|'
    $symmetricFields = ($plan | ForEach-Object Field) -join '|'
    Assert-Equal $asymmetricFields $symmetricFields 'Symmetric/asymmetric ATM formatting must not change Standard row slots.'
    Assert-True (($asymmetricPlan | Where-Object Field -eq 'ATM IV').Value -match '^C 0\.8000% / P 0\.9000%$') 'Asymmetric Call/Put legs must remain visible in one ATM IV row.'

    $oneSided = New-ExpandedDashboardFacts
    $oneSided.Mode = 'Standard'
    $oneSided.ReferenceRows = @(
        (New-DashboardPlanRow -Kind 'REFERENCE' -Field 'Previous Day' -Value 'PDL 5700.00' -Context '' -Role 'NEUTRAL')
    )
    $oneSidedPlan = @(Get-ExpandedDashboardPlan $oneSided)
    $previousDay = $oneSidedPlan | Where-Object Field -eq 'Previous Day'
    Assert-Equal $previousDay.Context '' 'A missing high side must remain blank rather than zero or a fabricated value.'
    Assert-Equal $previousDay.Alignment 'Left|Right|Right' 'Paired reference sides must both be right-aligned.'

    $noReferences = New-ExpandedDashboardFacts
    $noReferences.Mode = 'Standard'
    $noReferences.ReferenceRows = @()
    Assert-True (@(Get-ExpandedDashboardPlan $noReferences | Where-Object Field -eq 'REFERENCE LEVELS').Count -eq 0) 'An empty reference bundle must omit its section band.'
}

Invoke-ContractTest 'Advanced dashboard exposes selected audit bundles within sixty rows' {
    $facts = New-ExpandedDashboardFacts
    $facts.Mode = 'Advanced'
    $facts.Diagnostics += $facts.Diagnostics[0]
    $facts.Diagnostics += [pscustomobject]@{ Code=$facts.PrimaryCode; Owner='VALIDATION'; Severity='WARNING'; Blocking=$false; Row=(New-DashboardPlanRow -Kind 'DIAGNOSTIC' -Field '! PRIMARY DUPLICATE' -Value 'Must be omitted.' -Context '' -Role 'WARNING') }
    $plan = @(Get-ExpandedDashboardPlan $facts)

    Assert-True ($plan.Count -le 60) 'Advanced must stay within the physical table capacity.'
    Assert-Equal (($plan | Where-Object Kind -eq 'SECTION' | ForEach-Object Field) -join '|') 'SESSION & CONTRACT|IV & EXPECTED MOVE|SIGMA LEVELS|REFERENCE LEVELS|COMPARISON|SOURCES|DIAGNOSTICS' 'Advanced canonical section order changed.'
    Assert-Equal (($plan | Where-Object Kind -eq 'SIGMA' | ForEach-Object Field) -join '|') '0.25σ|0.50σ|0.75σ|1.00σ|1.25σ|1.50σ|1.75σ|2.00σ|2.50σ|3.00σ' 'Advanced must show every base-selected magnitude in ascending order.'
    Assert-Equal (($plan | Where-Object Kind -eq 'SIGMA' | Select-Object -First 1).Alignment) 'Left|Right|Right' 'Sigma Lower and Upper cells must both be right-aligned.'
    Assert-Equal (($plan | Where-Object Field -eq 'SOURCES').Context) 'v2.0.0-rc.5' 'Advanced must place the release version in the Sources section band.'
    $captureDiagnosticCount = @($plan | Where-Object Field -eq '! CAPTURE_TIME_STALE').Count
    Assert-Equal $captureDiagnosticCount 1 'Residual diagnostics must be de-duplicated by stable code.'
    Assert-True (@($plan | Where-Object Field -eq '! PRIMARY DUPLICATE').Count -eq 0) 'The primary diagnostic must not repeat in the residual inventory.'
    Assert-Matches (($plan | Where-Object Field -eq 'Alerts').Context) 'configuration only, not delivery' 'The alert summary must never claim server delivery.'

    $worst = New-ExpandedDashboardFacts
    $worst.Mode = 'Advanced'
    $worst.Diagnostics = @()
    foreach ($index in 1..15) {
        $worst.Diagnostics += [pscustomobject]@{ Code="RESIDUAL_$index"; Owner='VALIDATION'; Severity='WARNING'; Blocking=$false; Row=(New-DashboardPlanRow -Kind 'DIAGNOSTIC' -Field "! RESIDUAL_$index" -Value 'Review configuration.' -Context 'Actionable residual.' -Role 'WARNING') }
    }
    $worst.Diagnostics += [pscustomobject]@{ Code='INFO_CONSOLIDATED'; Owner='DIAGNOSTICS'; Severity='INFO'; Blocking=$false; Row=(New-DashboardPlanRow -Kind 'DIAGNOSTIC' -Field 'i Info' -Value 'BAR-RELATIVE · AUTO FEED' -Context 'Ordered informational disclosures.' -Role 'INFO') }
    $worstPlan = @(Get-ExpandedDashboardPlan $worst)
    Assert-True ($worstPlan.Count -le 60) 'The approved 15-actionable-plus-one-Info Advanced diagnostic budget must fit.'
    Assert-True (@($worstPlan | Where-Object Kind -eq 'LAYOUT_ERROR').Count -eq 0) 'The approved Advanced maximum must not trip the overflow sentinel.'
}

Invoke-ContractTest 'Custom dashboard is the exact selected-category union plus mandatory blockers' {
    $empty = New-ExpandedDashboardFacts
    $empty.Mode = 'Custom'; $empty.State = 'READY'; $empty.Symbol = '✓'; $empty.PrimaryCode = ''; $empty.AlertRow = $null
    foreach ($toggle in @('CustomSession', 'CustomIv', 'CustomSigma', 'CustomReferences', 'CustomValidation', 'CustomDiagnostics')) { $empty[$toggle] = $false }
    $emptyPlan = @(Get-ExpandedDashboardPlan $empty)
    Assert-Equal $emptyPlan.Count 1 'Custom with all categories off and no blocker must retain only the mandatory header.'

    $expectedSections = [ordered]@{
        CustomSession = 'SESSION & CONTRACT'
        CustomIv = 'IV & EXPECTED MOVE'
        CustomSigma = 'SIGMA LEVELS'
        CustomReferences = 'REFERENCE LEVELS'
        CustomValidation = 'DIAGNOSTICS'
        CustomDiagnostics = 'COMPARISON|SOURCES|DIAGNOSTICS'
    }
    foreach ($toggle in $expectedSections.Keys) {
        $facts = New-ExpandedDashboardFacts
        $facts.Mode = 'Custom'; $facts.State = 'READY'; $facts.Symbol = '✓'; $facts.PrimaryCode = ''; $facts.AlertRow = $null
        foreach ($candidate in $expectedSections.Keys) { $facts[$candidate] = $candidate -eq $toggle }
        $plan = @(Get-ExpandedDashboardPlan $facts)
        Assert-Equal (($plan | Where-Object Kind -eq 'SECTION' | ForEach-Object Field) -join '|') $expectedSections[$toggle] "Custom toggle '$toggle' leaked or omitted a category."
    }

    $noSigma = New-ExpandedDashboardFacts
    $noSigma.Mode = 'Custom'; $noSigma.State = 'READY'; $noSigma.Symbol = '✓'; $noSigma.PrimaryCode = ''; $noSigma.SigmaRows = @()
    foreach ($toggle in @('CustomSession', 'CustomIv', 'CustomReferences', 'CustomValidation', 'CustomDiagnostics')) { $noSigma[$toggle] = $false }
    Assert-True (@(Get-ExpandedDashboardPlan $noSigma | Where-Object Field -eq 'SIGMA LEVELS').Count -eq 0) 'An enabled but empty Custom Sigma category must omit its section.'

    $advanced = New-ExpandedDashboardFacts
    $advanced.Mode = 'Advanced'
    $customAll = New-ExpandedDashboardFacts
    $customAll.Mode = 'Custom'
    $customAllFields = (Get-ExpandedDashboardPlan $customAll | ForEach-Object { "$($_.Kind):$($_.Field)" }) -join '|'
    $advancedFields = (Get-ExpandedDashboardPlan $advanced | ForEach-Object { "$($_.Kind):$($_.Field)" }) -join '|'
    Assert-Equal $customAllFields $advancedFields 'Custom with all six categories enabled must equal Advanced semantic content.'

    $blocked = New-ExpandedDashboardFacts
    $blocked.Mode = 'Custom'; $blocked.State = 'PARTIAL'; $blocked.Symbol = '!'; $blocked.PrimaryBlocking = $true; $blocked.PrimaryOwner = 'VALIDATION'
    foreach ($toggle in @('CustomSession', 'CustomIv', 'CustomSigma', 'CustomReferences', 'CustomValidation', 'CustomDiagnostics')) { $blocked[$toggle] = $false }
    $blocked.Diagnostics = @([pscustomobject]@{ Code='BLOCKING_RESIDUAL'; Owner='VALIDATION'; Severity='BLOCKING'; Blocking=$true; Row=(New-DashboardPlanRow -Kind 'DIAGNOSTIC' -Field '× BLOCKING_RESIDUAL' -Value 'Fix required.' -Context 'Cannot be hidden.' -Role 'BLOCKING') })
    $blockedPlan = @(Get-ExpandedDashboardPlan $blocked)
    Assert-True (@($blockedPlan | Where-Object Field -eq '× BLOCKING_RESIDUAL').Count -eq 1) 'A blocking diagnostic must remain visible with every Custom category off.'
}

Invoke-ContractTest 'Expanded state reductions suppress stale numeric sections in every mode' {
    foreach ($mode in @('Standard', 'Advanced', 'Custom')) {
        $waiting = New-ExpandedDashboardFacts
        $waiting.Mode = $mode; $waiting.State = 'WAITING'; $waiting.Symbol = '…'; $waiting.Action = 'Wait'; $waiting.PrimaryMessage = 'WAITING · Confirmed RTH close not available yet.'; $waiting.SessionTag = 'NEXT'; $waiting.SessionTitle = 'Next'
        $waitingPlan = @(Get-ExpandedDashboardPlan $waiting)
        Assert-True ($waitingPlan.Count -ge 3 -and $waitingPlan.Count -le 6) "$mode WAITING must collapse to three through six rows."
        Assert-True (@($waitingPlan | Where-Object Kind -in @('METRIC', 'SIGMA', 'REFERENCE', 'SECTION')).Count -eq 0) "$mode WAITING retained stale numeric or section rows."

        $invalid = New-ExpandedDashboardFacts
        $invalid.Mode = $mode; $invalid.State = 'INVALID'; $invalid.Symbol = '×'; $invalid.Action = 'Fix'; $invalid.PrimaryBlocking = $true; $invalid.PrimaryMessage = 'UNSUPPORTED · Use a standard price chart.'
        $invalidPlan = @(Get-ExpandedDashboardPlan $invalid)
        Assert-True ($invalidPlan.Count -ge 3 -and $invalidPlan.Count -le 6) "$mode INVALID must collapse to three through six rows."
        Assert-True (@($invalidPlan | Where-Object Kind -in @('METRIC', 'SIGMA', 'REFERENCE', 'SECTION')).Count -eq 0) "$mode INVALID retained stale numeric or section rows."
    }
}

Invoke-ContractTest 'Expanded Pine dashboard owns mode seams, row kinds, section palette, and no physical rows leak to callers' {
    $executable = Get-ExecutablePine $canonical
    Assert-Matches $canonical '^const int DASHBOARD_STANDARD_MAX_ROWS = 24$' 'Standard physical ceiling is missing.'
    Assert-Matches $canonical '^const int DASHBOARD_EXPANDED_MAX_ROWS = 60$' 'Advanced and Custom physical ceiling is missing.'
    foreach ($kind in @('SECTION', 'SIGMA', 'REFERENCE', 'DIAGNOSTIC')) {
        Assert-Matches $canonical ('^const string DASH_ROW_' + $kind + ' = "' + $kind + '"$') "Expanded row kind '$kind' is missing."
    }
    foreach ($functionName in @('f_dashboard_plan_section', 'f_dashboard_sigma_side', 'f_resolve_expanded_dashboard')) {
        Assert-Matches $canonical ("^$functionName\(") "Expanded dashboard seam '$functionName' is missing."
    }
    $expandedBlock = [regex]::Match($canonical, '(?ms)^f_resolve_expanded_dashboard\(.*?^f_dashboard_paint_plan\(').Value
    Assert-True ($expandedBlock.Length -gt 0) 'The expanded row planner is not statically auditable.'
    Assert-NotMatches $expandedBlock 'table\.cell\(' 'Expanded planning must remain isolated from cell painting.'
    Assert-NotMatches $expandedBlock 'rowIndex\s*=|row\s*=\s*[0-9]+' 'Callers and section composers must not own physical row numbers.'
    Assert-Matches $canonical 'dashboardDetail == DASHBOARD_COMPACT' 'The renderer must select Compact independently from expanded modes.'
    Assert-Matches $canonical '^\s+f_resolve_expanded_dashboard\(' 'The last-bar renderer must consume the expanded bounded row plan.'
    Assert-Equal ([regex]::Matches($executable, '\btable\.new\(').Count) 1 'Expanded modes must not allocate another table.'

    $paintBlock = [regex]::Match($canonical, '(?ms)^f_dashboard_paint_plan\(.*?^//=+\s*$').Value
    Assert-Matches $paintBlock 'f_dashboard_section_background\(selectedTheme\)' 'Section rows must use the approved neutral section surface.'
    Assert-Matches $paintBlock 'rowKind == DASH_ROW_SIGMA or rowKind == DASH_ROW_REFERENCE' 'Sigma and reference rows must share right-aligned Lower/Upper painting.'
    Assert-Matches $paintBlock 'rowKind == DASH_ROW_DIAGNOSTIC' 'Diagnostic rows need explicit semantic painting.'
}

Invoke-ContractTest 'Task 9 line plan owns all sixty-five finite semantic slots and exact scope isolation' {
    $executionMask = @(Get-LevelPresetMask 'Execution')
    $all = @(Get-Task9LinePlan -MagnitudeMask $executionMask -Scope 'All Enabled')
    Assert-Equal $all.Count 65 'The chart line plan must own exactly 65 slots.'
    Assert-Equal (($all | ForEach-Object Slot) -join ',') ((0..64) -join ',') 'Chart line slots must be stable and contiguous.'
    Assert-True (@($all | Where-Object { $_.Left -ne 400 -or $_.Right -ne 507 }).Count -eq 0) 'Every active or hidden line slot must retain the finite shared extent.'
    Assert-True (@($all | Where-Object { $_.Family -eq 'ATM' -and $_.Visible }).Count -eq 10) 'Execution must expose ten signed ATM lines before scope filtering.'
    Assert-True (@($all | Where-Object { $_.Family -eq 'VIX1D' -and $_.Visible }).Count -eq 10) 'The shared magnitude mask must expose ten signed VIX1D lines.'
    Assert-True (@($all | Where-Object { $_.Family -eq 'VIX' -and $_.Visible }).Count -eq 10) 'The shared magnitude mask must expose ten signed VIX lines.'
    Assert-Equal (($all | Where-Object { $_.Family -eq 'VIX1D' -and $_.Visible } | Select-Object -First 1).Pattern) 'Dashed' 'VIX1D must retain its redundant dashed family pattern.'
    Assert-Equal (($all | Where-Object { $_.Family -eq 'VIX' -and $_.Visible } | Select-Object -First 1).Pattern) 'Dotted' 'VIX must retain its redundant dotted family pattern.'

    $nearest = @(Get-Task9LinePlan -MagnitudeMask $executionMask -Scope 'Nearest Pair' -CurrentPrice 140.0)
    $nearestAtm = @($nearest | Where-Object { $_.Family -eq 'ATM' -and $_.Visible })
    Assert-Equal $nearestAtm.Count 2 'Nearest Pair must expose exactly two ATM candidates when two exist.'
    Assert-Equal (($nearestAtm | ForEach-Object Side | Select-Object -Unique) -join ',') 'UPPER' 'Price beyond the map may legitimately select both nearest lines on one side.'
    Assert-True (@($nearest | Where-Object { $_.Family -eq 'VIX1D' -and $_.Visible }).Count -eq 10) 'ATM Chart Level Scope must not filter VIX1D.'
    Assert-True (@($nearest | Where-Object { $_.Family -eq 'VIX' -and $_.Visible }).Count -eq 10) 'ATM Chart Level Scope must not filter VIX.'

    $missingReferences = @{ PDH=120.0; PDL=$null; PMH=115.0; PML=85.0 }
    $referenceToggles = @{ PDH=$true; PDL=$true; PMH=$false; PML=$true }
    $referencePlan = @(Get-Task9LinePlan -MagnitudeMask $executionMask -References $missingReferences -ReferenceToggles $referenceToggles)
    Assert-Equal (($referencePlan | Where-Object { $_.Slot -ge 61 -and $_.Visible } | ForEach-Object Family) -join ',') 'PDH,PML' 'References must require their own toggle and non-missing value.'

    $blocked = @(Get-Task9LinePlan -MagnitudeMask $executionMask -AtmValid:$false -Vix1dValid:$true -VixValid:$false)
    Assert-True (@($blocked | Where-Object { $_.Family -eq 'ATM' -and $_.Visible }).Count -eq 0) 'A blocked ATM component must clear every ATM line in the same plan.'
    Assert-True (@($blocked | Where-Object { $_.Family -eq 'VIX1D' -and $_.Visible }).Count -eq 10) 'A blocked ATM component must not hide an independently valid VIX1D map.'
    Assert-True (@($blocked | Where-Object { $_.Family -eq 'VIX' -and $_.Visible }).Count -eq 0) 'A blocked VIX component must clear only its own family.'

    $unsupported = @(Get-Task9LinePlan -MagnitudeMask $executionMask -ChartContextSupported:$false)
    Assert-True (@($unsupported | Where-Object Visible).Count -eq 0) 'A global unsupported-chart blocker must hide all drawing slots.'
}

Invoke-ContractTest 'Task 9 nearest emphasis changes only surviving ATM style tokens' {
    $fullMask = @(Get-LevelPresetMask 'Full')
    $plan = @(Get-Task9LinePlan -MagnitudeMask $fullMask -Scope 'All Enabled' -CurrentPrice 100.0 -HighlightNearest:$true)
    $emphasized = @($plan | Where-Object { $_.Family -eq 'ATM' -and $_.Emphasized })
    Assert-Equal $emphasized.Count 2 'Nearest emphasis must select at most the closest two surviving ATM lines.'
    Assert-Equal (($emphasized | ForEach-Object Magnitude | Select-Object -Unique) -join ',') '0.25' 'The closest equal-distance pair must resolve to the smaller absolute magnitude.'
    Assert-True (@($emphasized | Where-Object { $_.Width -ne 2 -or $_.Transparency -ne 43 }).Count -eq 0) 'Minimal intermediate emphasis must add one width and subtract twelve transparency.'
    Assert-True (@($plan | Where-Object { $_.Family -ne 'ATM' -and $_.Emphasized }).Count -eq 0) 'Nearest emphasis must never affect Anchor, CBOE, or reference families.'

    $narrow = @(Get-Task9LinePlan -MagnitudeMask $fullMask -Scope 'Within Distance' -CurrentPrice 100.0 -MaxSigmaDistance 0.10 -HighlightNearest:$true)
    Assert-True (@($narrow | Where-Object { $_.Family -eq 'ATM' -and $_.Visible }).Count -eq 0) 'Within Distance must allow an intentional zero-line ATM result without fallback.'
    Assert-True (@($narrow | Where-Object Emphasized).Count -eq 0) 'Hidden lines must never be forced visible by emphasis.'
}

Invoke-ContractTest 'Task 9 zone plan preserves exact asymmetric slots independently from line masks and scope' {
    $expectedCounts = [ordered]@{ 'Off'=0; 'Balance'=1; 'Through 1σ'=3; 'Through 2σ'=7; 'Full Map'=9 }
    foreach ($selection in $expectedCounts.Keys) {
        $plan = @(Get-Task9ZonePlan -Selection $selection)
        Assert-Equal $plan.Count 9 "$selection must retain the fixed nine-box plan."
        Assert-Equal @($plan | Where-Object Visible).Count $expectedCounts[$selection] "$selection selected the wrong zone slots."
        Assert-True (@($plan | Where-Object { $_.Left -ne 400 -or $_.Right -ne 507 -or $_.BorderTransparency -ne 100 }).Count -eq 0) "$selection must keep finite extents and invisible borders."
    }

    $asymmetric = @(Get-Task9ZonePlan -Selection 'Full Map' -Anchor 100.0 -UpperOneSigma 12.0 -LowerOneSigma 8.0)
    Assert-Near $asymmetric[0].Top 106.0 0.000001 'Balance upper boundary must use the asymmetric Call-side distance.'
    Assert-Near $asymmetric[0].Bottom 96.0 0.000001 'Balance lower boundary must use the asymmetric Put-side distance.'
    Assert-Near $asymmetric[8].Top 84.0 0.000001 'Lower tail top must use the negative 2-sigma boundary.'
    Assert-Near $asymmetric[8].Bottom 76.0 0.000001 'Lower tail bottom must use the negative 3-sigma boundary.'

    $custom = @(Get-Task9ZonePlan -Selection 'Full Map' -CustomStyle:$true)
    Assert-True (@($custom | Where-Object Role -ne 'CUSTOM_SIGMA').Count -eq 0) 'Custom must use one sigma color role for every active zone.'
    $blocked = @(Get-Task9ZonePlan -Selection 'Full Map' -AtmValid:$false)
    Assert-True (@($blocked | Where-Object Visible).Count -eq 0) 'A waiting or blocked ATM map must clear all nine boxes immediately.'
}

Invoke-ContractTest 'Task 9 Pine renderer separates bounded line and zone planning from object mutation' {
    foreach ($constant in @(
        'const int CHART_LINE_SLOTS = 65',
        'const int CHART_LINE_SLOT_ANCHOR = 0',
        'const int CHART_LINE_SLOT_ATM_START = 1',
        'const int CHART_LINE_SLOT_VIX1D_START = 21',
        'const int CHART_LINE_SLOT_VIX_START = 41',
        'const int CHART_LINE_SLOT_PDH = 61',
        'const int CHART_LINE_SLOT_PML = 64',
        'const int CHART_ZONE_SLOTS = 9'
    )) {
        Assert-Matches $canonical ('^' + [regex]::Escape($constant) + '$') "Missing fixed chart topology constant '$constant'."
    }
    foreach ($functionName in @('f_chart_line_plan_reset', 'f_chart_line_plan_set', 'f_resolve_atm_line_visibility', 'f_chart_line_plan_set_pair', 'f_apply_chart_line_plan', 'f_zone_plan_reset', 'f_zone_plan_set', 'f_apply_zone_plan')) {
        Assert-Matches $canonical ("^$functionName\(") "Task 9 chart seam '$functionName' is missing."
    }
    foreach ($arrayName in @('chartLineHandles', 'chartLinePlanPrices', 'chartLinePlanVisible', 'chartLinePlanWidths', 'chartLinePlanTransparencies', 'chartLinePlanStyles', 'zonePlanVisible', 'zonePlanTops', 'zonePlanBottoms')) {
        Assert-Matches $canonical ("^var array<.*> $arrayName = ") "Bounded chart plan array '$arrayName' is missing."
    }

    $linePlanning = [regex]::Match($canonical, '(?ms)^f_chart_line_plan_reset\(.*?^f_apply_chart_line_plan\(').Value
    Assert-True ($linePlanning.Length -gt 0) 'The line-planning seam is not statically auditable.'
    Assert-NotMatches $linePlanning '\bline\.set_' 'Line planning must not mutate TradingView objects.'
    $lineApply = [regex]::Match($canonical, '(?ms)^f_apply_chart_line_plan\(.*?^f_zone_plan_reset\(').Value
    Assert-Matches $lineApply 'f_update_line\(' 'The line apply seam must consume the bounded plan through one mutator.'

    $zonePlanning = [regex]::Match($canonical, '(?ms)^f_zone_plan_reset\(.*?^f_apply_zone_plan\(').Value
    Assert-True ($zonePlanning.Length -gt 0) 'The zone-planning seam is not statically auditable.'
    Assert-NotMatches $zonePlanning '\bbox\.set_' 'Zone planning must not mutate TradingView objects.'
    $zoneApply = [regex]::Match($canonical, '(?ms)^f_apply_zone_plan\(.*?^f_calendar_dte\(').Value
    Assert-Matches $zoneApply 'f_update_zone\(' 'The zone apply seam must consume the bounded plan through one mutator.'

    $lastBarRenderer = [regex]::Match($canonical, '(?ms)^if barstate\.islast\s*$.*?^if enableDashboard and not na\(dashboard\) and barstate\.islast').Value
    Assert-Matches $lastBarRenderer '^\s*f_chart_line_plan_reset\(' 'The last-bar renderer must reset every line slot before composition.'
    Assert-Matches $lastBarRenderer '^\s*f_apply_chart_line_plan\(' 'The last-bar renderer must apply exactly the resolved line plan.'
    Assert-Matches $lastBarRenderer '^\s*f_zone_plan_reset\(' 'The last-bar renderer must reset every zone slot before composition.'
    Assert-Matches $lastBarRenderer '^\s*f_apply_zone_plan\(' 'The last-bar renderer must apply exactly the resolved zone plan.'
    Assert-NotMatches $lastBarRenderer '^\s*f_update_line\(' 'Callers must not bypass the chart line plan with direct mutation.'
    Assert-NotMatches $lastBarRenderer '^\s*f_update_zone\(' 'Callers must not bypass the zone plan with direct mutation.'
}

Invoke-ContractTest 'Pine source is strict UTF-8 and declares v6' {
    Assert-Matches $canonical '^//@version=6$' 'The canonical source must start with Pine v6.'
    Assert-NotMatches $canonical "\uFFFD|Ã|Â|â€" 'The canonical source contains replacement or mojibake markers.'
}

Invoke-ContractTest 'Non-standard charts fail closed' {
    Assert-Matches $canonical '^bool chartContextSupported = chart\.is_standard$' 'Missing the standard-chart capability guard.'
    Assert-Matches $canonical '^const string DIAG_CHART_NON_STANDARD = "CHART_NON_STANDARD"$' 'Missing the stable non-standard-chart diagnostic code.'
    Assert-Matches $canonical '^\s*result := "UNSUPPORTED \u00B7 Use a standard price chart\."$' 'Missing the approved non-standard-chart diagnostic copy.'
    Assert-Matches $canonical '^bool activeCboeConfigurationUsable = chartContextSupported and ' 'CBOE dashboard metrics must be gated by the chart context.'
    Assert-Matches $canonical '^bool comparisonTimingAcceptable = chartContextSupported and ' 'Comparison confidence must be gated by the chart context.'
    Assert-Matches $canonical 'comparisonStatus := "CHART UNSUPPORTED"' 'The comparison dashboard needs an explicit unsupported-chart state.'
    Assert-Matches $canonical '^if chartContextSupported and anchorMode == ANCHOR_MANUAL$' 'Even manual anchor resolution must be suppressed on unsupported charts.'
    Assert-Matches $canonical '^bool alertEventAllowed = chartContextSupported and ' 'Alerts must be gated by the standard-chart contract.'
}

Invoke-ContractTest 'Automatic anchors support intraday time bars or exact 1D only' {
    Assert-Matches $canonical '^bool exactDailyTimeframe = timeframe\.isdaily and timeframe\.multiplier == 1$' 'Automatic daily detection must distinguish Pine''s exact D timeframe from multi-day bars.'
    Assert-Matches $canonical '^bool dailyBarMatchesConfiguredRth = chartContextSupported and exactDailyTimeframe and not na\(time\) and not na\(time_close\)$' 'Exact daily eligibility must use Pine daily-bar semantics rather than intraday session timestamps.'
    Assert-Matches $canonical '^bool previousDailyBarMatchesConfiguredRth = chartContextSupported and exactDailyTimeframe and not na\(time\[1\]\) and not na\(time_close\[1\]\)$' 'Previous daily anchors must use the same exact-daily eligibility contract.'
    Assert-Matches $canonical '^bool automaticIntradayTimeframeSupported = timeframe\.isintraday and not timeframe\.isticks$' 'Automatic intraday anchors must reject tick charts.'
    Assert-Matches $canonical '^bool automaticAnchorTimeframeSupported = automaticIntradayTimeframeSupported or dailyBarMatchesConfiguredRth$' 'Missing the explicit automatic-anchor timeframe contract.'
    Assert-Matches $canonical '^const string DIAG_ANCHOR_TIMEFRAME_UNSUPPORTED = "ANCHOR_TIMEFRAME_UNSUPPORTED"$' 'Missing the stable unsupported automatic-anchor diagnostic code.'
    Assert-Matches $canonical '^\s*result := "UNSUPPORTED \u00B7 Use a supported Anchor timeframe or Manual Price\."$' 'Missing the approved unsupported automatic-anchor diagnostic copy.'
    Assert-NotMatches $canonical '^bool confirmedDailySessionCloseBar = timeframe\.isdaily ' 'Multi-day timeframes must not be treated as daily session closes.'
    Assert-NotMatches $canonical '^if not timeframe\.isintraday$' 'Weekly/monthly/multi-day bars must not silently become previous-session anchors.'
}

Invoke-ContractTest 'Configured premarket state drives session rollover' {
    Assert-Matches $canonical '^bool configuredPremarketBar = automaticIntradayTimeframeSupported and not na\(time\(timeframe\.period, premarketSession, premarketTimezone\)\)$' 'The rollover must use the configured premarket session.'
    Assert-NotMatches $canonical 'session\.ispremarket' 'Exchange premarket flags must not be mixed into the configured session model.'
}

Invoke-ContractTest 'Early-close fallback cannot capture extended-hours bars' {
    Assert-Matches $canonical '^bool confirmedExchangeFallbackCloseBar = regularMarketBar and not na\(time_close\) and time_close <= automaticRthEndTimestamp and session\.islastbar_regular and barstate\.isconfirmed$' 'The fallback must require a configured-RTH bar whose actual close does not exceed the configured end.'
    $configuredEnd = 1600L
    Assert-True (Test-ExchangeFallbackEligibility $true 1300L $configuredEnd $true $true) 'A confirmed early-close RTH bar should be eligible.'
    Assert-True (-not (Test-ExchangeFallbackEligibility $true 1615L $configuredEnd $true $true)) 'A bar closing after configured RTH must be rejected.'
    Assert-True (-not (Test-ExchangeFallbackEligibility $false 1300L $configuredEnd $true $true)) 'A bar outside configured RTH must be rejected.'
}

Invoke-ContractTest 'Captured session dates use actual close timestamps' {
    Assert-Matches $canonical '^int automaticSessionDateKey = f_date_key\(time_close, automaticRthTimezone\)$' 'The session date key must come from time_close.'
    Assert-Matches $canonical '^\s*lastConfirmedRegularCloseDate := automaticSessionDateKey$' 'The captured close date must use the close-time date key.'
    Assert-Matches $canonical 'requiredCboeFinalSourceTime := timestamp\(cboeTimezone, year\(time_close, cboeTimezone\), month\(time_close, cboeTimezone\), dayofmonth\(time_close, cboeTimezone\)' 'The required CBOE final must be dated from the captured close timestamp.'
}

Invoke-ContractTest 'CBOE final time must align to its source resolution' {
    Assert-Matches $canonical '^bool cboeFinalTimeAligned = cboeSourceTimeframeDefined and cboeFinalSecondOfDay % int\(cboeSourceTimeframeSeconds\) == 0$' 'Missing source-resolution alignment validation for the configured final time.'
    Assert-Matches $canonical 'CBOE FINAL TIME MISALIGNED' 'Missing the explicit final-time misalignment diagnostic.'
    Assert-Equal ((16 * 60 + 15) % 3) 0 '16:15 must align to a three-minute source.'
    Assert-True (((16 * 60 + 16) % 3) -ne 0) '16:16 must not align to a three-minute source.'
}

Invoke-ContractTest 'Next Session CBOE finalization fails closed on unsupported chart timeframes' {
    Assert-Matches $canonical '^bool nextSessionCboeFinalizationTimeframeSupported = automaticIntradayTimeframeSupported or exactDailyTimeframe$' 'Next Session CBOE finalization needs its own intraday-or-exact-daily capability guard.'
    Assert-Matches $canonical '^bool selectedCboeFinalizationTimeframeUnsupported = mapMode == MAP_NEXT and \(displayVixMap or displayVix1dMap\) and not nextSessionCboeFinalizationTimeframeSupported$' 'Selected Next Session CBOE maps must expose unsupported finalization timeframes.'
    Assert-Matches $canonical 'UNSUPPORTED NEXT-SESSION FINALIZATION TF' 'Missing the explicit unsupported Next Session finalization diagnostic.'
    Assert-Matches $canonical '^bool waitingForVixFinal = .*nextSessionCboeFinalizationTimeframeSupported' 'VIX waiting state must be impossible when finalization cannot run.'
    Assert-Matches $canonical '^bool waitingForVix1dFinal = .*nextSessionCboeFinalizationTimeframeSupported' 'VIX1D waiting state must be impossible when finalization cannot run.'

    Assert-True (Test-NextSessionCboeFinalizationSupport $true $false) 'Intraday time bars should support Next Session CBOE finalization.'
    Assert-True (Test-NextSessionCboeFinalizationSupport $false $true) 'Exact daily bars should support Next Session CBOE finalization.'
    Assert-True (-not (Test-NextSessionCboeFinalizationSupport $false $false)) 'Multi-day, weekly, monthly, and tick contexts must fail closed even with a manual anchor.'
}

Invoke-ContractTest 'Expiration validation uses the live date instead of a future scheduled close' {
    Assert-Matches $canonical '^int contractValidationDateKey = automaticSessionDateKey$' 'Contract validation needs a date separate from session-anchor state.'
    Assert-Matches $canonical '^if barstate\.isrealtime and not barstate\.isconfirmed$' 'An open realtime bar must be detected before using timenow for contract validation.'
    Assert-Matches $canonical '^\s*contractValidationDateKey := f_date_key\(timenow, automaticRthTimezone\)$' 'Open realtime bars must validate expiration against the current wall-clock date.'
    Assert-Matches $canonical '^int expirationReferenceDateKey = contractValidationDateKey$' 'Expiration validation must start from the dedicated contract date.'

    Assert-Equal (Get-ContractValidationDateKey 20260911 20260904 $true $false $false $null) 20260904 'An open weekly realtime bar must not reject expirations before its scheduled Friday close.'
    Assert-Equal (Get-ContractValidationDateKey 20260903 20260904 $false $true $false $null) 20260903 'Confirmed historical bars must retain their own close date.'
    Assert-Equal (Get-ContractValidationDateKey 20260911 20260904 $true $false $true 20260903) 20260903 'A prepared Next Session map must retain its captured RTH close date.'
}

Invoke-ContractTest 'Cross-source alignment is strict and independent from freshness' {
    Assert-Matches $canonical '^const float CBOE_SOURCE_ALIGNMENT_TOLERANCE_MINUTES = 0\.0$' 'The VIX/VIX1D pairing tolerance must be explicit and exact by default.'
    Assert-Matches $canonical '^bool cboeCrossSourceAlignmentRequired = displayVixMap and displayVix1dMap$' 'Cross-source alignment should apply only when both maps are selected.'
    Assert-Matches $canonical '^\s*cboeSourcesAligned := not na\(cboeSourceSkewMinutes\) and cboeSourceSkewMinutes <= CBOE_SOURCE_ALIGNMENT_TOLERANCE_MINUTES$' 'Both selected sources must have timestamps within the dedicated strict tolerance.'
    Assert-NotMatches $canonical 'cboeSourceSkewMinutes <= sourceFreshToleranceMinutes' 'Freshness allowance must not relax cross-source timestamp pairing.'

    Assert-True (Test-CboePairAlignment $false $null $null 0.0) 'A single selected CBOE map does not require pair alignment.'
    Assert-True (Test-CboePairAlignment $true 1000000L 1000000L 0.0) 'Identical source timestamps must align.'
    Assert-True (-not (Test-CboePairAlignment $true 1000000L 1060000L 0.0)) 'A one-minute skew must fail exact pairing.'
    Assert-True (-not (Test-CboePairAlignment $true 1000000L $null 0.0)) 'A missing selected source timestamp must not be treated as aligned.'
}

Invoke-ContractTest 'Custom VIX symbols remain usable but never silently inherit verified units' {
    Assert-Matches $canonical '^const string DEFAULT_VIX1D_SYMBOL = "CBOE:VIX1D"$' 'The verified VIX1D default symbol must be explicit.'
    Assert-Matches $canonical '^const string DEFAULT_VIX_SYMBOL = "CBOE:VIX"$' 'The verified VIX default symbol must be explicit.'
    Assert-Matches $canonical 'CUSTOM SOURCE . VERIFY ANNUALIZED % UNITS' 'Custom volatility symbols need a visible unit warning.'
    Assert-Matches $canonical 'request\.security\(vix1dSymbol,' 'The selected VIX1D symbol must remain the actual request source.'
    Assert-Matches $canonical 'request\.security\(vixSymbol,' 'The selected VIX symbol must remain the actual request source.'
    Assert-Matches $canonical '^bool diagnosticCustomVolSource = ' 'Custom source provenance must remain a first-class diagnostic; Compact intentionally hides detailed source rows.'
}

Invoke-ContractTest 'Comparison confidence requires valid ATM metadata and inputs' {
    Assert-Matches $canonical '^bool comparisonInputsAcceptable = ivInputsValid and expirationValid and \(not atmStrikeProvided or atmStrikeValid\)$' 'Comparison confidence must include numeric IV, expiration, and supplied-strike validity.'
    Assert-Matches $canonical 'ATM IV INPUT INVALID' 'Missing invalid ATM input comparison status.'
    Assert-Matches $canonical 'EXPIRATION NOT PROVIDED' 'Missing unprovided-expiration comparison status.'
    Assert-Matches $canonical 'USER-ATTESTED / TIMING ACCEPTABLE' 'Missing the explicit successful comparison status.'
}

Invoke-ContractTest 'Invalid context thresholds are visible to users' {
    Assert-Matches $canonical '^bool contextThresholdsValid = volDiscountThreshold < volPremiumThreshold$' 'Threshold ordering contract is missing.'
    Assert-Matches $canonical 'CHECK CONTEXT THRESHOLDS' 'Invalid threshold ordering must produce an explicit diagnostic.'
}

Invoke-ContractTest 'Daily-IV formulas preserve full precision' {
    Assert-Matches $canonical 'finalDailyAtmIvPct := \(callDailyAtmIvPct \+ putDailyAtmIvPct\) / 2\.0' 'Direct daily ATM IV must average the two resolved daily legs.'
    Assert-Matches $canonical 'callDailyAtmIvPct := activeCallIvPct / math\.sqrt\(tradingDaysPerYear\)' 'Annualized Call IV must be converted per leg.'
    Assert-Matches $canonical 'putDailyAtmIvPct := activePutIvPct / math\.sqrt\(tradingDaysPerYear\)' 'Annualized Put IV must be converted per leg.'
    Assert-Matches $canonical 'atmSigmaSymmetricPoints := resolvedAnchor \* finalDailyAtmIvDecimal' 'One-sigma points must use the unrounded daily IV decimal.'

    $averageDailyIvPct = (0.9491 + 0.9376) / 2.0
    $sigmaPoints = 7745.06 * ($averageDailyIvPct / 100.0)
    Assert-Near $averageDailyIvPct 0.94335 0.0000001 'Daily IV average regression failed.'
    Assert-Near $sigmaPoints 73.06302351 0.0001 'One-sigma regression failed.'

    $annualDailyAverage = ((15.0 / [Math]::Sqrt(252.0)) + (17.0 / [Math]::Sqrt(252.0))) / 2.0
    Assert-Near $annualDailyAverage (16.0 / [Math]::Sqrt(252.0)) 0.0000001 'Annualized-to-daily conversion regression failed.'
}

Invoke-ContractTest 'Daily-IV formulas support ATM Straddle Mid BSM conversion and sanity ceiling' {
    Assert-Matches $canonical '^const float STRADDLE_TO_ONE_SIGMA = 1\.2533141373155001$' 'Straddle-to-1-sigma constant must equal sqrt(pi / 2).'
    Assert-Matches $canonical '^const string METHOD_STRADDLE = "ATM Straddle Mid \(pts\)"$' 'Straddle input method label changed.'
    Assert-Matches $canonical 'float straddleDailyIvPct = \(atmStraddleMidPts \* STRADDLE_TO_ONE_SIGMA / resolvedAnchor\) \* 100\.0' 'Straddle daily IV derivation formula changed.'
    Assert-Matches $canonical 'bool straddleWaitingAnchor = usingStraddleMethod and atmStraddleMidPts > 0\.0 and not anchorValid' 'Straddle must wait cleanly for a pending anchor without raising ATM_IV_INVALID.'

    $straddleFactor = [Math]::Sqrt([Math]::PI / 2.0)
    Assert-Near $straddleFactor 1.2533141373155001 1e-12 'Straddle conversion factor drifted from sqrt(pi / 2).'
    $oneSigma = 36.0 * $straddleFactor
    $derivedDailyIvPct = ($oneSigma / 5800.0) * 100.0
    Assert-Near $oneSigma 45.11930894 0.0001 'Straddle 1-sigma conversion regression failed.'
    Assert-Near $derivedDailyIvPct 0.77791912 0.0000001 'Straddle daily IV percent regression failed.'
    $typoDailyIvPct = (5800.0 * $straddleFactor / 5800.0) * 100.0
    Assert-True ($typoDailyIvPct -gt 10.0) 'Entering index price instead of straddle premium must exceed the 10% sanity ceiling.'
}

Invoke-ContractTest 'Expiration presets resolve 0DTE and 1DTE weekdays across weekends and DST safely' {
    Assert-Matches $canonical '^const string EXPIRATION_MODE_CUSTOM = "Custom \(YYYY-MM-DD\)"$' 'Custom expiration preset copy changed.'
    Assert-Matches $canonical '^const string EXPIRATION_MODE_0DTE = "0DTE \(Session Date\)"$' '0DTE expiration preset copy changed.'
    Assert-Matches $canonical '^const string EXPIRATION_MODE_1DTE = "1DTE \(Next Weekday\)"$' '1DTE expiration preset copy changed.'
    Assert-Matches $canonical '^f_next_weekday_date_key\(' 'Next-weekday helper is missing.'
    Assert-Matches $canonical '^f_format_date_key\(' 'Date-key formatter helper is missing.'

    function Get-NextWeekdayDate([datetime]$BaseDate) {
        $addDays = if ($BaseDate.DayOfWeek -eq [DayOfWeek]::Friday) { 3 } elseif ($BaseDate.DayOfWeek -eq [DayOfWeek]::Saturday) { 2 } else { 1 }
        return $BaseDate.Date.AddDays($addDays)
    }
    Assert-Equal (Get-NextWeekdayDate ([datetime]'2026-12-28')).ToString('yyyy-MM-dd') '2026-12-29' 'Monday 1DTE must advance to Tuesday.'
    Assert-Equal (Get-NextWeekdayDate ([datetime]'2026-12-25')).ToString('yyyy-MM-dd') '2026-12-28' 'Friday 1DTE must advance to Monday.'
    Assert-Equal (Get-NextWeekdayDate ([datetime]'2026-12-26')).ToString('yyyy-MM-dd') '2026-12-28' 'Saturday must advance to Monday.'
    Assert-Equal (Get-NextWeekdayDate ([datetime]'2026-12-27')).ToString('yyyy-MM-dd') '2026-12-28' 'Sunday must advance to Monday.'
    Assert-Equal (Get-NextWeekdayDate ([datetime]'2026-03-06')).ToString('yyyy-MM-dd') '2026-03-09' 'Friday before spring DST must advance cleanly to Monday.'
    Assert-Equal (Get-NextWeekdayDate ([datetime]'2026-10-30')).ToString('yyyy-MM-dd') '2026-11-02' 'Friday before autumn DST must advance cleanly to Monday.'
    Assert-Equal (Get-NextWeekdayDate (Get-NextWeekdayDate ([datetime]'2026-12-24'))).ToString('yyyy-MM-dd') '2026-12-28' 'Next Session 1DTE from Thursday must advance two weekdays to Monday.'
}

Invoke-ContractTest 'Daily-IV formulas support Linear and Log-Normal sigma projections under CC-A05' {
    Assert-Matches $canonical '^const string PROJECTION_LINEAR = "Linear"$' 'Linear projection label changed.'
    Assert-Matches $canonical '^const string PROJECTION_LOGNORMAL = "Log-Normal \(exp\)"$' 'Log-Normal projection label changed.'
    Assert-Matches $canonical '^f_sigma_level_price\(' 'Central sigma projection helper is missing.'
    Assert-Matches $canonical 'anchorValue \* math\.exp\(sigmaDecimal \* multiplier\)' 'Upper log-normal projection formula changed.'
    Assert-Matches $canonical 'anchorValue \* math\.exp\(-sigmaDecimal \* multiplier\)' 'Lower log-normal projection formula changed.'
    Assert-Matches $canonical 'math\.log\(close / resolvedAnchor\) / \(consumptionSigmaPoints / resolvedAnchor\)' 'Log-normal movement position inverse formula changed.'

    $anchor = 6000.0
    $sigmaDec = 0.01
    $oneSigmaPts = $anchor * $sigmaDec
    $linUp1 = $anchor + $oneSigmaPts * 1.0
    $linDn1 = $anchor - $oneSigmaPts * 1.0
    $logUp1 = $anchor * [Math]::Exp($sigmaDec * 1.0)
    $logDn1 = $anchor * [Math]::Exp(-$sigmaDec * 1.0)
    $logUp3 = $anchor * [Math]::Exp($sigmaDec * 3.0)
    $logDn3 = $anchor * [Math]::Exp(-$sigmaDec * 3.0)
    Assert-Near $linUp1 6060.0 0.0000001 'Linear +1 sigma mismatch.'
    Assert-Near $linDn1 5940.0 0.0000001 'Linear -1 sigma mismatch.'
    Assert-Near $logUp1 6060.3010025 0.0001 'Log-Normal +1 sigma mismatch.'
    Assert-Near $logDn1 5940.2990025 0.0001 'Log-Normal -1 sigma mismatch.'
    Assert-Near ($logUp1 * $logDn1) ($anchor * $anchor) 0.0001 'Log-Normal bands must satisfy geometric symmetry upper * lower = Anchor^2.'
    Assert-Near ([Math]::Log($logUp1 / $anchor) / $sigmaDec) 1.0 0.0000001 'Log-Normal currentSigmaPosition at +1 sigma must equal +1.00.'
    Assert-Near ([Math]::Log($logDn1 / $anchor) / $sigmaDec) -1.0 0.0000001 'Log-Normal currentSigmaPosition at -1 sigma must equal -1.00.'
    Assert-True ($logUp3 -gt ($anchor + $oneSigmaPts * 3.0)) 'Log-Normal +3 sigma must exceed Linear +3 sigma.'
    Assert-True ($logDn3 -gt ($anchor - $oneSigmaPts * 3.0)) 'Log-Normal -3 sigma must stay above Linear -3 sigma.'
    Assert-True (($anchor * [Math]::Exp(-0.40 * 3.0)) -gt 0.0) 'Log-Normal lower tail must remain strictly positive even under extreme volatility.'
}

Invoke-ContractTest 'Manual IV Anchor/Capture drift and 0DTE intraday RTH alignment diagnostics remain non-blocking under CC-A05' {
    Assert-Matches $canonical '^const string DIAG_ANCHOR_CAPTURE_DRIFT = "ANCHOR_CAPTURE_DRIFT"$' 'Missing ANCHOR_CAPTURE_DRIFT constant.'
    Assert-Matches $canonical '^const string DIAG_INTRADAY_RTH_ALIGNMENT = "INTRADAY_RTH_ALIGNMENT"$' 'Missing INTRADAY_RTH_ALIGNMENT constant.'
    Assert-Matches $canonical '^f_rth_session_duration_ms\(' 'Missing RTH session duration helper.'
    Assert-Matches $canonical 'anchorCaptureDriftPct := math\.abs\(resolvedAnchor - ivSnapshotUnderlyingPrice\) / resolvedAnchor \* 100\.0' 'Anchor/Capture drift formula changed.'
    Assert-Matches $canonical '^bool anchorCaptureDriftHigh = .*anchorCaptureDriftPct > anchorCaptureDriftLimitPct$' 'Anchor/Capture drift must use a strict greater-than boundary.'
    Assert-Matches $canonical 'intradayRthSqrtScale := math\.sqrt\(remainingRthMs / rthSessionDurationMs\)' '0DTE RTH remaining sqrt(t/T) formula changed.'
    Assert-True ($canonical.Contains('DRIFT · IV capture underlying differs from Anchor by ')) 'ANCHOR_CAPTURE_DRIFT message copy drifted.'
    Assert-True ($canonical.Contains('min to RTH close (√t/T ')) 'INTRADAY_RTH_ALIGNMENT message copy drifted.'

    $driftAtLimit = [Math]::Abs(6000.0 - 6045.0) / 6000.0 * 100.0
    Assert-Near $driftAtLimit 0.75 0.0000001 'Exact 0.75% drift calculation failed.'
    Assert-True (-not ($driftAtLimit -gt 0.75)) 'Drift equal to limit must not warn.'
    $driftAbove = [Math]::Abs(6000.0 - 6045.5) / 6000.0 * 100.0
    Assert-True ($driftAbove -gt 0.75) 'Drift above limit must trigger ANCHOR_CAPTURE_DRIFT.'

    $rthMinutes = (16 * 60 + 0) - (9 * 60 + 30)
    Assert-Equal $rthMinutes 390 'Standard 0930-1600 RTH session must be 390 minutes.'
    Assert-Near ([Math]::Sqrt(195.0 / 390.0)) 0.7071068 0.000001 'Half-session remaining sqrt(t/T) must equal sqrt(0.5).'

    foreach ($frozenAssignment in @('anchorValid', 'ivInputsValid', 'atmMapValid', 'comparisonAcceptable', 'mapIsValid', 'alertEventAllowed')) {
        $assignment = [regex]::Match($canonical, "(?m)^bool $frozenAssignment = (?<expression>[^\r\n]+)$")
        Assert-True $assignment.Success "Frozen assignment '$frozenAssignment' is not directly auditable."
        Assert-NotMatches $assignment.Groups['expression'].Value '(?i)drift|intradayRth|rthRemaining|rthSqrt' "CC-A05 diagnostics leaked into frozen assignment '$frozenAssignment'."
    }
}

Invoke-ContractTest 'VIX maps use source-specific annualization bases' {
    Assert-Matches $canonical '^const float VIX1D_BUSINESS_DAYS = 252\.0$' 'VIX1D must retain the Cboe business-year basis.'
    Assert-Matches $canonical '^const float VIX_CALENDAR_DAYS = 365\.0$' 'VIX must expose the Cboe calendar-year basis.'
    Assert-Matches $canonical 'vix1dDailyVolDecimal := \(vix1dValue / 100\.0\) / math\.sqrt\(VIX1D_BUSINESS_DAYS\)' 'VIX1D must use the business-day annualization basis.'
    Assert-Matches $canonical 'vixDailyVolDecimal := \(vixValue / 100\.0\) / math\.sqrt\(VIX_CALENDAR_DAYS\)' 'VIX must use the calendar-day annualization basis.'
    Assert-Matches $canonical 'Calendar-Day Equivalent' 'The VIX dashboard label must identify its calendar-day convention.'

    $vix1dDailyDecimal = (16.0 / 100.0) / [Math]::Sqrt(252.0)
    $vixCalendarDailyDecimal = (16.0 / 100.0) / [Math]::Sqrt(365.0)
    Assert-Near $vix1dDailyDecimal 0.0100790526 0.0000001 'VIX1D business-day conversion regression failed.'
    Assert-Near $vixCalendarDailyDecimal 0.0083747828 0.0000001 'VIX calendar-day conversion regression failed.'
    Assert-True ($vixCalendarDailyDecimal -lt $vix1dDailyDecimal) 'Calendar-day VIX conversion should be narrower than the 252-session conversion.'
}

Invoke-ContractTest 'VIX maps preserve calendar-day geometry while cross-horizon ratios use homogeneous business-day basis' {
    Assert-Matches $canonical 'vixSigmaPoints := resolvedAnchor \* vixDailyVolDecimal' 'VIX map geometry must retain the calendar-day daily decimal.'
    Assert-Matches $canonical 'vixComparisonDailyVolDecimal := \(vixValue / 100\.0\) / math\.sqrt\(VIX1D_BUSINESS_DAYS\)' 'Cross-horizon VIX comparisons must normalize onto the 252-business-day basis.'
    Assert-Matches $canonical 'atmVixRatio := finalDailyAtmIvDecimal / vixComparisonDailyVolDecimal' 'ATM/VIX ratio must use the homogeneous business-day VIX basis.'
    Assert-Matches $canonical 'atmVixSpreadPct := finalDailyAtmIvPct - vixComparisonDailyEquivalentPct' 'ATM/VIX spread must use the homogeneous business-day VIX percentage.'
    Assert-Matches $canonical 'vix1dVixRatio := vix1dDailyVolDecimal / vixComparisonDailyVolDecimal' 'VIX1D/VIX ratio must use the homogeneous business-day VIX basis.'

    $flatAtmDailyDecimal = (15.0 / 100.0) / [Math]::Sqrt(252.0)
    $flatVix1dDailyDecimal = (15.0 / 100.0) / [Math]::Sqrt(252.0)
    $flatVixComparisonDecimal = (15.0 / 100.0) / [Math]::Sqrt(252.0)
    $biasedCalendarVixDecimal = (15.0 / 100.0) / [Math]::Sqrt(365.0)
    Assert-Near ($flatAtmDailyDecimal / $flatVixComparisonDecimal) 1.0 0.0000001 'Flat 15% annualized ATM vs 15.0 VIX must produce a 1.00x ratio.'
    Assert-Near ($flatVix1dDailyDecimal / $flatVixComparisonDecimal) 1.0 0.0000001 'Flat 15.0 VIX1D vs 15.0 VIX must produce a 1.00x term-structure ratio.'
    Assert-Near (($flatAtmDailyDecimal - $flatVixComparisonDecimal) * 100.0) 0.0 0.0000001 'Flat 15% annualized ATM vs 15.0 VIX must produce a 0.0000% spread.'
    Assert-True (($flatVix1dDailyDecimal / $biasedCalendarVixDecimal) -gt 1.20) 'Mixing 252-day and 365-day daily decimals falsely trips the 1.20 premium threshold on a flat 15 vs 15 term structure.'
}

Invoke-ContractTest 'Request and alert topology remains bounded' {
    $executable = Get-ExecutablePine $canonical
    Assert-Equal ([regex]::Matches($executable, 'request\.security\(').Count) 2 'The indicator must retain exactly two CBOE requests.'
    Assert-Equal ([regex]::Matches($executable, 'lookahead = barmerge\.lookahead_off').Count) 2 'Each CBOE request must use lookahead_off.'
    Assert-Equal ([regex]::Matches($executable, 'barmerge\.lookahead_on').Count) 0 'No request may use lookahead_on.'
    Assert-Equal ([regex]::Matches($executable, '(?m)^alertcondition\(').Count) 10 'The public alert contract changed unexpectedly.'
    Assert-Equal ([regex]::Matches($executable, 'table\.new\(').Count) 1 'The dashboard must remain a single persistent table.'
    Assert-NotMatches $executable 'extend\.right' 'Persistent drawings must remain bounded.'
}

Invoke-ContractTest 'Request and alert topology gates conditional CBOE requests and daily caches under CC-A04' {
    Assert-True ($canonical.Contains('var bool needVixRequest = showVixMap or consumptionReference == CONSUMPTION_VIX')) 'VIX request gating condition missing or drifted.'
    Assert-True ($canonical.Contains('var bool needVix1dRequest = showVix1dMap or consumptionReference == CONSUMPTION_VIX1D')) 'VIX1D request gating condition missing or drifted.'
    Assert-Matches $canonical '(?ms)^if needVixRequest\r?\n    \[reqLiveVixValue,[^\r\n]+request\.security\(vixSymbol, cboeSourceTimeframe, f_cboe_source_payload\(' 'VIX request.security must be gated inside if needVixRequest.'
    Assert-Matches $canonical '(?ms)^if needVix1dRequest\r?\n    \[reqLiveVix1dValue,[^\r\n]+request\.security\(vix1dSymbol, cboeSourceTimeframe, f_cboe_source_payload\(' 'VIX1D request.security must be gated inside if needVix1dRequest.'
    Assert-True ($canonical.Contains('var int cachedDay = na')) 'f_cboe_source_payload must cache day key once per session.'
    Assert-True ($canonical.Contains('var int cachedBarTime = na')) 'f_cboe_source_payload must guard month-to-month dayofmonth collisions.'
    Assert-True ($canonical.Contains('var int cachedRthDateKey = na')) 'automaticRthEndTimestamp must cache per automaticSessionDateKey.'
    Assert-True ($canonical.Contains('var int parsedCustomExpirationDateKey = f_parse_expiration_date_key(expirationLabel, automaticRthTimezone)')) 'Custom expiration parse must execute once via var.'
    Assert-True ($canonical.Contains('var int automaticRthEndHour =')) 'automaticRthEndHour must parse once via var.'
    Assert-True ($canonical.Contains('var int cboeFinalEndHour =')) 'cboeFinalEndHour must parse once via var.'
    Assert-True ($canonical.Contains('var float cboeSourceTimeframeSeconds =')) 'cboeSourceTimeframeSeconds must initialize once via var.'
    Assert-True ($canonical.Contains('var string chartTickerUpper = str.upper(syminfo.ticker)')) 'chartTickerUpper must initialize once via var.'
}

Invoke-ContractTest 'Persistent object budgets remain below declared limits' {
    $manifest = Read-StrictUtf8 $baselineDataPath | ConvertFrom-Json
    $contract = Get-SourceClassContract (Get-PineVersion $canonical) $manifest
    $inventory = Get-PineAllocatedObjectInventory $canonical
    Assert-Matches $canonical 'max_lines_count = 70, max_labels_count = 70, max_boxes_count = 12' 'The declared drawing budgets changed unexpectedly.'
    Assert-Equal ([regex]::Matches($canonical, '(?m)^\s*for objectIndex = 0 to 19$').Count) 6 'Expected three line arrays and three label arrays of twenty objects.'
    Assert-Equal ([regex]::Matches($canonical, '(?m)^\s*for objectIndex = 0 to 8$').Count) 1 'Expected one nine-box zone array.'
    Assert-Equal $inventory.lines $contract.allocatedLines 'Persistent line allocation disagrees with the active source-class contract.'
    Assert-Equal $inventory.labels $contract.allocatedLabels 'Persistent label allocation disagrees with the active source-class contract.'
    Assert-Equal $inventory.boxes $contract.allocatedBoxes 'Persistent box allocation disagrees with the active source-class contract.'
    Assert-True ($inventory.lines -le $contract.declaredMaxLines) 'Persistent lines exceed the declared Pine budget.'
    Assert-True ($inventory.labels -le $contract.declaredMaxLabels) 'Persistent labels exceed the declared Pine budget.'
    Assert-True ($inventory.boxes -le $contract.declaredMaxBoxes) 'Persistent boxes exceed the declared Pine budget.'
}

Invoke-ContractTest 'Pine delimiters and typed-na declarations are safe' {
    $null = Get-PineDelimiterBalance $canonical
    foreach ($line in [regex]::Split($canonical, '\r?\n')) {
        Assert-True (-not ($line -match '^\s*(?:var\s+)?[A-Za-z_]\w*\s*=\s*na\s*$')) "Untyped na declaration found: $line"
    }
}

Invoke-ContractTest 'Dead metadata and unused calculation aliases are removed' {
    Assert-Matches $canonical '^const string INDICATOR_VERSION = "2\.0\.0-rc\.5"$' 'The retained RC version constant changed unexpectedly.'
    $compactPlanner = [regex]::Match($canonical, '(?ms)^f_resolve_compact_dashboard\(.*?^f_resolve_expanded_dashboard\(').Value
    Assert-NotMatches $compactPlanner 'INDICATOR_VERSION' 'Compact must omit the release version under the approved dashboard specification.'
    Assert-NotMatches $canonical 'INDICATOR_NAME|INDICATOR_AUTHOR|INDICATOR_LICENSE|INDICATOR_MODIFIED|averageSourceIvPct|atmInputsValid|bool vixFresh =|bool vix1dFresh =|automaticRthStartHour|automaticRthStartMinute|automaticRthStartTimestamp|atmSigmaPoints' 'Known dead declarations remain in the canonical source.'
}

Invoke-ContractTest 'Published variants have identical executable Pine' {
    $canonicalExecutable = Get-ExecutablePine $canonical
    Assert-Equal (Get-ExecutablePine $commented) $canonicalExecutable 'The commented variant has executable drift.'
    Assert-Equal (Get-ExecutablePine $compact) $canonicalExecutable 'The compact variant has executable drift.'
}

Invoke-ContractTest 'Variant synchronization is deterministic and checkable' {
    Assert-True (Test-Path -LiteralPath $syncScriptPath -PathType Leaf) 'scripts/Sync-PineVariants.ps1 is missing.'
    $syncSource = Read-StrictUtf8 $syncScriptPath
    Assert-Matches $syncSource '\[switch\]\$Check' 'The synchronization script must support a non-mutating -Check mode.'
    $syncOutput = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $syncScriptPath -Check 2>&1
    Assert-Equal $LASTEXITCODE 0 'The generated Pine variants failed the non-mutating synchronization check.'
    Assert-True (($syncOutput -join "`n").Contains('Pine variants are synchronized.')) 'The synchronization check did not report a synchronized result.'
}

Invoke-ContractTest 'README documents supported contexts and validation limits' {
    $readme = Read-StrictUtf8 $readmePath
    foreach ($requiredText in @(
        'SPX Implied Sigma Map',
        'Scale price chart only',
        'Non-standard charts',
        'Automatic Anchor',
        'CBOE Source Timeframe',
        'Data and validation statuses',
        'UNSUPPORTED NEXT-SESSION FINALIZATION TF',
        'strictly timestamp-matched',
        'CUSTOM SOURCE',
        'open realtime bar',
        'TradingView compilation',
        'tests\Run-Tests.ps1',
        'scripts\Sync-PineVariants.ps1'
    )) {
        Assert-True ($readme.Contains($requiredText)) "README is missing '$requiredText'."
    }
}

Invoke-ContractTest 'Release lineage and current source identity are recorded without promotion drift' {
    $changelog = Read-StrictUtf8 $changelogPath
    $releaseHeader = "## [1.5.4] $([char]0x2014) 4 Sep 2026"
    Assert-True ($changelog.Contains($releaseHeader)) 'CHANGELOG must record the validated 1.5.4 release.'
    Assert-Matches $changelog 'unsupported Next Session CBOE finalization' 'CHANGELOG must record the higher-timeframe fail-closed correction.'
    Assert-Matches $changelog 'strict exact-timestamp pairing' 'CHANGELOG must record the dedicated cross-source alignment rule.'
    Assert-Matches $changelog 'Custom VIX1D or VIX symbols' 'CHANGELOG must record custom-source provenance warnings.'

    $currentVersion = Get-PineVersion $canonical
    if ($currentVersion -eq '1.5.4') {
        Assert-Matches $canonical '^// Version: 1\.5\.4$' 'The baseline source header must identify version 1.5.4.'
    }
    else {
        Assert-Matches $currentVersion '^2\.0\.0-rc\.\d+$' 'The working source must remain an approved RC until final promotion is explicitly authorized.'
        Assert-NotMatches $canonical '^// Version: 2\.0\.0$' 'The source was promoted to final 2.0.0 without the promotion gate.'
    }
}

Write-Output ''
Invoke-ContractTest 'Task 10 label plans consume visible geometry and preserve exact prices' {
    Assert-Matches $canonical 'f_resolve_label_visibility\(chartLabelVisibility, chartLinePlanPrices, chartLinePlanVisible' 'Labels must consume the completed line plan.'
    Assert-Matches $canonical 'content != LABEL_NONE and array.get\(lineVisibility, slot\) and not na\(array.get\(prices, slot\)\) and familyEnabled' 'Eligibility must fail closed before density.'
    Assert-Matches $canonical 'label.set_xy\(handle, baseBar \+ f_label_lane\(slot\), na\(price\) \? currentPrice : price\)' 'Visible label y must remain the original price.'
    Assert-Matches $canonical 'label.set_tooltip\(handle, visible \? f_label_tooltip.* : ""\)' 'Hidden labels must clear tooltips.'
    Assert-Matches $canonical 'slot >= 61 \? mutedText : primaryText' 'Labels must use neutral theme tokens.'
    Assert-NotMatches $canonical 'f_update_sigma_label|f_update_structure_label|atmLabelPrefix' 'Legacy label mutation paths must be removed.'
}

Invoke-ContractTest 'Task 10 global selection has sided winners stable ties and lane-local duplicates' {
    Assert-Matches $canonical 'if price >= referencePrice and f_label_closer' 'Missing upper partition.'
    Assert-Matches $canonical 'if price <= referencePrice and f_label_closer' 'Missing lower partition.'
    Assert-Matches $canonical 'if above == below\s+below := -1' 'An exact-price object must render once.'
    Assert-Matches $canonical 'slot != above and array.get\(eligible, slot\)' 'Second slot must exclude the first.'
    Assert-Matches $canonical 'slot == first or slot == second' 'Nearest selection must cap visible labels at two.'
    Assert-Matches $canonical 'candidateFamily < incumbentFamily' 'Family precedence must precede magnitude.'
    Assert-Matches $canonical 'candidateMagnitude < incumbentMagnitude' 'Magnitude tie-break is required.'
    Assert-Matches $canonical 'f_label_lane\(slot\) == f_label_lane\(other\)' 'Duplicate suppression must be lane-local.'
    Assert-Matches $canonical 'not na\(tickSize\) and tickSize > 0.0' 'Unavailable ticks must not invent a scale.'
    Assert-Matches $canonical 'visible and showDelta and \(slot == first or slot == second\)' 'Delta suffix must use at most two surviving labels.'
}

Invoke-ContractTest 'Task 10 content and badge keep exact copy clearing and semantic placement' {
    foreach ($token in @('ATM manual-IV map', 'VIX1D reference map', 'VIX calendar-day-equivalent map', 'Previous Day High', 'Previous Day Low', 'Premarket High', 'Premarket Low', 'Current-price delta:', 'Distance from Anchor:', (' ' + [char]0x00B7 + ' ' + [char]0x0394 + 'Px '))) {
        Assert-True ($canonical.Contains($token)) "Missing label content: $token"
    }
    Assert-Matches $canonical 'math.abs\(value\) < 0.005 \? 0.0 : value' 'Display rounding must suppress negative zero.'
    Assert-Matches $canonical 'label.set_size\(statusBadge, size.tiny\)' 'Badge size must be fixed.'
    Assert-Matches $canonical 'label.set_style\(statusBadge, label.style_label_center\)' 'Badge must be center style.'
    Assert-Matches $canonical 'str.startswith\(dashboardPositionInput, "Top"\) \? yloc.belowbar : yloc.abovebar' 'Badge must adapt to top dashboards.'
    Assert-Matches $canonical 'badgeVisible \? f_dashboard_status_background\(aggregateState, resolvedTheme\) : color.new\(color.black, 100\)' 'Hidden badge must clear its background.'
    Assert-Matches $canonical 'badgeVisible \? aggregateSymbol.*aggregateState.*badgeAction : ""' 'Badge must clear text and retain state/action.'
    Assert-Matches $canonical 'badgeAction := badgeComponents.*primaryDiagnosticAction' 'PARTIAL must name component availability.'
    Assert-Matches $canonical 'COMPONENT_VALID \? " valid" : availability == COMPONENT_WAITING \? " waiting" : " unavailable"' 'PARTIAL must state availability in words.'
}
. (Join-Path $PSScriptRoot 'Test-ChartLabels.ps1')
. (Join-Path $PSScriptRoot 'Test-IntegratedAcceptance.ps1')
Write-Output ("Result: {0} passed, {1} failed" -f $script:passed, $script:failed)
if ($script:failed -gt 0) {
    exit 1
}
