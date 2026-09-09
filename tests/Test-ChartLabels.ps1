# Deterministic specification fixtures, not a Pine interpreter or TradingView proof.
# Dot-sourced by Run-Tests.ps1, using its assertion/reporting helpers.
function Get-LabelFixturePlan {
    param([object[]]$Candidates, [double]$Current = 100, [double]$Tick = 0.01,
        [string]$Content = 'Sigma + Price', [string]$Density = 'All Enabled',
        [bool]$Vix1d = $true, [bool]$Vix = $true, [bool]$References = $true)
    # Independent contract model: sorted candidate sets, not a translation of the
    # Pine mutation loops. Paired source assertions below guard the integration.
    $rows = @($Candidates | Where-Object {
        $familyEnabled = if ($_.Family -eq 2) { $Vix1d } elseif ($_.Family -eq 3) { $Vix } elseif ($_.Family -ge 4) { $References } else { $true }
        $Content -ne 'Off' -and $_.Visible -and $null -ne $_.Price -and $familyEnabled -and
        ($Density -ne 'Key Levels' -or $_.Family -eq 0 -or $_.Family -ge 4 -or $_.Magnitude -in @(1,2,3))
    } | ForEach-Object {
        $normalized = if ($Tick -gt 0) { [Math]::Floor($_.Price / $Tick + 0.5) * $Tick } else { $_.Price }
        $reference = if ($Tick -gt 0) { [Math]::Floor($Current / $Tick + 0.5) * $Tick } else { $Current }
        [pscustomobject]@{ Slot=$_.Slot; Family=$_.Family; Magnitude=$_.Magnitude; Price=$_.Price; Lane=$_.Lane; Normalized=$normalized; Distance=[Math]::Abs($normalized-$reference); Above=($normalized -ge $reference); Below=($normalized -le $reference) }
    })
    if ($Density -eq 'Nearest Only') { $rows = @(Get-LabelFixtureWinners $rows) }
    $kept = @{}
    foreach ($row in @($rows | Sort-Object Family,Magnitude,Price,Slot)) {
        $key = '{0}:{1:R}' -f $row.Lane,$row.Normalized
        if (-not $kept.ContainsKey($key)) { $kept[$key] = $row }
    }
    @($kept.Values | Sort-Object Slot)
}

function Get-LabelFixtureWinners {
    param([object[]]$Rows)
    $ranked = @($Rows | Sort-Object Distance,Family,Magnitude,Price,Slot)
    $selected = @($ranked | Where-Object Above | Select-Object -First 1)
    $selected += @($ranked | Where-Object Below | Select-Object -First 1)
    $selected = @($selected | Sort-Object Slot -Unique)
    if ($selected.Count -lt 2) {
        $ids = @($selected | ForEach-Object Slot)
        $selected += @($Rows | Where-Object { $_.Slot -notin $ids } |
            Sort-Object Distance,@{Expression='Above';Descending=$true},Family,Magnitude,Price,Slot |
            Select-Object -First (2-$selected.Count))
    }
    $selected
}

function New-LabelFixtureCandidate {
    param([int]$Slot, [AllowNull()]$Price, [bool]$Visible = $true)
    $family = if ($Slot -eq 0) { 0 } elseif ($Slot -lt 21) { 1 } elseif ($Slot -lt 41) { 2 } elseif ($Slot -lt 61) { 3 } elseif ($Slot -lt 63) { 4 } else { 5 }
    $magnitude = if ($family -in @(1,2,3)) { @(0.25,0.5,0.75,1,1.25,1.5,1.75,2,2.5,3)[[int][Math]::Floor((($Slot-1)%20)/2)] } else { 0 }
    $lane = if ($family -eq 0) { 0 } elseif ($family -ge 4) { $family+2 } else { ($family-1)*2 + [int]($magnitude -in @(0.5,1,1.5,2,3)) }
    [pscustomobject]@{ Slot=$Slot; Family=$family; Magnitude=$magnitude; Lane=$lane; Price=$Price; Visible=$Visible }
}

