# Migrating 1.5.4 to 2.0.0

**Target source:** `2.0.0-rc.5` (unpublished release candidate).
**Status:** Procedure prepared; TradingView migration execution is not verified.
Read the [evidence ledger](validation/ui-overhaul-2.0.0.md) before using the candidate.
An exact semantic mapping means manually entering the same value with the same units,
not that TradingView automatically preserves a saved setting.

## Safe procedure and coexistence

1. Retain the working 1.5.4 source, Inputs screenshots, alert inventory, and primary layout.
2. Use a separate validation layout and a separate RC indicator instance. Do not overwrite the only working instance.
3. Record the canonical SHA-256 and compile the complete source. Do not save to cloud or publish as part of this preparation.
4. Enter calculation and timing settings using the table below. Missing broker data stays missing: do not guess IV, expiry, strike, capture time, reference price, units, or attestations.
5. Choose the visual mappings explicitly. Use different dashboard positions for coexisting instances.
6. Enable **Scale price chart only** to keep distant levels from compressing candles.
7. Compare equivalent inputs in Advanced mode: Anchor, IV, all enabled distances/prices, CBOE values/timestamps, status and alert eligibility. Record the eight personas below.
8. Leave existing alerts unchanged until final-source validation and a specific replacement action are authorized.

## Exact semantic settings

Copy values, not displayed row positions. Identifiers provide an unambiguous source cross-reference.
Activation may hide/disable a field without deleting its saved value; test this in TradingView.
Percent fields take percent values, not decimals; prices remain instrument points.

| Identifier | 1.5.4 control | RC control / action |
|---|---|---|
| `mapMode` | Map Mode | Session Map; same Current/Next Session |
| `anchorMode` | Anchor Mode | Anchor Source; same automatic/manual choice |
| `manualAnchorPrice` | Manual Anchor Price | Manual Anchor; same price, no inferred fallback |
| `automaticRthSession` | Automatic RTH Session | Same configured cash-session window |
| `automaticRthTimezone` | Automatic RTH Timezone | Same IANA timezone |
| `premarketSession` | Premarket Session | Same window, including rollover semantics |
| `premarketTimezone` | Premarket Timezone | Same IANA timezone |
| `ivCalculationMethod` | IV Calculation Method | ATM IV Input Method; keeps Direct/Annualized and adds symmetric `ATM Straddle Mid (pts)` (`CC-A03`) |
| `callDailyIvPct` | ATM Call Daily IV % | Call Daily IV (%) |
| `putDailyIvPct` | ATM Put Daily IV % | Put Daily IV (%) |
| `callAnnualIvPct` | ATM Call Annualized IV % | Call Annualized IV (%) |
| `putAnnualIvPct` | ATM Put Annualized IV % | Put Annualized IV (%) |
| `tradingDaysPerYear` | Trading Days Per Year | Annualization Basis (trading days); applies to annualized ATM only |
| `atmMapShape` | ATM Map Shape | Sigma Symmetry; symmetric/asymmetric unchanged |
| `expirationLabel` | Expiration Date | Option Expiration (YYYY-MM-DD), paired inline with `Expiration Preset` (`Custom` / `0DTE` / `1DTE` under `CC-A03`) |
| `atmStrike` | ATM Strike | Same optional strike; zero means not supplied |
| `ivSnapshotReferenceMode` | IV Snapshot Reference | Strike Validation Reference; explicit reference choice |
| `ivSnapshotUnderlyingPrice` | Underlying Price at IV Snapshot | Underlying at IV Capture; validation reference, not the Anchor |
| `ivConfirmedForExpiration` | IV Confirmed for Selected Expiration | IV Matches Selected Expiration; reconfirm manually |
| `atmIvCurrentSnapshot` | ATM IV Entered From Current Snapshot | IV Entered From Current Capture; reconfirm manually |
| `atmStrikeDistanceThresholdPct` | ATM Strike Distance Threshold % | ATM Strike Max Distance (%) |
| `maximumDailyAtmIvPct` | Maximum Daily ATM IV % | Maximum Daily ATM IV (%) |
| `consumptionReference` | Consumption Reference | Movement Metric Reference; preserve denominator |
| `previewNextSessionMovementMetrics` | Preview Next-Session Movement Metrics | Same research override, off unless deliberately selected |
| `showAtmMap` | Show ATM Map | Show ATM Sigma Map |
| `showVix1dMap` | Show VIX1D Map | Show VIX1D Reference Map |
| `showVixMap` | Show VIX Map | Show VIX 30D Reference Map |
| `vix1dSymbol` | VIX1D Symbol | Same symbol; verify annualized percentage units for custom sources |
| `vixSymbol` | VIX Symbol | Same symbol; verify annualized percentage units for custom sources |
| `vixBenchmarkApplicabilityInput` | VIX Benchmark Applicability | Same applicability declaration; not proof of symbol linkage |
| `cboeFeedMode` | CBOE Feed Mode | CBOE Feed Profile; Auto is best effort, not entitlement verification |
| `cboeSourceTimeframe` | CBOE Source Timeframe | Same 1/3/5-minute source |
| `freshnessBufferMinutes` | Freshness Buffer Minutes | Freshness Buffer (minutes); does not relax pairing |
| `delayedFeedMinutes` | Delayed Feed Minutes | Delayed Feed (minutes) |
| `catchUpBufferMinutes` | Catch-Up Buffer Minutes | Catch-Up Buffer (minutes) |
| `cboeFinalSession` | CBOE Final Session | Same final window; exact source-grid alignment still required |
| `cboeTimezone` | CBOE Timezone | Same IANA timezone |
| `volDiscountThreshold` | Discount Ratio Threshold | Vol Discount Ratio |
| `volPremiumThreshold` | Premium Ratio Threshold | Vol Premium Ratio |
| `alertConfirmationMode` | Existing alert confirmation mode | Alert Confirmation; same Bar Close/Intrabar behavior |
| `enableCrossAbove050`, `enableCrossBelow050` | Above/below 0.50σ selectors | Cross Above +0.50σ / Cross Below -0.50σ |
| `enableCrossAbove100`, `enableCrossBelow100` | Above/below 1.00σ selectors | Cross Above +1.00σ / Cross Below -1.00σ |
| `enableCrossAbove150`, `enableCrossBelow150` | Above/below 1.50σ selectors | Cross Above +1.50σ / Cross Below -1.50σ |
| `enableCrossAbove200`, `enableCrossBelow200` | Above/below 2.00σ selectors | Cross Above +2.00σ / Cross Below -2.00σ |
| `enableReentryBelow100`, `enableReentryAbove100` | Re-entry selectors | Re-entry Below +1.00σ / Re-entry Above -1.00σ |

