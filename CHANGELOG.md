# Changelog — Implied Sigma Map

Summary of the most important changes for non-programmer users.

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