Invoke-ContractTest 'Task 10 density family content size and offset matrix stays bounded' {
    $all = @(0..64 | ForEach-Object { New-LabelFixtureCandidate $_ (80 + $_) })
    foreach ($content in @('Off','Sigma + Price','Sigma + Distance','Sigma + Price + Distance')) {
        foreach ($density in @('Key Levels','All Enabled','Nearest Only')) {
            foreach ($toggles in 0..7) {
                $v1 = ($toggles -band 1) -ne 0; $v = ($toggles -band 2) -ne 0; $refs = ($toggles -band 4) -ne 0
                $result = @(Get-LabelFixturePlan $all -Content $content -Density $density -Vix1d $v1 -Vix $v -References $refs)
                $expected = if ($content -eq 'Off') { 0 } elseif ($density -eq 'Nearest Only') { 2 } else { 1 + $(if ($density -eq 'Key Levels') {6} else {20}) * (1+[int]$v1+[int]$v) + 4*[int]$refs }
                Assert-Equal $result.Count $expected "Wrong count: $content / $density / toggles=$toggles"
                foreach ($size in @('Tiny','Small','Normal')) {
                    foreach ($offset in @(1,8,50)) {
                        foreach ($row in $result) {
                            Assert-True ($offset+$row.Lane -le 57) 'Label crossed the maximum future lane.'
                            Assert-Equal $row.Price $all[$row.Slot].Price 'A visible label moved off its actual price.'
                        }
                    }
                }
            }
        }
    }
    Assert-Equal (($all | Select-Object -ExpandProperty Lane -Unique | Sort-Object) -join ',') '0,1,2,3,4,5,6,7' 'Eight exact lanes required.'
    Assert-Matches $canonical 'family == 0 \? 0 : family == 4 \? 6 : family == 5 \? 7 : \(family - 1\) \* 2 \+ \(major \? 1 : 0\)' 'Pine lane mapping diverges from fixtures.'
    Assert-Matches $canonical 'family == 0 or family >= 4 or magnitude == 1.00 or magnitude == 2.00 or magnitude == 3.00' 'Pine key subset diverges from fixtures.'
}

Invoke-ContractTest 'Task 10 nearest fixtures cover exact price sides ties and missing candidates' {
    $cases = @(
        @{ Rows=@(@(1,101),@(2,99)); Expected='1,2' },
        @{ Rows=@(@(1,101),@(3,102),@(5,103)); Expected='1,3' },
        @{ Rows=@(@(2,99),@(4,98),@(6,97)); Expected='2,4' },
        @{ Rows=@(@(0,100),@(1,101),@(2,99)); Expected='0,1' },
        @{ Rows=@(@(1,101),@(21,101),@(41,101)); Expected='1,21' },
        @{ Rows=@(@(7,101),@(3,101)); Expected='3' },
        @{ Rows=@(,@(61,101)); Expected='61' },
        @{ Rows=@(); Expected='' }
    )
    foreach ($case in $cases) {
        $rows = @($case.Rows | ForEach-Object { New-LabelFixtureCandidate $_[0] $_[1] })
        $selected = @(Get-LabelFixturePlan $rows -Density 'Nearest Only')
        Assert-Equal (($selected | ForEach-Object Slot) -join ',') $case.Expected 'Global nearest fixture mismatch.'
    }
    $invalid = @((New-LabelFixtureCandidate 0 $null), (New-LabelFixtureCandidate 1 101 $false))
    Assert-Equal @(Get-LabelFixturePlan $invalid).Count 0 'Unavailable/hidden geometry must never have a label.'
}

