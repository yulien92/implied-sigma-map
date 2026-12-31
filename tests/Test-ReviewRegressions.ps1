# These fixtures evaluate the actual bounded Boolean guards/copy in the source.
# They do not compile or execute Pine, or establish chart/runtime acceptance.
function Invoke-PineBooleanFixture {
    param([string]$Expression, [hashtable]$Bindings = @{})
    Assert-NotMatches $Expression '[^a-zA-Z0-9_() \t]' 'The Boolean fixture supports only identifiers, na(), and Boolean operators.'
    $expressionWithMissing = [regex]::Replace($Expression, '\bna\((\w+)\)', 'missing_$1')
    $translated = [regex]::Replace($expressionWithMissing, '\b[a-zA-Z_]\w*\b', {
        param($match)
        $name = $match.Value
        switch ($name) {
            'and' { return '-and' }
            'or' { return '-or' }
            'not' { return '-not' }
            'true' { return '$true' }
            'false' { return '$false' }
            default {
                Assert-True ($Bindings.ContainsKey($name)) "Missing Boolean fixture binding: $name"
                if ([bool]$Bindings[$name]) { return '$true' }
                return '$false'
            }
        }
    })
    return [bool](& ([scriptblock]::Create($translated)))
}

Invoke-ContractTest 'Review regression initial CBOE waits preserve independent blockers' {
    $cases = @(
        @{ Name='Initial close pending, live or confirmed fallback available'; Rth=$true; Config=$true; Latest=$true; Final=$false; Enabled=$true; Expected='WAITING' },
        @{ Name='Invalid source timeframe, final alignment, or chart'; Rth=$true; Config=$false; Latest=$true; Final=$false; Enabled=$true; Expected='BLOCKED' },
        @{ Name='No valid live or confirmed source observation'; Rth=$true; Config=$true; Latest=$false; Final=$false; Enabled=$true; Expected='BLOCKED' },
        @{ Name='Invalid Manual Anchor or unsupported automatic context'; Rth=$false; Config=$true; Latest=$true; Final=$false; Enabled=$true; Expected='BLOCKED' },
        @{ Name='Confirmed Anchor, existing final wait'; Rth=$false; Config=$true; Latest=$true; Final=$true; Enabled=$true; Expected='WAITING' },
        @{ Name='Disabled component'; Rth=$true; Config=$true; Latest=$true; Final=$false; Enabled=$false; Expected='DISABLED' }
    )
    foreach ($family in @('Vix', 'Vix1d')) {
        $variable = $family.ToLowerInvariant() + 'ComponentWaiting'
        $match = [regex]::Match($canonical, '(?m)^bool ' + $variable + ' = ([^\n]+)$')
        Assert-True $match.Success "Missing $variable source guard."
        foreach ($case in $cases) {
            $bindings = @{ waitingForRthClose=$case.Rth; activeCboeConfigurationUsable=$case.Config }
            $bindings['display'+$family+'Map'] = $case.Enabled
            $bindings['latest'+$family+'DataValid'] = $case.Latest
            $bindings['waitingFor'+$family+'Final'] = $case.Final
            # Next Session has no selected final yet, even when live data exists.
            $bindings[$family.ToLowerInvariant()+'DataValid'] = $false
            $waiting = Invoke-PineBooleanFixture $match.Groups[1].Value $bindings
            $state = Resolve-ComponentAvailability -Enabled $case.Enabled -Valid $false -Waiting $waiting
            Assert-Equal $state $case.Expected "$family / $($case.Name)"
        }
    }
}

Invoke-ContractTest 'Review regression comparison rows require acceptable source truth' {
    $sourceLines = @($canonical -split '\n')
    foreach ($field in @('ATM / VIX1D', 'ATM / VIX', 'VIX1D / VIX')) {
        $rowIndices = @(0..($sourceLines.Count-1) | Where-Object {
            $sourceLines[$_].Contains('f_dashboard_fact_add(') -and $sourceLines[$_].Contains('"'+$field+'"')
        })
        Assert-Equal $rowIndices.Count 1 "Expected one comparison row for $field."
        $rowIndex = $rowIndices[0]
        $guardIndent = [regex]::Match($sourceLines[$rowIndex], '^ *').Length - 4
        $guard = $null
        for ($index=$rowIndex-1; $index -ge 0; $index--) {
            $guardMatch = [regex]::Match($sourceLines[$index], '^ {'+$guardIndent+'}if (.+)$')
            if ($guardMatch.Success) { $guard=$guardMatch.Groups[1].Value; break }
        }
        Assert-True ($null -ne $guard) "Missing comparison guard for $field."
        foreach ($acceptable in @($false,$true)) {
            foreach ($missing in @($false,$true)) {
                $bindings = @{
                    comparisonAcceptable=$acceptable; displayVixMap=$true; displayVix1dMap=$true
                    missing_atmVixRatio=$missing; missing_atmVix1dRatio=$missing; missing_vix1dVixRatio=$missing
                }
                $visible = Invoke-PineBooleanFixture $guard $bindings
                Assert-Equal $visible ($acceptable -and -not $missing) "Unsafe comparison row: $field / acceptable=$acceptable / missing=$missing"
            }
        }
    }
}

