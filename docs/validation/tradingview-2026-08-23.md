# TradingView Validation — 2026-08-23

## Recommended-change revalidation — 2026-09-04

- Exact release source under test: `SPX_Implied_Sigma_Map.pine`, 1,883 repository lines, displayed version `1.5.4`, SHA-256 `53AC9A0B241E19EFD70554269CB467B547F30B09DC787823DB9A221EF141C4A8`.
- Pine Editor accepted **Update on chart** without compiler diagnostics, and the chart dashboard displayed `IMPLIED SIGMA MAP • v1.5.4`.
- On `CBOE:SPX` 5-minute candles in `Next Session` mode with the CBOE source timeframe set to 1 minute, the dashboard reported `CBOE TF Status: VALID` and `CBOE Final Time: ALIGNED`. Before a new SPX host bar was available, VIX1D and VIX reported `WAITING HOST UPDATE` / `DATA UNAVAILABLE`; no unverified levels were fabricated.
- On a 1-week chart, VIX1D and VIX each reported `UNSUPPORTED FINALIZATION TF`, the comparison reported `UNSUPPORTED NEXT-SESSION FINALIZATION TF`, and no CBOE levels were rendered.
- On exact 1-day candles, source timeframes 1, 3, and 5 minutes each reported `VALID`, `ALIGNED`, `FINAL`, and `VALID` for both default CBOE sources. The displayed observations and results were identical across the three source timeframes:
  - VIX1D: source `CBOE:VIX1D | VERIFIED DEFAULT`, value `10.78`, daily volatility `0.6791%`, and 1-sigma distance `52.61 pts`.
  - VIX: source `CBOE:VIX | VERIFIED DEFAULT`, value `14.31`, calendar-day equivalent `0.7490%`, and 1-sigma distance `58.03 pts`.
- Independent recomputation from the displayed anchor `7,747.71`:
  - VIX1D: `(10.78 / 100) / sqrt(252) = 0.0067907617`; `7,747.71 x 0.0067907617 = 52.6129 pts` -> `52.61`.
  - VIX: `(14.31 / 100) / sqrt(365) = 0.0074901963`; `7,747.71 x 0.0074901963 = 58.0319 pts` -> `58.03`.
- Bar Replay smoke check on `CBOE:SPX` 5-minute candles completed without a script runtime failure. At the 2026-09-03 replay point, VIX1D showed a finalized valid observation (`10.47`, `0.6595%`, `50.57 pts`), while VIX remained explicitly `WAITING FINAL CBOE`; the unavailable VIX path failed closed instead of drawing an unverified level.
- Live alert delivery was exercised on `AMEX:SPY` 2-minute candles using the saved `1.5.4` script instance in `Current Session` mode. The controlled test used a manual anchor of `771.25`, symmetric direct daily ATM IV inputs of `0.10%`, `Intrabar` confirmation, and the enabled `Price Crossed Below -0.50σ` condition. The calculated trigger level was `771.25 x (1 - (0.10 / 100) x 0.50) = 770.864375`.
- TradingView created the alert as `Active` with a once-only trigger, open-ended expiration, and App/Toast/Sound notifications. When SPY traded to a bar low of `770.76`, the alert log recorded `Price crossed below -0.50σ` at `10:26:38 ET` on 2026-09-04, the unread-alert counter advanced from `31` to `32`, and the alert transitioned to `Stopped — Triggered` at the same timestamp.
- TradingView displayed its standard repainting caution for indicator-based alerts. The observed log entry, counter increment, and terminal alert state prove server-side trigger processing and in-platform notification delivery for the exact staged alert; receipt by a separate physical mobile device was not independently observed from the internal browser session.
- Result: **PASS — exact-source compilation, visual rendering, replay smoke behavior, source-timeframe consistency, numeric formulas, unsupported-timeframe fail-closed behavior, and live server-side alert delivery were observed for 1.5.4.**
- TradingView cloud save/publication was not performed. Live server-side alert trigger and in-platform delivery passed; separate-device receipt was outside the internal-browser observation boundary. Tick-chart behavior remains unavailable under the current TradingView plan.

## VIX annualization revalidation — 2026-08-24

- Updated source under test: `SPX_Implied_Sigma_Map.pine`, 1,841 lines, displayed version `1.5.3`.
- VIX1D now uses the Cboe business-day basis (`sqrt(252)`); VIX now uses the Cboe calendar-day basis (`sqrt(365)`). The dashboard label is `VIX • Calendar-Day Equivalent`.
- Pine Editor accepted and applied the updated source through **Add to chart** without Pine compiler diagnostics. Generic layout/telemetry warnings remained unrelated to this script.
- The SPX RTH-only chart still reported `WAITING HOST UPDATE` / `DATA UNAVAILABLE` for Next Session VIX1D and VIX, so numeric final levels were not observable in this premarket check. This is the expected post-16:15 CBOE host-bar boundary, not a formula failure.
- TradingView cloud save/publication was not performed.

## Live numeric Next Session validation — 2026-08-24