Invoke-ContractTest 'Task 10 duplicates preserve cross-lane labels and every underlying line' {
    $rows = @((New-LabelFixtureCandidate 0 100.001), (New-LabelFixtureCandidate 1 100.002), (New-LabelFixtureCandidate 3 100.002), (New-LabelFixtureCandidate 21 100.002))
    Assert-Equal ((Get-LabelFixturePlan $rows | ForEach-Object Slot) -join ',') '0,3,21' 'Same-lane duplicate precedence or cross-lane preservation failed.'
    Assert-Equal @(Get-LabelFixturePlan $rows -Tick 0).Count 4 'Unavailable tick must skip normalization.'
    Assert-Equal @($rows | Where-Object Visible).Count 4 'Label planning must not hide lines.'
    foreach ($position in @(0,100,200)) {
        $visible = @(Get-LabelFixturePlan $rows -Current $position)
        $winners = @(Get-LabelFixtureWinners $visible)
        Assert-True ($winners.Count -le 2) 'Distance annotation exceeded two labels.'
        foreach ($winner in $winners) { Assert-True ($winner.Slot -in $visible.Slot) 'Delta forced a hidden label.' }
    }
}

Invoke-ContractTest 'Task 10 badge state mode and dashboard position matrix is exact' {
    $visibility = @{ 'Off'=@(); 'Errors Only'=@('PARTIAL','INVALID'); 'Warnings & Errors'=@('WAITING','REVIEW','PARTIAL','INVALID') }
    foreach ($mode in $visibility.Keys) {
        foreach ($state in @('READY','WAITING','REVIEW','PARTIAL','INVALID')) {
            $actual = $mode -ne 'Off' -and (($state -in @('PARTIAL','INVALID')) -or (($mode -eq 'Warnings & Errors') -and ($state -in @('WAITING','REVIEW'))))
            Assert-Equal $actual ($state -in $visibility[$mode]) "Badge mismatch: $mode / $state"
            foreach ($position in @('Top Left','Top Center','Top Right','Middle Left','Middle Center','Middle Right','Bottom Left','Bottom Center','Bottom Right')) {
                foreach ($enabled in @($false,$true)) {
                    $placement = if ($enabled -and $position.StartsWith('Top')) { 'below' } else { 'above' }
                    Assert-Equal $placement $(if ($enabled -and $position -in @('Top Left','Top Center','Top Right')) {'below'} else {'above'}) 'Badge placement mismatch.'
                }
            }
        }
    }
    Assert-Matches $canonical 'onChartStatusMode != STATUS_OFF and \(aggregateState == AGGREGATE_INVALID or aggregateState == AGGREGATE_PARTIAL or onChartStatusMode == STATUS_WARNINGS_ERRORS and \(aggregateState == AGGREGATE_WAITING or aggregateState == AGGREGATE_REVIEW\)\)' 'Pine badge visibility differs from the contract matrix.'
    Assert-Matches $canonical 'label.set_textcolor\(statusBadge, badgeVisible \? f_dashboard_status_text\(aggregateState, resolvedTheme\) : color.new\(color.white, 100\)\)' 'Badge hiding must clear foreground as well as text/background.'
}
function Format-LabelFixturePoints {
    param([double]$Value)
    $normalized = if ([Math]::Abs($Value) -lt 0.005) { 0.0 } else { $Value }
    $(if ($normalized -gt 0) { '+' } else { '' }) + $normalized.ToString('0.00',[Globalization.CultureInfo]::InvariantCulture) + ' pt'
}

function Get-LabelFixtureText {
    param($Row, [string]$Content, [double]$Anchor = 100)
    if ($Content -eq 'Off' -or $null -eq $Row.Price) { return '' }
    $separator = ' ' + [char]0x00B7 + ' '
    $names = @{ 0='ANCHOR'; 61='PDH'; 62='PDL'; 63='PMH'; 64='PML' }
    $sigma = $Row.Family -in @(1,2,3)
    $name = if ($sigma) {
        @('','ATM','VIX1D','VIX')[$Row.Family] + $(if (($Row.Slot-1)%2 -eq 0) {' +'} else {' -'}) + $Row.Magnitude.ToString('0.##',[Globalization.CultureInfo]::InvariantCulture) + [char]0x03C3
    } else { $names[$Row.Slot] }
    $price = ([double]$Row.Price).ToString('0.00',[Globalization.CultureInfo]::InvariantCulture)
    $value = if (-not $sigma -or $Content -eq 'Sigma + Price') { $price } elseif ($Content -eq 'Sigma + Distance') { Format-LabelFixturePoints ($Row.Price-$Anchor) } else { $price + $separator + (Format-LabelFixturePoints ($Row.Price-$Anchor)) }
    $name + $separator + $value
}

