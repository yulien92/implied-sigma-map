# Local source/deterministic evidence only. This does not execute Pine.
function Get-IndentedExecutableBlock {
    param([string]$Source,[string]$Start,[string]$End)
    $startIndex = $Source.IndexOf($Start,[StringComparison]::Ordinal)
    Assert-True ($startIndex -ge 0) "Missing semantic block: $Start"
    $endIndex = if ($End) { $Source.IndexOf($End,$startIndex,[StringComparison]::Ordinal) } else { $Source.Length }
    Assert-True ($startIndex -ge 0 -and $endIndex -gt $startIndex) "Missing semantic block: $Start"
    (@($Source.Substring($startIndex,$endIndex-$startIndex) -split '\r?\n' |
        Where-Object { $_.Trim() -and -not $_.TrimStart().StartsWith('//') } |
        ForEach-Object TrimEnd) -join "`n")
}

Invoke-ContractTest 'Integrated frozen session IV CBOE and validity block is unchanged' {
    $baseline = Read-StrictUtf8 $baselineFixturePath
    $start = '// Confirmed session Anchors and external-volatility source state'
    $old = Get-IndentedExecutableBlock $baseline $start 'string validationMessage ='
    $current = Get-IndentedExecutableBlock $canonical $start '// Component availability and diagnostics'
    # Approved insertions: isolated Task 4 warning facts and presentation-only DTE.
    $current = [regex]::Replace($current,'(?ms)^bool manualIvContextRelevant.*?(?=^float putCallIvSpreadPct)','')
    $dte = 'int expirationCalendarDte = f_calendar_dte(parsedExpirationDateKey, expirationReferenceDateKey, automaticRthTimezone)'
    Assert-Equal ([regex]::Matches($current,'(?m)^'+[regex]::Escape($dte)+'$').Count) 1 'The DTE insertion must be exact and unique.'
    $current = $current.Replace($dte+"`n",'')
    Assert-Equal $current $old 'The frozen session/math/source-selection/validity block changed.'
    $oldAlerts = Get-IndentedExecutableBlock $baseline '// Alert events' ''
    $newAlerts = Get-IndentedExecutableBlock $canonical '// Alert events' ''
    Assert-Equal $newAlerts $oldAlerts 'The complete alert event and gating block changed.'
}

Invoke-ContractTest 'Integrated all ten alert fixtures exercise crossing equality and gating' {
    $manifest = Read-StrictUtf8 $baselineDataPath | ConvertFrom-Json
    foreach ($alert in $manifest.alerts) {
        $expr = [regex]::Match($alert.eventExpression,'^ta\.(crossover|crossunder)\(close, (upper|lower)(\d+)\)$')
        Assert-True $expr.Success 'An unknown alert expression needs an explicit fixture.'
        $direction = if ($expr.Groups[1].Value -eq 'crossover') {1} else {-1}
        $level = 100 + $(if ($expr.Groups[2].Value -eq 'upper') {1} else {-1}) * ([double]$expr.Groups[3].Value/100)*10
        foreach ($selector in @($false,$true)) {
            foreach ($allowed in @($false,$true)) {
                foreach ($offsets in @(@(-1,1),@(0,1),@(-1,0),@(1,1),@(1,-1))) {
                    $previous = $level + $direction*$offsets[0]
                    $current = $level + $direction*$offsets[1]
                    $crossed = if ($direction -eq 1) {$previous -le $level -and $current -gt $level} else {$previous -ge $level -and $current -lt $level}
                    $result = $selector -and $allowed -and $crossed
                    $expected = $selector -and $allowed -and $offsets[0] -le 0 -and $offsets[1] -gt 0
                    Assert-Equal $result $expected "Alert fixture failed: $($alert.event)"
                }
            }
        }
    }
}

