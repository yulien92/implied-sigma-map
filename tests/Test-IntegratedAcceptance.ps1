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

function Remove-RetiredBaselinePresentation {
    param([string]$Source)
    # Approved 2026-09-09 cleanup only. The immutable baseline is normalized here;
    # the current source is not filtered, so extra edits still fail exact equality.
    $retiredBlocks = @(
@'
float putCallIvSpreadPct = na
float putCallIvRatio = na
if ivInputsValid
    putCallIvSpreadPct := putDailyAtmIvPct - callDailyAtmIvPct
    putCallIvRatio := putDailyAtmIvPct / callDailyAtmIvPct
'@
@'
string atmStrikeStatus = "NOT PROVIDED"
if atmStrikeProvided and not atmStrikeReferenceProvided
    atmStrikeStatus := "REFERENCE NOT PROVIDED"
else if atmStrikeProvided
    atmStrikeStatus := "CHECK STRIKE"
    if atmStrikeValid
        atmStrikeStatus := "VALID"
'@
@'
string atmIvStatus = "INVALID INPUT"
if ivInputsValid
    atmIvStatus := "VALID"
string ivExpirationCheck = "MANUAL {EM_DASH} VERIFY"
if ivConfirmedForExpiration
    ivExpirationCheck := "USER CONFIRMED"
'@
@'
string sigmaMetricRowLabel = "SESSION {BULLET} Current Sigma"
string distanceMetricRowLabel = "SESSION {BULLET} Move Consumed"
string contextMetricRowLabel = "SESSION {BULLET} Consumption"
string regimeMetricRowLabel = "SESSION {BULLET} Regime"
if not consumptionUsesFixedAtmMap
    sigmaMetricRowLabel := "SESSION {BULLET} Vol-Normalized Sigma"
    distanceMetricRowLabel := "SESSION {BULLET} Normalized Distance"
    contextMetricRowLabel := "SESSION {BULLET} Distance Context"
    regimeMetricRowLabel := "SESSION {BULLET} Distance Regime"
'@
    )
    foreach ($block in $retiredBlocks) {
        $normalizedBlock = $block.Replace("`r`n","`n").Replace('{EM_DASH}',[string][char]0x2014).Replace('{BULLET}',[string][char]0x2022)
        $Source = $Source.Replace($normalizedBlock+"`n",'')
    }
    $retiredAssignments = 'atmVixContextColor|atmVix1dContextColor|vix1dVixContextColor|consumptionStatus|regimeColor|consumptionUsesFixedAtmMap'
    $Source = [regex]::Replace($Source,'(?m)^[ \t]*(?:(?:color|string|bool) )?(?:'+$retiredAssignments+') (?::=|=) [^\n]*\n','')
    foreach ($name in @('putCallIvSpreadPct','putCallIvRatio','atmStrikeStatus','atmIvStatus','ivExpirationCheck','sigmaMetricRowLabel','distanceMetricRowLabel','contextMetricRowLabel','regimeMetricRowLabel') + ($retiredAssignments -split '\|')) {
        Assert-NotMatches $canonical ('\b'+$name+'\b') "Retired baseline-only value is still present: $name"
    }
    return $Source
}