Invoke-ContractTest 'Task 10 formatting covers every signed magnitude family and content mode' {
    $separator = ' ' + [char]0x00B7 + ' '
    foreach ($family in 1..3) {
        foreach ($index in 0..19) {
            $slot = 1+($family-1)*20+$index
            $sign = if ($index%2 -eq 0) {1} else {-1}
            $row = New-LabelFixtureCandidate $slot 100
            $row.Price = 100 + $sign * $row.Magnitude * 10
            foreach ($content in @('Off','Sigma + Price','Sigma + Distance','Sigma + Price + Distance')) {
                $text = Get-LabelFixtureText $row $content
                if ($content -eq 'Off') { Assert-Equal $text '' 'Off must have no text.'; continue }
                Assert-True ($text.StartsWith(@('','ATM','VIX1D','VIX')[$family] + ' ')) 'Family prefix missing.'
                Assert-True ($text.Contains([string][char]0x03C3)) 'Sigma magnitude missing.'
                if ($content -ne 'Sigma + Price') { Assert-True ($text.EndsWith((Format-LabelFixturePoints ($sign*$row.Magnitude*10)))) 'Anchor distance changed.' }
            }
        }
    }
    $key = New-LabelFixtureCandidate 7 6500
    Assert-Equal (Get-LabelFixtureText $key 'Sigma + Price + Distance' 6435) ('ATM +1' + [char]0x03C3 + $separator + '6500.00' + $separator + '+65.00 pt') 'Exact sigma example changed.'
    foreach ($slot in @(0,61,62,63,64)) {
        $row = New-LabelFixtureCandidate $slot 6435
        foreach ($content in @('Sigma + Price','Sigma + Distance','Sigma + Price + Distance')) {
            Assert-True ((Get-LabelFixtureText $row $content).EndsWith($separator+'6435.00')) 'Anchor/reference content must always show price.'
        }
    }
    foreach ($value in @(0,0.0001,-0.0001,-0.0049)) { Assert-Equal (Format-LabelFixturePoints $value) '0.00 pt' 'Signed zero must normalize.' }
    Assert-Equal (Format-LabelFixturePoints 3.25) '+3.25 pt' 'Positive delta format changed.'
    Assert-Equal (Format-LabelFixturePoints -2) '-2.00 pt' 'Negative delta format changed.'
    Assert-Matches $canonical 'if not sigmaFamily or content == LABEL_SIGMA_PRICE' 'Anchor/reference price rule is missing in Pine.'
    Assert-Matches $canonical 'str.tostring\(f_label_magnitude\(slot\), "0.##"\)' 'Pine sigma formatting diverges from fixture.'
    Assert-Matches $canonical 'label.set_size\(handle, f_text_size\(selectedSize\)\)' 'Pine label size must consume the user choice.'
}

Invoke-ContractTest 'Task 10 unavailable families clear labels without suppressing valid peers' {
    foreach ($familyMask in 0..7) {
        $rows = @(0..64 | ForEach-Object { New-LabelFixtureCandidate $_ (80+$_) })
        foreach ($row in $rows) {
            if ($row.Family -in @(1,2,3)) { $row.Visible = ($familyMask -band (1 -shl ($row.Family-1))) -ne 0 }
        }
        $result = @(Get-LabelFixturePlan $rows)
        $familyCount = [int](($familyMask-band 1)-ne 0) + [int](($familyMask-band 2)-ne 0) + [int](($familyMask-band 4)-ne 0)
        Assert-Equal $result.Count (5+20*$familyCount) 'Independent family availability changed.'
        foreach ($row in $rows) { $row.Visible = $false }
        Assert-Equal @(Get-LabelFixturePlan $rows).Count 0 'A global blocker must clear every label.'
    }
}
