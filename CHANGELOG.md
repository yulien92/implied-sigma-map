# Changelog — Implied Sigma Map

Summary of the most important changes for non-programmer users.

## [Unreleased]

### 2.0.0-rc.1 — UI/UX overhaul (not published)

- Reorganized Inputs into ten groups, with progressive disclosure and manual IV capture diagnostics.
- Added Compact, Standard, Advanced and Custom dashboards, with one bounded three-column table.
- Added READY, REVIEW, PARTIAL, WAITING and INVALID presentation without changing calculation or alert truth.
- Added shared sigma presets, ATM-only chart scopes, theme/style presets and independent zone selection.
- Implemented family-prefixed labels, global Nearest Only, eight price-preserving lanes, same-tick duplicate suppression and optional ΔPx.
- Implemented one persistent adaptive on-chart status badge within the approved 65-line/66-label/9-box allocation.
- Added a manual migration guide. Arbitrary legacy intermediate-level subsets and per-magnitude/per-zone styling are not automatically reproduced.
- Extended deterministic label and badge contract tests. These are local specification models and source assertions, not Pine runtime execution.
- Exact-source TradingView compilation, complete visual/replay/live validation and final-version promotion remain pending. Existing alerts, cloud and public state are unchanged.

## [1.5.4] — 4 Sep 2026

### Accuracy, validation, and release safeguards

- Non-standard chart types now fail closed instead of using synthetic OHLC values as if they were market prices.
- Automatic anchors now accept supported time-based intraday charts or an exact eligible `1D` cash-session bar; multi-day, weekly, monthly, tick, and non-cash daily contexts report an explicit unsupported-timeframe status.
- Exact `1D` eligibility now follows TradingView's daily-bar semantics instead of comparing daily timestamps to intraday RTH clock boundaries.
- Premarket rollover, configured RTH capture, early-close fallback, and close-date tracking now use one configured-session model and actual bar close timestamps.
- Extended-hours bars can no longer enter through the exchange early-close fallback after the configured RTH end.
- Next Session CBOE final times are checked against the selected source-timeframe grid and report a misalignment instead of waiting indefinitely.
- Manual Anchor no longer leaves Next Session CBOE maps waiting forever on multi-day, weekly, monthly, or tick charts; unsupported Next Session CBOE finalization now fails closed with a dedicated status while a valid ATM map remains available.
- VIX1D and VIX now use separate source-defined annualization bases: 252 business days for VIX1D and 365 calendar days for VIX; the dashboard labels the latter as **VIX Calendar-Day Equivalent**.
- VIX/VIX1D comparison now uses strict exact-timestamp pairing with a dedicated zero-minute tolerance instead of borrowing the wider source-freshness allowance.
- Expiration validation on an open realtime bar now uses the current New York date rather than a higher-timeframe bar's scheduled future close; confirmed historical and captured Next Session dates remain deterministic.
- Custom VIX1D or VIX symbols remain usable, but the dashboard now identifies the selected symbol and warns users to verify annualized percentage units before treating the result as comparable.
- Relative-volatility comparison confidence now includes numeric IV validity, expiration, any supplied strike, freshness/alignment, attestations, and threshold ordering before displaying a green status.
- Invalid context-threshold ordering now appears in the overall validation status.
- Added a dependency-free regression/static suite, deterministic canonical-to-variant synchronization, and complete usage and validation documentation.
- Removed unused metadata and calculation aliases while retaining the displayed version identifier.

## [1.5.3] — 14 Aug 2026

### Current Session anchor correction

- Fixed missing Sigma levels on RTH-only charts, including SPY, when the first 9:30 bar followed the prior day's final regular-session bar directly.
- The indicator now recognizes the new regular session by both session state and New York calendar date.
- Current Session correctly restores the previous confirmed RTH close as its Anchor after an overnight chart gap.

## [1.5.2] — 14 Aug 2026

### Compatibility and status improvements

- The indicator now clearly warns when the CBOE data frequency is incompatible with the chart timeframe.
- ATM maps continue working even when VIX or VIX1D data is unavailable or incorrectly configured.
- ATM Strike is now fully optional and can be left blank without blocking the indicator.
- Clear warnings remain available when the entered strike does not match the selected price or expiration reference.

## [1.5.1] — 14 Aug 2026

### More timely data and clearer controls

- The Current Session map uses the latest available observation instead of waiting unnecessarily for a larger chart candle.
- Next Session preparation uses only finalized and confirmed CBOE values.
- Added easy-to-read data states: current, delayed, stale, final, historical/unverified, and unavailable.
- Added an explicit IV snapshot reference and the underlying price used for validation.
- Alerts now respect bar-close confirmation and only activate when the session is properly prepared.
- Improved VIX/VIX1D labeling for assets that are not directly linked to SPX.

## [1.5.0] — 13 Aug 2026

### New VIX1D map and volatility context

- Added a daily volatility map based on **VIX1D**.
- ATM, VIX1D, and VIX maps can now be displayed separately or together.
- Added an asymmetric ATM mode that allows different distances for calls and puts.
- The dashboard now compares volatility using ratios, spreads, and short-term and term-structure context.
- Added controls to identify real-time and delayed CBOE data.
- Next Session can wait for finalized VIX/VIX1D data without changing an already valid price anchor.

## [1.4.0] — 13 Aug 2026

### First VIX map and ATM/VIX comparison

- Added the **VIX Daily Equivalent** map, converted to a daily measure comparable with ATM IV.
- Added **ATM IV**, **VIX Daily Equivalent**, and **Both** display modes.
- ATM and VIX levels are visually differentiated through separate styles and labels.
- The dashboard now shows VIX, VIX Daily Equivalent, ATM/VIX ratio, spread, and 1-sigma distances.
- Consumption calculations can use ATM IV or VIX, with ATM IV remaining the default reference.
- Both maps use the same price anchor, and missing VIX data does not block the ATM map.

## [1.3.1] — 13 Aug 2026

### Next Session anchor correction

- Fixed **Waiting for RTH Close** when TradingView did not identify the final regular-session candle automatically.
- Added a configurable automatic RTH session, using the New York time zone by default.
- The indicator no longer accidentally uses extended-hours prices as the reference close.
- Added protection so a later close cannot replace an already captured RTH close.

## [1.3.0] — 13 Aug 2026

### Session-based maps and anchors

- Added **Current Session** and **Next Session** modes.
- Users can choose an automatic anchor or enter one manually.
- Next Session stays centered on the last confirmed RTH close and does not move with later market prices.
- All levels, zones, labels, dashboard values, and alerts use the same anchor for consistency.
- Added **Waiting for RTH Close** when no confirmed regular-session close is available.

## Summary since version 1.3.0

Since version 1.3.0, the indicator has evolved from a single ATM map into a broader volatility-context tool with:

- more reliable Current/Next Session anchors;
- independent or combined ATM, VIX1D, and VIX maps;
- comparisons between expiration-specific volatility and the broader market regime;
- clearer data-status reporting;
- better control over snapshots, delays, confirmations, and timeframe compatibility.