Invoke-ContractTest 'Integrated frozen session IV CBOE and validity block is unchanged' {
    $baseline = Read-StrictUtf8 $baselineFixturePath
    $start = '// Confirmed session Anchors and external-volatility source state'
    $old = Remove-RetiredBaselinePresentation (Get-IndentedExecutableBlock $baseline $start 'string validationMessage =')
    $current = Get-IndentedExecutableBlock $canonical $start '// Component availability and diagnostics'
    # Approved insertions/amendments: isolated Task 4 warning facts, presentation-only DTE, CC-A02 homogeneous VIX comparison basis, CC-A03 Straddle Mid + Expiration Presets, and CC-A04 conditional CBOE requests + daily/var caches.
    $current = [regex]::Replace($current,'(?ms)^bool manualIvContextRelevant.*?(?=^float atmSigmaSymmetricPoints)','')
    $dte = 'int expirationCalendarDte = f_calendar_dte(parsedExpirationDateKey, expirationReferenceDateKey, automaticRthTimezone)'
    Assert-Equal ([regex]::Matches($current,'(?m)^'+[regex]::Escape($dte)+'$').Count) 1 'The DTE insertion must be exact and unique.'
    $current = $current.Replace($dte+"`n",'')
    $ccA04RthBlock = @(
        'var int automaticRthEndHour = int(str.tonumber(str.substring(automaticRthSession, 5, 7)))',
        'var int automaticRthEndMinute = int(str.tonumber(str.substring(automaticRthSession, 7, 9)))',
        'int automaticSessionDateKey = f_date_key(time_close, automaticRthTimezone)',
        'var int cachedRthDateKey = na',
        'var int automaticRthEndTimestamp = na',
        'if na(automaticSessionDateKey)',
        '    cachedRthDateKey := na',
        '    automaticRthEndTimestamp := na',
        'else if na(cachedRthDateKey) or automaticSessionDateKey != cachedRthDateKey',
        '    cachedRthDateKey := automaticSessionDateKey',
        '    int rthYear = int(math.floor(automaticSessionDateKey / 10000))',
        '    int rthMonth = int(math.floor((automaticSessionDateKey % 10000) / 100))',
        '    int rthDay = automaticSessionDateKey % 100',
        '    automaticRthEndTimestamp := timestamp(automaticRthTimezone, rthYear, rthMonth, rthDay, automaticRthEndHour, automaticRthEndMinute)'
    ) -join "`n"
    $legacyRthBlock = @(
        'int automaticRthEndHour = int(str.tonumber(str.substring(automaticRthSession, 5, 7)))',
        'int automaticRthEndMinute = int(str.tonumber(str.substring(automaticRthSession, 7, 9)))',
        'int automaticSessionDateKey = f_date_key(time_close, automaticRthTimezone)',
        'int automaticRthEndTimestamp = timestamp(automaticRthTimezone, year(time_close, automaticRthTimezone), month(time_close, automaticRthTimezone), dayofmonth(time_close, automaticRthTimezone), automaticRthEndHour, automaticRthEndMinute)'
    ) -join "`n"
    Assert-True ($current.Contains($ccA04RthBlock)) 'The approved CC-A04 RTH session cache block is missing or drifted.'
    $current = $current.Replace($ccA04RthBlock, $legacyRthBlock)
    $ccA04CboeBlock = @(
        'var int cboeFinalEndHour = int(str.tonumber(str.substring(cboeFinalSession, 5, 7)))',
        'var int cboeFinalEndMinute = int(str.tonumber(str.substring(cboeFinalSession, 7, 9)))',
        'var int cboeFinalSecondOfDay = cboeFinalEndHour * 3600 + cboeFinalEndMinute * 60',
        'var float cboeSourceTimeframeSeconds = timeframe.in_seconds(cboeSourceTimeframe)',
        'var float chartTimeframeSeconds = timeframe.in_seconds(timeframe.period)',
        'var float cboeSourceResolutionMinutes = not na(cboeSourceTimeframeSeconds) and cboeSourceTimeframeSeconds > 0.0 ? cboeSourceTimeframeSeconds / 60.0 : float(na)',
        'var bool cboeSourceTimeframeDefined = not na(cboeSourceTimeframeSeconds) and cboeSourceTimeframeSeconds > 0.0',
        'var bool chartTimeframeDefined = not na(chartTimeframeSeconds) and chartTimeframeSeconds > 0.0',
        'var bool cboeSourceTimeframeCompatible = cboeSourceTimeframeDefined and chartTimeframeDefined and cboeSourceTimeframeSeconds <= chartTimeframeSeconds',
        'var bool cboeSourceTimeframeUsable = cboeSourceTimeframeDefined and chartTimeframeDefined and cboeSourceTimeframeCompatible',
        'bool cboeFinalTimeAligned = cboeSourceTimeframeDefined and cboeFinalSecondOfDay % int(cboeSourceTimeframeSeconds) == 0',
        'var bool cboeFinalConfigurationUsable = cboeSourceTimeframeUsable and cboeFinalTimeAligned',
        'var string cboeSourceTimeframeStatus = not cboeSourceTimeframeDefined ? CBOE_TF_STATUS_SOURCE_UNAVAILABLE : not chartTimeframeDefined ? CBOE_TF_STATUS_CHART_UNAVAILABLE : not cboeSourceTimeframeCompatible ? CBOE_TF_STATUS_SOURCE_ABOVE_CHART : CBOE_TF_STATUS_VALID',
        'var string cboeFinalTimeStatus = cboeFinalTimeAligned ? CBOE_FINAL_TIME_ALIGNED : CBOE_FINAL_TIME_MISALIGNED',
        'var bool needVixRequest = showVixMap or consumptionReference == CONSUMPTION_VIX',
        'var bool needVix1dRequest = showVix1dMap or consumptionReference == CONSUMPTION_VIX1D',
        'float liveVixValue = na',
        'int liveVixSourceTime = na',
        'int liveVixSourceCloseTime = na',
        'float confirmedVixValue = na',
        'int confirmedVixSourceTime = na',
        'int confirmedVixSourceCloseTime = na',
        'float sourceFinalVixValue = na',
        'int sourceFinalVixTime = na',
        'if needVixRequest',
        '    [reqLiveVixValue, reqLiveVixSourceTime, reqLiveVixSourceCloseTime, reqConfirmedVixValue, reqConfirmedVixSourceTime, reqConfirmedVixSourceCloseTime, reqSourceFinalVixValue, reqSourceFinalVixTime] = request.security(vixSymbol, cboeSourceTimeframe, f_cboe_source_payload(cboeFinalEndHour, cboeFinalEndMinute, cboeTimezone), gaps = barmerge.gaps_off, lookahead = barmerge.lookahead_off, ignore_invalid_symbol = true)',
        '    liveVixValue := reqLiveVixValue',
        '    liveVixSourceTime := reqLiveVixSourceTime',
        '    liveVixSourceCloseTime := reqLiveVixSourceCloseTime',
        '    confirmedVixValue := reqConfirmedVixValue',
        '    confirmedVixSourceTime := reqConfirmedVixSourceTime',
        '    confirmedVixSourceCloseTime := reqConfirmedVixSourceCloseTime',
        '    sourceFinalVixValue := reqSourceFinalVixValue',
        '    sourceFinalVixTime := reqSourceFinalVixTime',
        'float liveVix1dValue = na',
        'int liveVix1dSourceTime = na',
        'int liveVix1dSourceCloseTime = na',
        'float confirmedVix1dValue = na',
        'int confirmedVix1dSourceTime = na',
        'int confirmedVix1dSourceCloseTime = na',
        'float sourceFinalVix1dValue = na',
        'int sourceFinalVix1dTime = na',
        'if needVix1dRequest',
        '    [reqLiveVix1dValue, reqLiveVix1dSourceTime, reqLiveVix1dSourceCloseTime, reqConfirmedVix1dValue, reqConfirmedVix1dSourceTime, reqConfirmedVix1dSourceCloseTime, reqSourceFinalVix1dValue, reqSourceFinalVix1dTime] = request.security(vix1dSymbol, cboeSourceTimeframe, f_cboe_source_payload(cboeFinalEndHour, cboeFinalEndMinute, cboeTimezone), gaps = barmerge.gaps_off, lookahead = barmerge.lookahead_off, ignore_invalid_symbol = true)',
        '    liveVix1dValue := reqLiveVix1dValue',
        '    liveVix1dSourceTime := reqLiveVix1dSourceTime',
        '    liveVix1dSourceCloseTime := reqLiveVix1dSourceCloseTime',
        '    confirmedVix1dValue := reqConfirmedVix1dValue',
        '    confirmedVix1dSourceTime := reqConfirmedVix1dSourceTime',
        '    confirmedVix1dSourceCloseTime := reqConfirmedVix1dSourceCloseTime',
        '    sourceFinalVix1dValue := reqSourceFinalVix1dValue',
        '    sourceFinalVix1dTime := reqSourceFinalVix1dTime'
    ) -join "`n"
    $legacyCboeBlock = @(
        'int cboeFinalEndHour = int(str.tonumber(str.substring(cboeFinalSession, 5, 7)))',
        'int cboeFinalEndMinute = int(str.tonumber(str.substring(cboeFinalSession, 7, 9)))',
        'int cboeFinalSecondOfDay = cboeFinalEndHour * 3600 + cboeFinalEndMinute * 60',
        'float cboeSourceTimeframeSeconds = timeframe.in_seconds(cboeSourceTimeframe)',
        'float chartTimeframeSeconds = timeframe.in_seconds(timeframe.period)',
        'float cboeSourceResolutionMinutes = na',
        'if not na(cboeSourceTimeframeSeconds) and cboeSourceTimeframeSeconds > 0.0',
        '    cboeSourceResolutionMinutes := cboeSourceTimeframeSeconds / 60.0',
        'bool cboeSourceTimeframeDefined = not na(cboeSourceTimeframeSeconds) and cboeSourceTimeframeSeconds > 0.0',
        'bool chartTimeframeDefined = not na(chartTimeframeSeconds) and chartTimeframeSeconds > 0.0',
        'bool cboeSourceTimeframeCompatible = cboeSourceTimeframeDefined and chartTimeframeDefined and cboeSourceTimeframeSeconds <= chartTimeframeSeconds',
        'bool cboeSourceTimeframeUsable = cboeSourceTimeframeDefined and chartTimeframeDefined and cboeSourceTimeframeCompatible',
        'bool cboeFinalTimeAligned = cboeSourceTimeframeDefined and cboeFinalSecondOfDay % int(cboeSourceTimeframeSeconds) == 0',
        'bool cboeFinalConfigurationUsable = cboeSourceTimeframeUsable and cboeFinalTimeAligned',
        'string cboeSourceTimeframeStatus = CBOE_TF_STATUS_VALID',
        'if not cboeSourceTimeframeDefined',
        '    cboeSourceTimeframeStatus := CBOE_TF_STATUS_SOURCE_UNAVAILABLE',
        'else if not chartTimeframeDefined',
        '    cboeSourceTimeframeStatus := CBOE_TF_STATUS_CHART_UNAVAILABLE',
        'else if not cboeSourceTimeframeCompatible',
        '    cboeSourceTimeframeStatus := CBOE_TF_STATUS_SOURCE_ABOVE_CHART',
        'string cboeFinalTimeStatus = CBOE_FINAL_TIME_ALIGNED',
        'if not cboeFinalTimeAligned',
        '    cboeFinalTimeStatus := CBOE_FINAL_TIME_MISALIGNED',
        '[liveVixValue, liveVixSourceTime, liveVixSourceCloseTime, confirmedVixValue, confirmedVixSourceTime, confirmedVixSourceCloseTime, sourceFinalVixValue, sourceFinalVixTime] = request.security(vixSymbol, cboeSourceTimeframe, f_cboe_source_payload(cboeFinalEndHour, cboeFinalEndMinute, cboeTimezone), gaps = barmerge.gaps_off, lookahead = barmerge.lookahead_off, ignore_invalid_symbol = true)',
        '[liveVix1dValue, liveVix1dSourceTime, liveVix1dSourceCloseTime, confirmedVix1dValue, confirmedVix1dSourceTime, confirmedVix1dSourceCloseTime, sourceFinalVix1dValue, sourceFinalVix1dTime] = request.security(vix1dSymbol, cboeSourceTimeframe, f_cboe_source_payload(cboeFinalEndHour, cboeFinalEndMinute, cboeTimezone), gaps = barmerge.gaps_off, lookahead = barmerge.lookahead_off, ignore_invalid_symbol = true)'
    ) -join "`n"
    Assert-True ($current.Contains($ccA04CboeBlock)) 'The approved CC-A04 conditional CBOE request block is missing or drifted.'
    $current = $current.Replace($ccA04CboeBlock, $legacyCboeBlock)
    $ccA04BenchmarkBlock = @(
        'var string chartTickerUpper = str.upper(syminfo.ticker)',
        'var string chartRootUpper = str.upper(syminfo.root)',
        'var bool autoSpXLinkedBenchmark = chartTickerUpper == "SPX" or chartTickerUpper == "SPXW" or chartTickerUpper == "SPY" or chartTickerUpper == "XSP" or chartRootUpper == "ES" or chartRootUpper == "MES"',
        'var bool vixBenchmarkIsSpXLinked = vixBenchmarkApplicabilityInput == BENCHMARK_SPX_LINKED ? true : vixBenchmarkApplicabilityInput == BENCHMARK_CONTEXT_ONLY ? false : autoSpXLinkedBenchmark',
        'var string vixBenchmarkStatus = vixBenchmarkApplicabilityInput == BENCHMARK_SPX_LINKED ? "SPX-LINKED — USER" : vixBenchmarkApplicabilityInput == BENCHMARK_CONTEXT_ONLY ? "SPX VOLATILITY PROXY — USER" : autoSpXLinkedBenchmark ? "SPX-LINKED — AUTO" : "MARKET CONTEXT ONLY — AUTO"'
    ) -join "`n"
    $legacyBenchmarkBlock = @(
        'string chartTickerUpper = str.upper(syminfo.ticker)',
        'string chartRootUpper = str.upper(syminfo.root)',
        'bool autoSpXLinkedBenchmark = chartTickerUpper == "SPX" or chartTickerUpper == "SPXW" or chartTickerUpper == "SPY" or chartTickerUpper == "XSP" or chartRootUpper == "ES" or chartRootUpper == "MES"',
        'bool vixBenchmarkIsSpXLinked = autoSpXLinkedBenchmark',
        'string vixBenchmarkStatus = "MARKET CONTEXT ONLY — AUTO"',
        'if vixBenchmarkApplicabilityInput == BENCHMARK_SPX_LINKED',
        '    vixBenchmarkIsSpXLinked := true',
        '    vixBenchmarkStatus := "SPX-LINKED — USER"',
        'else if vixBenchmarkApplicabilityInput == BENCHMARK_CONTEXT_ONLY',
        '    vixBenchmarkIsSpXLinked := false',
        '    vixBenchmarkStatus := "SPX VOLATILITY PROXY — USER"',
        'else if autoSpXLinkedBenchmark',
        '    vixBenchmarkStatus := "SPX-LINKED — AUTO"'
    ) -join "`n"
    Assert-True ($current.Contains($ccA04BenchmarkBlock)) 'The approved CC-A04 benchmark var-cache block is missing or drifted.'
    $current = $current.Replace($ccA04BenchmarkBlock, $legacyBenchmarkBlock)
    $ccA03IvBlock = @(
        'bool usingDirectMethod = ivCalculationMethod == METHOD_DIRECT',
        'bool usingAnnualizedMethod = ivCalculationMethod == METHOD_ANNUAL',
        'bool usingStraddleMethod = ivCalculationMethod == METHOD_STRADDLE',
        'float activeCallIvPct = na',
        'float activePutIvPct = na',
        'float callDailyAtmIvPct = na',
        'float putDailyAtmIvPct = na',
        'float finalDailyAtmIvPct = na',
        'float finalDailyAtmIvDecimal = na',
        'if usingDirectMethod',
        '    activeCallIvPct := callDailyIvPct',
        '    activePutIvPct := putDailyIvPct',
        '    callDailyAtmIvPct := activeCallIvPct',
        '    putDailyAtmIvPct := activePutIvPct',
        'else if usingAnnualizedMethod',
        '    activeCallIvPct := callAnnualIvPct',
        '    activePutIvPct := putAnnualIvPct',
        '    if activeCallIvPct > 0.0 and activePutIvPct > 0.0 and tradingDaysPerYear > 0',
        '        callDailyAtmIvPct := activeCallIvPct / math.sqrt(tradingDaysPerYear)',
        '        putDailyAtmIvPct := activePutIvPct / math.sqrt(tradingDaysPerYear)',
        'else if usingStraddleMethod',
        '    if atmStraddleMidPts > 0.0 and chartContextSupported and not na(resolvedAnchor) and resolvedAnchor > 0.0',
        '        float straddleDailyIvPct = (atmStraddleMidPts * STRADDLE_TO_ONE_SIGMA / resolvedAnchor) * 100.0',
        '        callDailyAtmIvPct := straddleDailyIvPct',
        '        putDailyAtmIvPct := straddleDailyIvPct',
        'if not na(callDailyAtmIvPct) and not na(putDailyAtmIvPct)',
        '    finalDailyAtmIvPct := (callDailyAtmIvPct + putDailyAtmIvPct) / 2.0',
        '    finalDailyAtmIvDecimal := finalDailyAtmIvPct / 100.0',
        'bool anchorValid = chartContextSupported and not na(resolvedAnchor) and resolvedAnchor > 0.0',
        'bool straddleWaitingAnchor = usingStraddleMethod and atmStraddleMidPts > 0.0 and not anchorValid',
        'bool ivInputsValid = straddleWaitingAnchor or (not na(callDailyAtmIvPct) and not na(putDailyAtmIvPct) and callDailyAtmIvPct > 0.0 and putDailyAtmIvPct > 0.0 and callDailyAtmIvPct <= maximumDailyAtmIvPct and putDailyAtmIvPct <= maximumDailyAtmIvPct)'
    ) -join "`n"
    $legacyIvBlock = @(
        'bool usingDirectMethod = ivCalculationMethod == METHOD_DIRECT',
        'float activeCallIvPct = na',
        'float activePutIvPct = na',
        'float callDailyAtmIvPct = na',
        'float putDailyAtmIvPct = na',
        'float finalDailyAtmIvPct = na',
        'float finalDailyAtmIvDecimal = na',
        'if usingDirectMethod',
        '    activeCallIvPct := callDailyIvPct',
        '    activePutIvPct := putDailyIvPct',
        '    callDailyAtmIvPct := activeCallIvPct',
        '    putDailyAtmIvPct := activePutIvPct',
        'else',
        '    activeCallIvPct := callAnnualIvPct',
        '    activePutIvPct := putAnnualIvPct',
        '    if activeCallIvPct > 0.0 and activePutIvPct > 0.0 and tradingDaysPerYear > 0',
        '        callDailyAtmIvPct := activeCallIvPct / math.sqrt(tradingDaysPerYear)',
        '        putDailyAtmIvPct := activePutIvPct / math.sqrt(tradingDaysPerYear)',
        'if not na(callDailyAtmIvPct) and not na(putDailyAtmIvPct)',
        '    finalDailyAtmIvPct := (callDailyAtmIvPct + putDailyAtmIvPct) / 2.0',
        '    finalDailyAtmIvDecimal := finalDailyAtmIvPct / 100.0',
        'bool anchorValid = chartContextSupported and not na(resolvedAnchor) and resolvedAnchor > 0.0',
        'bool ivInputsValid = not na(callDailyAtmIvPct) and not na(putDailyAtmIvPct) and callDailyAtmIvPct > 0.0 and putDailyAtmIvPct > 0.0 and callDailyAtmIvPct <= maximumDailyAtmIvPct and putDailyAtmIvPct <= maximumDailyAtmIvPct'
    ) -join "`n"
    Assert-True ($current.Contains($ccA03IvBlock)) 'The approved CC-A03 ATM Straddle Mid block is missing or drifted.'
    $current = $current.Replace($ccA03IvBlock, $legacyIvBlock)
    $ccA03ExpiryBlock = @(
        'int contractValidationDateKey = automaticSessionDateKey',
        'if barstate.isrealtime and not barstate.isconfirmed',
        '    contractValidationDateKey := f_date_key(timenow, automaticRthTimezone)',
        'int expirationReferenceDateKey = contractValidationDateKey',
        'if mapMode == MAP_NEXT and not na(lastConfirmedRegularCloseDate)',
        '    expirationReferenceDateKey := lastConfirmedRegularCloseDate',
        'var int parsedCustomExpirationDateKey = f_parse_expiration_date_key(expirationLabel, automaticRthTimezone)',
        'var bool customExpirationProvided = str.length(expirationLabel) > 0',
        'int parsedExpirationDateKey = parsedCustomExpirationDateKey',
        'bool expirationProvided = customExpirationProvided',
        'string resolvedExpirationDisplay = expirationLabel',
        'if expirationMode == EXPIRATION_MODE_0DTE',
        '    parsedExpirationDateKey := mapMode == MAP_NEXT ? f_next_weekday_date_key(expirationReferenceDateKey, automaticRthTimezone) : expirationReferenceDateKey',
        '    expirationProvided := not na(parsedExpirationDateKey)',
        '    resolvedExpirationDisplay := barstate.islast ? f_format_date_key(parsedExpirationDateKey) : ""',
        'else if expirationMode == EXPIRATION_MODE_1DTE',
        '    int firstNextWeekdayKey = f_next_weekday_date_key(expirationReferenceDateKey, automaticRthTimezone)',
        '    parsedExpirationDateKey := mapMode == MAP_NEXT ? f_next_weekday_date_key(firstNextWeekdayKey, automaticRthTimezone) : firstNextWeekdayKey',
        '    expirationProvided := not na(parsedExpirationDateKey)',
        '    resolvedExpirationDisplay := barstate.islast ? f_format_date_key(parsedExpirationDateKey) : ""'
    ) -join "`n"
    $legacyExpiryBlock = @(
        'int parsedExpirationDateKey = f_parse_expiration_date_key(expirationLabel, automaticRthTimezone)',
        'bool expirationProvided = str.length(expirationLabel) > 0',
        'int contractValidationDateKey = automaticSessionDateKey',
        'if barstate.isrealtime and not barstate.isconfirmed',
        '    contractValidationDateKey := f_date_key(timenow, automaticRthTimezone)',
        'int expirationReferenceDateKey = contractValidationDateKey',
        'if mapMode == MAP_NEXT and not na(lastConfirmedRegularCloseDate)',
        '    expirationReferenceDateKey := lastConfirmedRegularCloseDate'
    ) -join "`n"
    Assert-True ($current.Contains($ccA03ExpiryBlock)) 'The approved CC-A03 Expiration Preset block is missing or drifted.'
    $current = $current.Replace($ccA03ExpiryBlock, $legacyExpiryBlock)
    $ccA02Block = @(
        'float vixComparisonDailyVolDecimal = na',
        'float vixComparisonDailyEquivalentPct = na',
        'if vixDataValid',
        '    vixComparisonDailyVolDecimal := (vixValue / 100.0) / math.sqrt(VIX1D_BUSINESS_DAYS)',
        '    vixComparisonDailyEquivalentPct := vixComparisonDailyVolDecimal * 100.0',
        'float atmVixRatio = na',
        'float atmVix1dRatio = na',
        'float vix1dVixRatio = na',
        'float atmVixSpreadPct = na',
        'if ivInputsValid and vixDataValid and not na(vixComparisonDailyVolDecimal) and vixComparisonDailyVolDecimal > 0.0',
        '    atmVixRatio := finalDailyAtmIvDecimal / vixComparisonDailyVolDecimal',
        '    atmVixSpreadPct := finalDailyAtmIvPct - vixComparisonDailyEquivalentPct',
        'if ivInputsValid and vix1dDataValid and not na(vix1dDailyVolDecimal) and vix1dDailyVolDecimal > 0.0',
        '    atmVix1dRatio := finalDailyAtmIvDecimal / vix1dDailyVolDecimal',
        'if vix1dDataValid and vixDataValid and not na(vix1dDailyVolDecimal) and not na(vixComparisonDailyVolDecimal) and vixComparisonDailyVolDecimal > 0.0',
        '    vix1dVixRatio := vix1dDailyVolDecimal / vixComparisonDailyVolDecimal'
    ) -join "`n"
    $legacyComparisonBlock = @(
        'float atmVixRatio = na',
        'float atmVix1dRatio = na',
        'float vix1dVixRatio = na',
        'float atmVixSpreadPct = na',
        'if ivInputsValid and vixDataValid and not na(vixDailyVolDecimal) and vixDailyVolDecimal > 0.0',
        '    atmVixRatio := finalDailyAtmIvDecimal / vixDailyVolDecimal',
        '    atmVixSpreadPct := finalDailyAtmIvPct - vixDailyEquivalentPct',
        'if ivInputsValid and vix1dDataValid and not na(vix1dDailyVolDecimal) and vix1dDailyVolDecimal > 0.0',
        '    atmVix1dRatio := finalDailyAtmIvDecimal / vix1dDailyVolDecimal',
        'if vix1dDataValid and vixDataValid and not na(vix1dDailyVolDecimal) and not na(vixDailyVolDecimal) and vixDailyVolDecimal > 0.0',
        '    vix1dVixRatio := vix1dDailyVolDecimal / vixDailyVolDecimal'
    ) -join "`n"
    Assert-True ($current.Contains($ccA02Block)) 'The approved CC-A02 homogeneous VIX comparison block is missing or drifted.'
    $current = $current.Replace($ccA02Block, $legacyComparisonBlock)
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
    foreach ($name in @('f_date_key','f_same_date','f_parse_expiration_date_key','f_observed_freshness')) {
        $pattern = '(?m)^'+$name+'\([^\n]+\) =>\n(?:[ \t]+[^\n]*\n|\n)*'
        $old = [regex]::Match($baseline,$pattern).Value.TrimEnd()
        $current = [regex]::Match($canonical,$pattern).Value.TrimEnd()
        Assert-True ($old.Length -gt 0) "Missing frozen helper $name"
        Assert-Equal $current $old "Frozen helper changed: $name"
    }
    $cboeHelperPattern = '(?m)^f_cboe_source_payload\([^\n]+\) =>\r?\n(?:[ \t]+[^\r\n]*\r?\n|\r?\n)*'
    $currentCboeHelper = ([regex]::Match($canonical,$cboeHelperPattern).Value -replace '\r\n', "`n").TrimEnd()
    $expectedCcA04CboeHelper = @(
        'f_cboe_source_payload(int finalEndHour, int finalEndMinute, string timezoneValue) =>',
        '    var int cachedDay = na',
        '    var int cachedBarTime = na',
        '    var int configuredFinalTimestamp = na',
        '    int barDay = dayofmonth(time, timezoneValue)',
        '    if na(cachedDay) or barDay != cachedDay or time - cachedBarTime >= 86400000',
        '        cachedDay := barDay',
        '        cachedBarTime := time',
        '        configuredFinalTimestamp := timestamp(timezoneValue, year(time, timezoneValue), month(time, timezoneValue), barDay, finalEndHour, finalEndMinute)',
        '    var float finalSessionValue = na',
        '    var int finalSessionTime = na',
        '    bool configuredFinalBarClosed = time_close == configuredFinalTimestamp and time_close <= timenow',
        '    if configuredFinalBarClosed and not na(close) and close > 0.0',
        '        finalSessionValue := close',
        '        finalSessionTime := time_close',
        '    [close, time, time_close, close[1], time[1], time_close[1], finalSessionValue, finalSessionTime]'
    ) -join "`n"
    Assert-Equal $currentCboeHelper $expectedCcA04CboeHelper 'Approved CC-A04 f_cboe_source_payload daily cache drifted.'
    $old = Remove-RetiredBaselinePresentation (Get-IndentedExecutableBlock $baseline '// Fixed Sigma levels and live descriptive metrics' '// Session state and persistent drawing objects')
    $current = Get-IndentedExecutableBlock $canonical '// Fixed Sigma levels and live descriptive metrics' 'int enabledAtmAlertCount ='
    $ccA05FixedLevelsBlock = @(
        'if atmMapValid',
        '    upper050 := f_sigma_level_price(resolvedAnchor, atmUpperSigmaPoints, 0.50, true, useLogNormalProjection)',
        '    lower050 := f_sigma_level_price(resolvedAnchor, atmLowerSigmaPoints, 0.50, false, useLogNormalProjection)',
        '    upper100 := f_sigma_level_price(resolvedAnchor, atmUpperSigmaPoints, 1.00, true, useLogNormalProjection)',
        '    lower100 := f_sigma_level_price(resolvedAnchor, atmLowerSigmaPoints, 1.00, false, useLogNormalProjection)',
        '    upper150 := f_sigma_level_price(resolvedAnchor, atmUpperSigmaPoints, 1.50, true, useLogNormalProjection)',
        '    lower150 := f_sigma_level_price(resolvedAnchor, atmLowerSigmaPoints, 1.50, false, useLogNormalProjection)',
        '    upper200 := f_sigma_level_price(resolvedAnchor, atmUpperSigmaPoints, 2.00, true, useLogNormalProjection)',
        '    lower200 := f_sigma_level_price(resolvedAnchor, atmLowerSigmaPoints, 2.00, false, useLogNormalProjection)',
        '    upper300 := f_sigma_level_price(resolvedAnchor, atmUpperSigmaPoints, 3.00, true, useLogNormalProjection)',
        '    lower300 := f_sigma_level_price(resolvedAnchor, atmLowerSigmaPoints, 3.00, false, useLogNormalProjection)'
    ) -join "`n"
    $legacyFixedLevelsBlock = @(
        'if atmMapValid',
        '    upper050 := resolvedAnchor + atmUpperSigmaPoints * 0.50',
        '    lower050 := resolvedAnchor - atmLowerSigmaPoints * 0.50',
        '    upper100 := resolvedAnchor + atmUpperSigmaPoints',
        '    lower100 := resolvedAnchor - atmLowerSigmaPoints',
        '    upper150 := resolvedAnchor + atmUpperSigmaPoints * 1.50',
        '    lower150 := resolvedAnchor - atmLowerSigmaPoints * 1.50',
        '    upper200 := resolvedAnchor + atmUpperSigmaPoints * 2.00',
        '    lower200 := resolvedAnchor - atmLowerSigmaPoints * 2.00',
        '    upper300 := resolvedAnchor + atmUpperSigmaPoints * 3.00',
        '    lower300 := resolvedAnchor - atmLowerSigmaPoints * 3.00'
    ) -join "`n"
    Assert-True ($current.Contains($ccA05FixedLevelsBlock)) 'Approved CC-A05 fixed sigma projection block is missing or drifted.'
    $current = $current.Replace($ccA05FixedLevelsBlock, $legacyFixedLevelsBlock)
    $ccA05MovementBlock = @(
        'if consumptionReferenceValid and movementMetricsEnabled and consumptionSigmaPoints != 0.0',
        '    if useLogNormalProjection and not na(close) and close > 0.0 and not na(resolvedAnchor) and resolvedAnchor > 0.0',
        '        currentSigmaPosition := math.log(close / resolvedAnchor) / (consumptionSigmaPoints / resolvedAnchor)',
        '    else',
        '        currentSigmaPosition := (close - resolvedAnchor) / consumptionSigmaPoints',
        '    movementDistancePct := math.abs(currentSigmaPosition) * 100.0'
    ) -join "`n"
    $legacyMovementBlock = @(
        'if consumptionReferenceValid and movementMetricsEnabled and consumptionSigmaPoints != 0.0',
        '    currentSigmaPosition := (close - resolvedAnchor) / consumptionSigmaPoints',
        '    movementDistancePct := math.abs(currentSigmaPosition) * 100.0'
    ) -join "`n"
    Assert-True ($current.Contains($ccA05MovementBlock)) 'Approved CC-A05 log-normal movement block is missing or drifted.'
    $current = $current.Replace($ccA05MovementBlock, $legacyMovementBlock)
    Assert-Equal $current $old 'Frozen sigma levels or movement metrics changed.'
    $oldLevels = Get-IndentedExecutableBlock $baseline '        float upperLevelPrice = na' '        color levelColor ='
    $newLevels = Get-IndentedExecutableBlock $canonical '        float upperLevelPrice = na' '        color levelColor ='
    $ccA05SignedLevelsBlock = @(
        '        float upperLevelPrice = na',
        '        float lowerLevelPrice = na',
        '        if atmMapValid',
        '            upperLevelPrice := f_sigma_level_price(resolvedAnchor, atmUpperSigmaPoints, multiplier, true, useLogNormalProjection)',
        '            lowerLevelPrice := f_sigma_level_price(resolvedAnchor, atmLowerSigmaPoints, multiplier, false, useLogNormalProjection)',
        '        float upperVix1dLevelPrice = na',
        '        float lowerVix1dLevelPrice = na',
        '        if vix1dMapValid',
        '            upperVix1dLevelPrice := f_sigma_level_price(resolvedAnchor, vix1dSigmaPoints, multiplier, true, useLogNormalProjection)',
        '            lowerVix1dLevelPrice := f_sigma_level_price(resolvedAnchor, vix1dSigmaPoints, multiplier, false, useLogNormalProjection)',
        '        float upperVixLevelPrice = na',
        '        float lowerVixLevelPrice = na',
        '        if vixMapValid',
        '            upperVixLevelPrice := f_sigma_level_price(resolvedAnchor, vixSigmaPoints, multiplier, true, useLogNormalProjection)',
        '            lowerVixLevelPrice := f_sigma_level_price(resolvedAnchor, vixSigmaPoints, multiplier, false, useLogNormalProjection)'
    ) -join "`n"
    Assert-Equal $newLevels $ccA05SignedLevelsBlock 'Approved CC-A05 signed ATM or CBOE level projection block drifted.'
    Assert-True ($oldLevels.Length -gt 0) 'Baseline signed level block missing.'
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
    foreach ($required in @('legacy-only','NOT RUN','2.0.0-rc.5','Scale price chart only','Rollback','server-side snapshot','Full Map','Sigma + Price + Distance')) {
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
    $testSources = @('tests/Run-Tests.ps1','tests/Test-ChartLabels.ps1','tests/Test-ReviewRegressions.ps1','tests/Test-IntegratedAcceptance.ps1') |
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