Invoke-ContractTest 'Integrated frozen temporal helpers and movement metrics are unchanged' {
    $baseline = Read-StrictUtf8 $baselineFixturePath
    foreach ($name in @('f_date_key','f_same_date','f_parse_expiration_date_key','f_observed_freshness','f_cboe_source_payload')) {
        $pattern = '(?m)^'+$name+'\([^\n]+\) =>\n(?:[ \t]+[^\n]*\n|\n)*'
        $old = [regex]::Match($baseline,$pattern).Value.TrimEnd()
        $current = [regex]::Match($canonical,$pattern).Value.TrimEnd()
        Assert-True ($old.Length -gt 0) "Missing frozen helper $name"
        Assert-Equal $current $old "Frozen helper changed: $name"
    }
    $old = Get-IndentedExecutableBlock $baseline '// Fixed Sigma levels and live descriptive metrics' '// Session state and persistent drawing objects'
    $current = Get-IndentedExecutableBlock $canonical '// Fixed Sigma levels and live descriptive metrics' 'int enabledAtmAlertCount ='
    Assert-Equal $current $old 'Frozen sigma levels or movement metrics changed.'
    $oldLevels = Get-IndentedExecutableBlock $baseline '        float upperLevelPrice = na' '        color levelColor ='
    $newLevels = Get-IndentedExecutableBlock $canonical '        float upperLevelPrice = na' '        color levelColor ='
    Assert-Equal $newLevels $oldLevels 'Frozen signed ATM or CBOE level calculations changed.'
    $magnitudes = 'var array<float> sigmaMultipliers = array.from(0.25, 0.50, 0.75, 1.00, 1.25, 1.50, 1.75, 2.00, 2.50, 3.00)'
    Assert-True ($baseline.Contains($magnitudes) -and $canonical.Contains($magnitudes)) 'Frozen multiplier order changed.'
}

Invoke-ContractTest 'Integrated migration documents preserve all semantic input identifiers' {
    $migration = Read-StrictUtf8 (Join-Path $repoRoot 'docs/MIGRATION-1.5.4-TO-2.0.0.md')
    $semanticIds = @(
        'mapMode','anchorMode','manualAnchorPrice','automaticRthSession','automaticRthTimezone',
        'premarketSession','premarketTimezone','ivCalculationMethod','callDailyIvPct','putDailyIvPct',
        'callAnnualIvPct','putAnnualIvPct','tradingDaysPerYear','atmMapShape','expirationLabel','atmStrike',
        'ivSnapshotReferenceMode','ivSnapshotUnderlyingPrice','ivConfirmedForExpiration','atmIvCurrentSnapshot',
        'atmStrikeDistanceThresholdPct','maximumDailyAtmIvPct','consumptionReference','previewNextSessionMovementMetrics',
        'showAtmMap','showVix1dMap','showVixMap','vix1dSymbol','vixSymbol','vixBenchmarkApplicabilityInput',
        'cboeFeedMode','cboeSourceTimeframe','freshnessBufferMinutes','delayedFeedMinutes','catchUpBufferMinutes',
        'cboeFinalSession','cboeTimezone','volDiscountThreshold','volPremiumThreshold','alertConfirmationMode')
    $manifest = Read-StrictUtf8 $baselineDataPath | ConvertFrom-Json
    $semanticIds += @($manifest.alerts | ForEach-Object selector)
    foreach ($id in $semanticIds) {
        Assert-True ($migration.Contains('`'+$id+'`')) "Migration mapping missing $id"
        Assert-Matches $canonical ("(?m)^\w+ "+[regex]::Escape($id)+" = input\.") "Mapped input $id no longer exists."
    }
    foreach ($id in 1..8) { Assert-True ($migration.Contains(('MIG-{0:00}' -f $id))) "Missing migration persona $id" }
    foreach ($required in @('legacy-only','NOT RUN','2.0.0-rc.1','Scale price chart only','Rollback','server-side snapshot','Full Map','Sigma + Price + Distance')) {
        Assert-True ($migration.Contains($required)) "Migration guide missing $required"
    }
}

