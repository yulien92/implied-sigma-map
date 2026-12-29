# SPX Implied Sigma Map

SPX Implied Sigma Map is a Pine Script v6 overlay that converts manually supplied ATM option implied volatility into price-based sigma levels. It can also display separate VIX1D and VIX calendar-day-equivalent reference maps, freshness diagnostics, market-structure levels, and descriptive alerts.

The indicator is an analytical visualization, not a directional signal or a guarantee of probability, price, or market behavior.

**Working source: 2.0.0-rc.5 — unpublished, not yet accepted in TradingView.**
The local overhaul is under validation. Do not replace a working 1.5.4 instance
or its alerts based only on a successful local test run.
Use the [manual migration guide](docs/MIGRATION-1.5.4-TO-2.0.0.md) and the
[exact-source evidence ledger](docs/validation/ui-overhaul-2.0.0.md).

## Project files

- `SPX_Implied_Sigma_Map.pine` is the canonical source and the file to paste into TradingView.
- `Implied_Sigma_Map_Commented.pine` is a generated exact copy of the canonical source.
- `Implied_Sigma_Map_Compact.pine` is a generated copy with full-line comments and blank lines removed.
- `scripts\Sync-PineVariants.ps1` regenerates or checks the two published variants.
- `tests\Run-Tests.ps1` runs the dependency-free regression and static-contract suite.

Do not edit a generated variant directly. Make changes in the canonical file and run the synchronization script.

## Installation

1. Open TradingView's Pine Editor.
2. Create a blank indicator and paste the complete contents of `SPX_Implied_Sigma_Map.pine`.
3. Compile the RC in an isolated editor buffer and add it to a validation chart. Keep the working 1.5.4 instance; cloud saving and publication are separate actions.
4. In the chart scale settings, enable **Scale price chart only**. This prevents distant sigma levels from compressing the candles.
5. Enter the ATM Call and Put IV values and their contract metadata before relying on the map status.

## RC display workflow

The Inputs surface has ten ordered groups: Quick Setup; Dashboard & Display;
Sigma Map; Reference Levels; Labels & Chart; Validation & Warnings;
CBOE Reference Maps; Advanced Calculation; Appearance; Alerts.

1. In Quick Setup, choose Session Map, Anchor Source and ATM IV Input Method.
   Enter both legs, expiry and any supplied strike/reference. IV is manual:
   refresh values and capture time yourself, and attest only what you verified.
2. Start with Compact Dashboard Detail and Minimal Institutional Visual Style.
   Standard exposes more operating context; Advanced exposes audit details;
   Custom selects categories while retaining mandatory blockers.
3. Choose a Sigma Level Preset independently of the dashboard or visual style.
   Core = 1/2/3σ; Execution adds 0.50/1.50σ; Full includes all ten magnitudes;
   Custom Major controls a subset of the five Execution magnitudes.
4. Chart Level Scope affects ATM lines only. Nearest Pair selects the two closest
   enabled ATM levels (possibly both on one side); Within Distance may show none.
   VIX1D/VIX, dashboard numbers and alerts do not inherit this filter.
5. Level Label Content supports Off, Sigma + Price, Sigma + Distance, and
   Sigma + Price + Distance. Anchor distance is signed; optional ΔPx means
   level minus current price and annotates at most two surviving labels.
6. Key Levels labels Anchor, enabled 1/2/3σ and references. All Enabled labels
   eligible distinct levels. Nearest Only selects at most two labels globally,
   unlike the ATM-only line scope. Eight lanes preserve exact y prices; they
   reduce clutter but cannot guarantee no pixel overlap.
7. Sigma Zone Fill supports Off, Balance, Through 1σ, Through 2σ and Full Map.
   Zones require valid ATM geometry but do not force lines or depend on the
   line mask. Custom changes family styling, not arbitrary legacy per-level styles.

Operational state is always descriptive:

| State | Meaning / action |
|---|---|
| READY | Selected components are usable under current checks; no on-chart badge. |
| REVIEW | Valid geometry remains; inspect a warning or manual attestation. |
| PARTIAL | Use only valid selected components; unavailable components are hidden. |
| WAITING | Required timing/data is not ready; waiting geometry is hidden. |
| INVALID | Resolve blockers before relying on the affected map. |

The badge shows WAITING/REVIEW only in Warnings & Errors, and PARTIAL/INVALID
in either non-Off status mode. It follows the last bar and moves below it when
an enabled dashboard is at the top. Hiding the dashboard does not hide the badge.
IV capture-age and Call/Put-divergence diagnostics are warning-only; they do not
alter calculations or alert eligibility. Preset text uses theme-safe colors;
Custom line colors still need manual contrast review.

## Supported chart and anchor contexts

The indicator deliberately fails closed when a chart cannot provide a trustworthy automatic price anchor.

| Context | Automatic Anchor | Manual Anchor | Result |
|---|---:|---:|---|
| Standard time-based intraday chart | Supported | Supported | Uses the configured RTH and premarket sessions |
| Standard exact `1D` chart | Supported | Supported | Uses only confirmed daily bars under TradingView's exchange-defined daily semantics |
| Multi-day, weekly, or monthly chart | Unsupported | Supported | Manual ATM maps remain available, but Next Session VIX/VIX1D finalization reports `UNSUPPORTED NEXT-SESSION FINALIZATION TF` |
| Tick chart | Unsupported | Supported | Manual ATM maps can remain available; Next Session VIX/VIX1D finalization reports `UNSUPPORTED NEXT-SESSION FINALIZATION TF`, and the CBOE source timeframe can also be incompatible |
| Non-standard charts such as Heikin Ashi, Renko, Kagi, Line Break, Point & Figure, or Range | Unsupported | Unsupported | Reports `NON-STANDARD CHART UNSUPPORTED` and suppresses maps, metrics, and alerts |

For futures and other extended-session instruments, Automatic Anchor uses only the configured cash RTH window on intraday charts. On exact `1D` charts, Pine exposes exchange-defined daily bars rather than intraday session boundaries, so use an aligned intraday chart or an explicit Manual Anchor when cash-session identity must be verified.

Manual Anchor changes only the price anchor. It cannot make a multi-day, weekly, monthly, or tick chart expose the session-close event required to date and finalize Next Session VIX/VIX1D observations. Those CBOE maps therefore fail closed on such timeframes instead of waiting indefinitely; an independently valid ATM map is not suppressed.

## Core calculation

All calculations retain full floating-point precision. Rounding is applied only when values are displayed.

### Direct Daily ATM IV

Use this mode when a broker supplies daily Call and Put IV percentages:

```text
Daily ATM IV % = (Call Daily IV % + Put Daily IV %) / 2
Daily ATM IV decimal = Daily ATM IV % / 100
1 sigma points = Anchor x Daily ATM IV decimal
```

### Annualized ATM IV

Use this mode when a broker supplies annualized Call and Put IV percentages. Each leg is converted before averaging:

```text
Call Daily IV % = Call Annual IV % / sqrt(Trading Days Per Year)
Put Daily IV % = Put Annual IV % / sqrt(Trading Days Per Year)
Daily ATM IV % = (Call Daily IV % + Put Daily IV %) / 2
```

The default is 252 trading days. Direct Daily ATM IV ignores this conversion input.

### ATM Straddle Mid (pts)

Use this mode for fast 0DTE/1DTE workflows when entering the combined ATM Call + Put mid price directly in index points without broker day-count conversion:

```text
1 sigma points = ATM Straddle Mid (pts) x sqrt(pi / 2)
Daily ATM IV % = (1 sigma points / Anchor) x 100
```

This mode is symmetric by definition, disables Call/Put divergence warnings, and validates the derived daily IV percentage against `Maximum Daily ATM IV (%)` once a valid Anchor is available.

### Quick expiration presets