VIX1D retains sqrt(252); VIX price levels and VIX Calendar-Day Equivalent movement context retain sqrt(365), while cross-horizon `ATM / VIX` and `VIX1D / VIX` ratios and spread normalize VIX onto sqrt(252) (`CC-A02`) so flat annualized volatility equals `1.00×`. The ATM annualization input
does not change either CBOE basis. No new custom-source attestation checkbox
exists: the custom-source unit warning is a disclosure, not verification.

## New warning-only inputs

`ivCaptureTime` (IV Capture Time) is new and starts unset. Enter the actual broker capture time.
`ivCaptureMaxAgeMinutes` defaults to 15, `callPutIvDivergenceLimitPct` to 25%, and `anchorCaptureDriftLimitPct` (`CC-A05`) to 0.75%. `INTRADAY_RTH_ALIGNMENT` adds an informational `0DTE` remaining-RTH `√(t/T)` disclosure in Advanced/Custom dashboards without altering `READY` status. `sigmaProjectionModel` (`CC-A05`) defaults to `Linear` (bit-for-bit 1.5.4 pricing) with an opt-in `Log-Normal (exp)` projection mode.
These warnings do not change map validity, price geometry, comparisons or alert conditions.
Call and Put must belong to the same strike, expiry and capture. The two existing
checkboxes attest expiry and current capture; there is no additional “Same ATM Snapshot” checkbox.
Historical/replay time checks are bar-relative, not evidence of realtime freshness.

## Visual mapping: exact, explicit-choice, or legacy-only