Invoke-ContractTest 'Review regression Custom validation owns threshold diagnostics' {
    $owner = [regex]::Match($canonical, '(?m)^f_dashboard_diagnostic_validation_owned\([^\n]+\) =>\n    ([^\n]+)')
    Assert-True $owner.Success 'The rendered diagnostic ownership resolver is missing.'
    $code = 'DIAG_CONTEXT_THRESHOLDS_INVALID'
    $expression = [regex]::Replace($owner.Groups[1].Value, 'diagnosticCode == (DIAG_\w+)', {
        param($match)
        if ($match.Groups[1].Value -eq $code) { return 'true' }
        return 'false'
    })
    $validationOwned = Invoke-PineBooleanFixture $expression
    Assert-True $validationOwned 'Invalid thresholds belong to Custom Validation, not technical Diagnostics.'
    Assert-Matches $canonical 'bool primaryValidationOwned = f_dashboard_diagnostic_validation_owned\(primaryCodeValue\)' 'The primary row must consume the shared ownership resolver.'
    Assert-Matches $canonical 'f_dashboard_diagnostic_validation_owned\(diagnosticCode\) \? DASH_SECTION_DIAGNOSTIC_VALIDATION : DASH_SECTION_DIAGNOSTIC_TECHNICAL' 'Residual diagnostics must share the same ownership.'
}

Invoke-ContractTest 'Review regression badge actions are concise complete and centrally consumed' {
    $block = [regex]::Match($canonical, '(?m)^f_diagnostic_badge_action\([^\n]+\) =>\n(?:[ \t]+[^\n]*\n|\n)*').Value
    Assert-True ($block.Length -gt 0) 'Missing centralized concise badge action resolver.'
    $actions = @{}
    foreach ($match in [regex]::Matches($block, '(?m)^\s+(DIAG_\w+) => "([^"]+)"$')) {
        Assert-True (-not $actions.ContainsKey($match.Groups[1].Value)) 'Duplicate badge action code.'
        $actions[$match.Groups[1].Value] = $match.Groups[2].Value
    }
    $codes = @([regex]::Matches($canonical, '(?m)^const string (DIAG_\w+) = ') | ForEach-Object { $_.Groups[1].Value })
    Assert-Equal $actions.Count $codes.Count 'Every diagnostic must have concise badge copy.'
    foreach ($code in $codes) {
        Assert-True ($actions.ContainsKey($code)) "Missing badge action: $code"
        Assert-True ($actions[$code].Length -ge 10 -and $actions[$code].Length -le 80) "Badge action is incomplete or overly long: $code"
    }
    Assert-Equal $actions.DIAG_WAIT_RTH_CLOSE 'Wait for confirmed RTH close' 'An RTH wait must explain what event is pending.'
    Assert-Equal $actions.DIAG_CAPTURE_TIME_MISSING 'Add IV Capture Time' 'A missing capture time must name the input.'
    Assert-Equal $actions.DIAG_ATM_IV_INVALID 'Check Call and Put IV inputs' 'Invalid IV must name both legs.'
    Assert-Equal $actions.DIAG_STRIKE_DISTANCE_EXCEEDED 'Verify ATM Strike against its selected reference' 'Strike guidance must support both capture-price and Anchor references.'
    Assert-Matches $canonical 'string badgeAction = f_diagnostic_badge_action\(primaryDiagnosticCode\)' 'The rendered badge must consume the concise action resolver.'
    $partialAction = 'badgeAction := badgeComponents + " ' + [char]0x00B7 + ' " + badgeAction'
    Assert-Matches $canonical ([regex]::Escape($partialAction)) 'PARTIAL must preserve the full action and component availability.'
}

Invoke-ContractTest 'Review regression retired helpers have no disconnected replacements' {
    $code = [regex]::Replace($canonical, '"(?:\\.|[^"\\])*"|//[^\n]*', ' ')
    foreach ($definition in [regex]::Matches($canonical, '(?m)^(f_\w+)\([^\n]+\) =>\n(?:[ \t]+[^\n]*\n|\n)*')) {
        $name = $definition.Groups[1].Value
        $outside = $canonical.Remove($definition.Index, $definition.Length)
        $outside = [regex]::Replace($outside, '"(?:\\.|[^"\\])*"|//[^\n]*', ' ')
        Assert-Matches $outside ('\b'+[regex]::Escape($name)+'\(') "Helper has no caller: $name"
    }
    Assert-NotMatches $code '\b(?:f_dashboard_field_policy|FIELD_POLICY_\w+|DASH_FIELD_\w+|f_sigma_role|f_zone_role)\b' 'Retired policy/style abstractions must not remain in the runtime source.'
}