`Expiration Preset` defaults to **Custom (YYYY-MM-DD)** and also offers **0DTE (Session Date)** and **1DTE (Next Weekday)** inline beside the manual date input. Weekday presets automatically skip Saturday and Sunday (and advance one extra weekday in **Next Session** mode); switch to **Custom (YYYY-MM-DD)** on exchange holidays because Pine cannot query exchange holiday schedules.

### Symmetric and asymmetric ATM maps

- **Symmetric** uses the Call/Put daily-IV average above and below the anchor.
- **Asymmetric** uses Call Daily IV above the anchor and Put Daily IV below it. This is a descriptive distance model, not an exact probability distribution.

### Sigma projection model (`CC-A05`)

- **Linear** (default) projects `Anchor ± (1σ × m)` and matches `1.5.4` bit-for-bit.
- **Log-Normal (exp)** projects `Anchor × exp(+σ × m)` above and `Anchor × exp(-σ × m)` below across ATM, VIX1D, and VIX maps, preserving strictly positive lower tails and geometric symmetry (`upper × lower = Anchor²`) under elevated volatility, and evaluates `currentSigmaPosition` via `ln(close / Anchor) / σ`.

### Non-blocking capture-drift and 0DTE intraday RTH diagnostics (`CC-A05`)

- `ANCHOR_CAPTURE_DRIFT` (warning-only) fires when **Underlying at IV Capture** diverges from the active Anchor by more than **Anchor/Capture Drift Limit (%)** (default `0.75%`), helping catch overnight gaps or midday spot shifts without altering map geometry or alerts.
- `INTRADAY_RTH_ALIGNMENT` (informational disclosure) surfaces remaining minutes to the configured RTH close (default `16:00 ET`) and the remaining-time factor `√(t/T)` during `0DTE` Current Session RTH bars without altering `READY` status or validity gates.

### VIX1D and VIX references

TradingView's VIX1D and VIX values are annualized percentages, but Cboe uses different annualization bases for the two indices:

```text
VIX1D business-day decimal = (VIX1D value / 100) / sqrt(252)
VIX calendar-day decimal   = (VIX value / 100) / sqrt(365)
1 sigma points = Anchor x Daily volatility decimal
```

The VIX1D basis follows Cboe's business-year/business-minute methodology. The VIX basis follows Cboe's calendar-year/calendar-minute methodology and is displayed as **VIX Calendar-Day Equivalent** for VIX price levels and the VIX movement-metric denominator. For cross-horizon relative-volatility comparisons (`ATM / VIX` ratio and spread, and `VIX1D / VIX` ratio), VIX is normalized onto the same 252-business-day basis (`(VIX value / 100) / sqrt(252)`) so a flat annualized volatility structure resolves to `1.00x` and `0.0000%` spread without a business-vs-calendar time-unit bias. VIX1D and VIX are market-wide SPX volatility references; for unrelated instruments they are context proxies, not the instrument's own implied volatility.

## Sessions and map modes

- **Current Session** uses the previous confirmed configured-session close.
- **Next Session** captures the current configured-session final close and keeps it fixed while preparing the following session's map.
- The configured premarket session drives rollover preparation. Exchange-specific premarket flags are not mixed into this state model.
- The early-close fallback accepts an exchange-designated last regular bar only when that bar opened inside configured RTH and its actual close did not exceed the configured RTH end.
- Session dates and required CBOE final dates are derived from actual bar close timestamps, which avoids overnight-opening-date errors.

## CBOE data and freshness

The **CBOE Source Timeframe** can be 1, 3, or 5 minutes and must be less than or equal to the chart timeframe. Both VIX requests use `lookahead_off` and are conditionally gated on active VIX or VIX1D consumers (`Show VIX/VIX1D Reference Map` or matching `Movement Metric Reference`) under Pine v6 dynamic requests (`CC-A04`) so unused CBOE series incur zero fetch overhead.