- Observed in TradingView at 09:58 ET on `CBOE:SPX`, 15-minute candles, with the updated `1.5.3` instance and `Next Session` selected. Enabled maps were `ATM + VIX1D + VIX`.
- Anchor was `7,674.10` (`Current Session Final RTH Close`); `CBOE TF Status` was `VALID` and `CBOE Final Time` was `ALIGNED`.
- VIX1D source observation was `10.00`, with `Source Age: FINAL`, `Freshness: FINAL`, and `Status: VALID`. TradingView displayed `Daily Vol: 0.6299%` and `1 Sigma: 48.34 pts`.
- VIX source observation was `15.13`, with `Source Age: FINAL`, `Freshness: FINAL`, and `Status: VALID`. TradingView displayed `Calendar-Day Equivalent: 0.7919%` and `1 Sigma: 60.77 pts`.
- Independent recomputation from the displayed source values and anchor:
  - VIX1D: `(10.00 / 100) / sqrt(252) = 0.0062994079`; `7,674.10 x 0.0062994079 = 48.3423 pts` → `48.34`.
  - VIX: `(15.13 / 100) / sqrt(365) = 0.0079194039`; `7,674.10 x 0.0079194039 = 60.7743 pts` → `60.77`.
- Result: **PASS — live numeric VIX/VIX1D validation completed.** The displayed values and levels match the source-specific business-day/calendar-day formulas within display rounding.
- TradingView cloud save/publication was not performed; this was a live chart validation of the updated local source instance.

## Build under test

- Canonical source: `SPX_Implied_Sigma_Map.pine`
- Displayed version: `1.5.3`
- Pine source lines: 1,839
- TradingView chart layout: `SPX/SPY/ES`
- TradingView session: authenticated Premium account

The canonical source was copied back out of the Pine Editor before compilation. It matched the repository source after normalizing Windows and Unix line endings.

## Results

| Check | Result | Evidence |
| --- | --- | --- |
| Pine Editor compilation | PASS | TradingView accepted and applied the full Pine v6 source without compiler diagnostics. |
| CBOE:SPX 1-minute candles | PASS | Dashboard and indicator drawings rendered; invalid saved expiration produced the expected `CHECK EXPIRATION` warning. |
| CBOE:SPX 5-minute candles | PASS | Dashboard and indicator drawings rendered without a runtime failure. |
| CBOE:SPX 15-minute candles | PASS | Dashboard and indicator drawings rendered without a runtime failure. |
| CBOE:SPX exact 1-day candles | PASS after fix | Browser validation exposed that Pine daily bars use `D` semantics and exchange-defined timestamps. The guard was corrected, recompiled, and the daily chart then resolved the previous-session anchor and rendered levels. |
| AMEX:SPY 15-minute RTH candles | PASS | The previous regular-session close resolved as the automatic anchor and levels rendered. |
| AMEX:SPY 15-minute extended-hours candles | PASS | ETH bars rendered while the automatic anchor remained the previous RTH close; an ETH bar was not accepted as the cash-session rollover anchor. |
| Heikin Ashi 15-minute chart | PASS — fail closed | Dashboard reported `NON-STANDARD CHART UNSUPPORTED`; no valid automatic map was presented. |
| 2-day chart | PASS — fail closed | Dashboard reported `UNSUPPORTED ANCHOR TIMEFRAME`. |
| 1-week chart | PASS — fail closed | Dashboard reported `UNSUPPORTED ANCHOR TIMEFRAME`. |
| 1-month chart | PASS — fail closed | Dashboard reported `UNSUPPORTED ANCHOR TIMEFRAME`. |
| Tick chart | UNAVAILABLE | TradingView required an Ultimate-plan upgrade, so no tick bars were available for runtime validation. |
| Bar Replay — SPX 15-minute, 2026-08-20 15:00 ET | PASS | The saved expiration was valid at the replay point, ATM inputs remained valid, sigma levels rendered, and the expected `IV SNAPSHOT REFERENCE REQUIRED` warning was shown. Advancing through the available bars completed without a runtime failure and transitioned to the expected post-expiration warning. |
| Next Session, CBOE source timeframe 1 minute | PASS | Dashboard showed `CBOE TF Status: VALID` and `CBOE Final Time: ALIGNED`; VIX1D and VIX source statuses were valid. |
| Next Session, CBOE source timeframe 3 minutes | PASS | Dashboard showed `CBOE TF Status: VALID` and `CBOE Final Time: ALIGNED`; VIX1D and VIX source statuses were valid. |
| Next Session, CBOE source timeframe 5 minutes | PASS | Dashboard showed `CBOE TF Status: VALID` and `CBOE Final Time: ALIGNED`; VIX1D and VIX source statuses were valid. |
| Representative alert recreation | CONFIGURED | `Price crossed above +0.50σ` was created on SPX 15m with `Once per bar close` and the default app/toast/email/sound notification set. It appeared as `Active` in TradingView's Alerts list. |

## Evidence boundaries

- The layout already displayed a generic `Indicator error` before this source was updated. It remained present, while Implied Sigma Map continued to render its dashboard and drawings. The unrelated failing indicator was not modified or isolated.
- `Update on chart` applied the compiled script. A separate TradingView cloud save or publication was not performed.
- Next Session finalization was exercised for all three selectable CBOE source timeframes. Live alert delivery itself was not observable because the market was closed; the active alert configuration was verified instead.
- Tick behavior remains unverified because the required market-data plan was unavailable.

## Cleanup

- Bar Replay was exited.
- The temporary 2-day custom interval was removed.
- SPY was returned from extended to regular trading hours.
- The chart was restored to standard CBOE:SPX 15-minute candles.