| Area | Exact mapping where available | Explicit choice / legacy-only behavior |
|---|---|---|
| Sigma levels | Core = 1/2/3σ; Execution = 0.5/1/1.5/2/3σ; Full = all ten magnitudes | Custom Major represents any subset of the five Execution magnitudes. Arbitrary intermediate subsets are legacy-only; retain 1.5.4 if required. |
| Anchor/references | Copy Show Anchor Line and PDH/PDL/PMH/PML toggles | Choose whether reference labels and Custom reference rows should appear. |
| ATM line scope | All Enabled preserves eligible lines | Nearest Pair selects two closest ATM levels, which may be on the same side. Within Distance may select zero. Neither changes other families or alerts. |
| Styling | Choose Minimal Institutional, Data-Rich Analytical, or Custom | Legacy per-magnitude color/width/pattern/transparency has no exact equivalent. Custom is family-level, not a reconstruction of every old style. |
| Zones | None → Off; Balance only → Balance; contiguous through Decision 1 → Through 1σ; contiguous through Decision 2 → Through 2σ; all bands → Full Map | Non-contiguous bands and per-zone colors are legacy-only. A nearest contiguous preset is a deliberate approximation, never automatic. |
| Dashboard | Copy desired position and text size | Choose Compact/Standard/Advanced/Custom explicitly. The three-column layout is new; the old table has no automatic equivalent. |
| Label content | Select Off, Sigma + Price, Sigma + Distance, or Sigma + Price + Distance by meaning | Price Only is not an RC option; choose a supported format or retain 1.5.4. |
| Label density | All Enabled retains eligible distinct labels | Key Levels is the new default. Nearest Only is global across all label-enabled families/references, at most two labels. |
| Label placement | Copy size and base offset deliberately | Eight lanes and same-lane/same-tick suppression are new. Labels never move off their level price. |
| Distance | Anchor distance retains its meaning | Optional ΔPx is level minus current price, on at most two surviving labels; not the Anchor distance. |
| Status | Dashboard status remains available | On-Chart Status is a new last-bar badge; it is not a fixed-corner panel. |
| Layout/alerts | No automatic mapping claim | Keep old layout and alert objects until verified replacement. |

Preset changes do not select extra data, maps or levels. Custom colors remain user
choices; verify contrast manually. Pine cannot guarantee pixel-perfect collision
avoidance, and two instances may overlap. See [label behavior](https://www.tradingview.com/pine-script-docs/visuals/text-and-shapes/).

## Eight migration personas

All execution outcomes below are **NOT RUN** until recorded for the exact source.

| ID | Profile | Record/check |
|---|---|---|
| MIG-01 | Default 1.5.4 | Changed defaults, empty manual IV, actual auto-preservation |
| MIG-02 | Current Session, direct daily SPX, symmetric | Anchor, daily IV, every signed level |
| MIG-03 | Current Session, annualized, asymmetric | Annualization, separate upper/lower values, inactive-field retention |
| MIG-04 | Next Session, VIX1D and VIX | RTH close, final timestamps, source resolution and waiting states |
| MIG-05 | Full labels/zones, legacy custom styling | Every non-exact choice, clutter, lanes, contrast |
| MIG-06 | Ten mixed alert selectors | Each boolean, Bar Close/Intrabar and separate alert inventory |
| MIG-07 | SPY or supported linked context | Benchmark applicability and context disclosures |
| MIG-08 | Unsupported/non-standard context | Global rejection and component-specific clearing |

For each persona record: source hash, timestamp, chart/timeframe/session, old value,
target value, auto-preserved (yes/no/unobserved), manual entry required, semantic
result, non-exact visual decisions, screenshot and gate outcome. Do not populate
observations using expected values.

## Alerts: inventory before replacement

Record each existing alert's name/condition, symbol/timeframe, visible input snapshot,
confirmation mode, channels, active/paused state and known creation date/version.
Inventory is read-only. No existing alert has been changed by this migration guide.

TradingView alerts retain a server-side snapshot of the script and settings:
editing chart Inputs does not migrate an existing alert.
See [TradingView alert documentation](https://www.tradingview.com/pine-script-docs/concepts/alerts/).
When separately authorized and after final-source verification, recreate the desired
alerts from the final instance, verify each setting and observe trigger/delivery
separately. Keep the old alert until replacement is proven and retirement is authorized.
Do not cause duplicate webhook execution. “Active” is not delivery proof.

## Rollback

Before publication, retain 1.5.4 and remove only the temporary RC instance when
authorized; restore the duplicated layout's prior visual choices. Preserve the
baseline fixture, input inventory, screenshots and existing alerts. No public
revert is needed because this RC is not published. If a release later regresses,
stop further migrations, preserve the failing hash/evidence and request an explicit
corrective update; never delete layouts, alerts or Git history as a shortcut.