For a Next Session VIX/VIX1D map, the configured CBOE final time must fall exactly on the selected source-timeframe grid. The default 16:15 New York final aligns with 1-, 3-, and 5-minute sources. A misaligned configuration reports `CBOE FINAL TIME MISALIGNED` instead of waiting indefinitely or using a neighboring value.

When VIX1D and VIX are both enabled, their observations must be strictly timestamp-matched. The default cross-source skew tolerance is zero minutes and is independent from the larger freshness buffer, which classifies the age of each observation but never relaxes pair alignment.

Pine cannot inspect the user's CBOE entitlement. **Real-Time** and **Delayed** are user declarations; **Auto** is only a timestamp-based best effort. Current Session can use the latest available observation. Next Session requires the exact configured final source observation and the declared delay/catch-up window.

The verified default symbols are `CBOE:VIX1D` and `CBOE:VIX`. Custom symbols remain usable and do not change the formulas, but the dashboard labels them `CUSTOM SOURCE — VERIFY ANNUALIZED % UNITS`; their values must use annualized percentage units compatible with the selected VIX1D or VIX conversion before the levels can be treated as comparable.

Missing or invalid CBOE data does not block an otherwise valid ATM map. It blocks only the affected CBOE map and any comparison that depends on it.

## Contract metadata and comparison confidence

- Daily IV inputs must be positive and at or below the configured sanity ceiling.
- Expiration must be entered as `YYYY-MM-DD` and must be valid for the selected map mode.
- On an open realtime bar, expiration validation uses the current New York calendar date rather than the bar's future scheduled close. Confirmed historical bars use their own close date, while a prepared Next Session map retains its captured RTH close date.
- ATM Strike is optional. If supplied, it requires a valid snapshot reference and must fall inside the configured distance threshold.
- The expiration and current-snapshot checkboxes are user attestations; Pine cannot independently verify manually entered broker data.
- The relative-volatility comparison turns green only when numeric ATM inputs, expiration, any supplied strike, timing/freshness, CBOE source alignment, user attestations, and context-threshold ordering are all acceptable.

## Data and validation statuses

Important fail-closed or warning states include:

- `NON-STANDARD CHART UNSUPPORTED`
- `UNSUPPORTED ANCHOR TIMEFRAME`
- `UNSUPPORTED NEXT-SESSION FINALIZATION TF`
- `WAITING FOR RTH CLOSE`
- `INVALID ANCHOR`
- `CHECK IV INPUTS`
- `INCOMPATIBLE CBOE SOURCE TF`
- `CBOE FINAL TIME MISALIGNED`
- `WAITING FOR POST-FINAL HOST BAR`
- `WAITING FOR FINAL CBOE DATA`
- `VIX1D DATA UNAVAILABLE` or `VIX DATA UNAVAILABLE`
- `CHECK EXPIRATION`
- `IV SNAPSHOT REFERENCE REQUIRED` or `CHECK ATM STRIKE`
- `CHECK CONTEXT THRESHOLDS`
- `CBOE DATA STALE` or `CBOE DATA DELAYED`
- `CUSTOM SOURCE — VERIFY ANNUALIZED % UNITS`

Freshness is reported separately as current, expected delay, stale, final, historical/unverified, unavailable, or invalid source timeframe. Unavailable data remains unavailable; the indicator does not forward-fill, fabricate, or silently substitute an adjacent CBOE final.

## Local verification

Run the complete local suite from the repository root:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
```

Regenerate derived sources after changing the canonical file:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1
```