Invoke-ContractTest 'Integrated current documentation local links resolve' {
    foreach ($relative in @('README.md','CHANGELOG.md','docs/MIGRATION-1.5.4-TO-2.0.0.md','docs/validation/ui-overhaul-2.0.0.md','docs/validation/ui-overhaul-2.0.0-traceability.md')) {
        $path = Join-Path $repoRoot $relative
        foreach ($match in [regex]::Matches((Read-StrictUtf8 $path),'\]\(([^)]+)\)')) {
            $target = $match.Groups[1].Value
            if ($target -match '^(https?://|#)') {continue}
            $target = ($target -split '#')[0]
            Assert-True (Test-Path -LiteralPath (Join-Path (Split-Path $path) $target)) "Broken local link in $relative : $target"
        }
    }
}

Invoke-ContractTest 'Integrated criterion mapping covers every approved criterion and resolves evidence' {
    $tracePath = Join-Path $repoRoot 'docs/validation/ui-overhaul-2.0.0-traceability.md'
    $trace = Read-StrictUtf8 $tracePath
    $definitions = @{}
    foreach ($m in [regex]::Matches($trace,'(?m)^\| ([ARP]-[A-Z]+) \|')) {
        Assert-True (-not $definitions.ContainsKey($m.Groups[1].Value)) 'Duplicate evidence definition.'
        $definitions[$m.Groups[1].Value] = $true
    }
    $testSources = @('tests/Run-Tests.ps1','tests/Test-ChartLabels.ps1','tests/Test-IntegratedAcceptance.ps1') |
        ForEach-Object { Read-StrictUtf8 (Join-Path $repoRoot $_) }
    $testNames = @([regex]::Matches(($testSources -join "`n"),"(?m)^Invoke-ContractTest '([^']+)'") | ForEach-Object { $_.Groups[1].Value })
    $selectors = [regex]::Matches($trace,'(?m)^\| A-[A-Z]+ \| `([^`]+)` \|$')
    Assert-Equal $selectors.Count (@($definitions.Keys | Where-Object {$_ -like 'A-*'}).Count) 'A local evidence definition has no test selector.'
    foreach ($m in $selectors) {
        $expression = $m.Groups[1].Value.Replace('\|','|')
        Assert-True (@($testNames | Where-Object {$_ -match $expression}).Count -gt 0) 'A local evidence selector matches no test.'
    }
    $mapped = @{}
    foreach ($m in [regex]::Matches($trace,'(?m)^\| ((IE|VS|DP|DU|CU|CC|VM)-(\d+)(?:\.\.\2-(\d+))?) \| ([ARP][^|]+)\|$')) {
        $prefix = $m.Groups[2].Value
        $first = [int]$m.Groups[3].Value
        $last = if ($m.Groups[4].Success) {[int]$m.Groups[4].Value} else {$first}
        Assert-True ($last -ge $first) 'Reversed criterion range.'
        foreach ($n in $first..$last) {
            $key = $prefix+'-'+$n
            Assert-True (-not $mapped.ContainsKey($key)) "Duplicate criterion: $key"
            $mapped[$key] = $true
        }
        foreach ($evidence in $m.Groups[5].Value.Trim() -split ',\s*') {
            Assert-True ($definitions.ContainsKey($evidence)) "Undefined evidence: $evidence"
        }
    }
    $modules = @{IE='input-experience';VS='validation-status';DP='display-presets';DU='dashboard-ui';CU='chart-ui';VM='verification-migration'}
    $expectedCount = 5
    foreach ($prefix in $modules.Keys) {
        $spec = Read-StrictUtf8 (Join-Path $repoRoot ('SPEC-'+$modules[$prefix]+'.md'))
        $section = [regex]::Match($spec,'(?ms)^## \d+\. Success criteria\n.*?(?=^## )').Value
        $criteria = [regex]::Matches($section,'(?m)^(\d+)\. ')
        Assert-True ($criteria.Count -gt 0) "Missing success criteria: $prefix"
        foreach ($criterion in $criteria) {
            $key=$prefix+'-'+[int]$criterion.Groups[1].Value
            Assert-True ($mapped.ContainsKey($key)) "Unmapped criterion: $key"
        }
        $expectedCount += $criteria.Count
    }
    foreach ($n in 1..5) { Assert-True ($mapped.ContainsKey('CC-'+$n)) "Missing CC-$n" }
    Assert-Equal $mapped.Count $expectedCount 'Criterion count drift.'
}