Check for drift without modifying files:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1 -Check
```

The local suite verifies UTF-8, Pine v6 metadata, formula contracts, session and timeframe state models, strict CBOE pair alignment, request/lookahead counts, alert counts, typed `na`, delimiter balance, bounded drawings, documentation, generated-file equivalence, and an actual non-mutating synchronization-script run.

## TradingView validation boundary

Local static checks do not prove Pine compilation, live market-feed behavior, chart rendering, Bar Replay behavior, or alert delivery. Before advancing the public version, complete and record:

1. TradingView compilation in the Pine Editor.
2. Standard-chart visual checks on representative SPX/SPY intraday and exact `1D` timeframes.
3. RTH-only and extended-hours rollover checks.
4. Non-standard, tick, multi-day, weekly, and monthly fail-closed checks.
5. Next Session finalization checks for each enabled CBOE source timeframe.
6. Alert checks after recreating TradingView alerts for the compiled script version.

The public version number is advanced only after the requested TradingView compilation and visual checks are confirmed.

Historical 1.5.4 browser evidence is in [`docs/validation/tradingview-2026-08-23.md`](docs/validation/tradingview-2026-08-23.md).
The [RC ledger](docs/validation/ui-overhaul-2.0.0.md) separately records preliminary
earlier RC observations and the still-unverified current label/badge source.
Neither historical result proves compilation or runtime acceptance of a new hash.

## Documentation & AI Agent Handoff

Any contributor or AI agent working in this repository should start from these files:

| File | Purpose |
|---|---|
| [`AGENTS.md`](AGENTS.md) | Canonical repository workflow rules, source ownership, validation commands, and approval gates for all AI agents. |
| [`CLAUDE.md`](CLAUDE.md) | Short entrypoint for Claude Code / compatible tools referencing `AGENTS.md` and `MEMORY.md`. |
| [`MEMORY.md`](MEMORY.md) | Portable in-repo memory: current snapshot (`SRC-RC5-T14`), accepted decisions (`CU-A01`, `DP-A01`, `CC-A02`–`CC-A05`), engineering lessons, and open gates. |
| [`UI_UX_OVERHAUL_CAPABILITY_MAP.md`](UI_UX_OVERHAUL_CAPABILITY_MAP.md) | Parent capability map linking the seven `SPEC-*.md` modules. |
| [`SPEC-compatibility-contract.md`](SPEC-compatibility-contract.md) | Frozen mathematical, anchor, session, CBOE, alert, and resource invariants plus amendments. |
| [`SPEC-input-experience.md`](SPEC-input-experience.md) | Ten-group Inputs architecture, inline rows, active dependencies, and tooltips. |
| [`SPEC-validation-status.md`](SPEC-validation-status.md) | 34-code diagnostic catalog, aggregate states, and warning-only rules. |
| [`SPEC-display-presets.md`](SPEC-display-presets.md) | Dashboard detail modes, magnitude presets, zone modes, and theme palettes. |
| [`SPEC-dashboard-ui.md`](SPEC-dashboard-ui.md) | Bounded 3 × 60 table structure, row grammar, and semantic palettes. |
| [`SPEC-chart-ui.md`](SPEC-chart-ui.md) | Line/zone/label plans, 8-lane layout, Nearest Only, and adaptive status badge. |
| [`SPEC-verification-migration.md`](SPEC-verification-migration.md) | Gate definitions (`G0`–`G11`), runtime procedures, and release checklist. |
| [`CHANGELOG.md`](CHANGELOG.md) | Human-readable summary of changes from `1.3.0` through `2.0.0-rc.5`. |
| [`docs/MIGRATION-1.5.4-TO-2.0.0.md`](docs/MIGRATION-1.5.4-TO-2.0.0.md) | Manual migration guide, semantic identifier mapping, and eight migration personas. |
| [`docs/validation/ui-overhaul-2.0.0.md`](docs/validation/ui-overhaul-2.0.0.md) | Exact-source evidence ledger (`G0`–`G11` and append-only observation log). |
| [`docs/validation/ui-overhaul-2.0.0-traceability.md`](docs/validation/ui-overhaul-2.0.0-traceability.md) | Criterion-level coverage map connecting all 137 criteria to tests or runtime scenarios. |

## License and risk notice

The Pine source header identifies the project as MIT licensed. Market data can be delayed, unavailable, or entitlement-dependent. Verify broker IV units, expiration, strike, underlying snapshot, sessions, and timezone before using any displayed level in a trading decision.
