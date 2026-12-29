# Specification: compatibility-contract

**Status:** Approved — 4 Sep 2026\
**Module ID:** `compatibility-contract`\
**Parent:** [`UI_UX_OVERHAUL_CAPABILITY_MAP.md`](UI_UX_OVERHAUL_CAPABILITY_MAP.md)\
**Baseline release:** 1.5.4\
**Prepared:** 4 Sep 2026

**Approval record:** The user approved this specification on 4 Sep 2026. Its frozen contracts now govern all downstream UI/UX specifications unless an explicit amendment is separately approved.

**Amendment record:** `CU-A01` was approved on 4 Sep 2026 through [SPEC-chart-ui.md](SPEC-chart-ui.md). It permits one additional persistent label exclusively for the on-chart status badge in the successor UI build; declared limits and all other resource contracts remain unchanged. `CC-A02` was approved on 26 Dec 2026 for `2.0.0-rc.2`: while the VIX reference price map and VIX movement-metric denominator retain the `sqrt(365)` calendar-day equivalent (`VIX_CALENDAR_DAYS`), cross-horizon relative-volatility comparisons (`atmVixRatio`, `vix1dVixRatio`, and `atmVixSpreadPct`) normalize VIX onto the homogeneous `sqrt(252)` business-day basis (`VIX1D_BUSINESS_DAYS`) so flat annualized volatility resolves to `1.00×` and `0.0000%` spread instead of a `sqrt(365 / 252)` (`≈ 1.2035×`) time-unit bias. `CC-A03` was approved on 28 Dec 2026 for `2.0.0-rc.3`: adds a symmetric `ATM Straddle Mid (pts)` input method (`1σ = Straddle Mid × sqrt(π / 2)`, `Daily ATM IV % = (1σ / Anchor) × 100`) and quick `0DTE (Session Date)` / `1DTE (Next Weekday)` expiration presets alongside `Custom (YYYY-MM-DD)` while preserving the ten-row Quick Setup layout, existing defaults, fail-closed guards, and drawing/request/alert budgets. `CC-A04` was approved on 28 Dec 2026 for `2.0.0-rc.4`: permits behavior-preserving engine optimizations inside the CBOE/session layer — gating each of the two `request.security()` calls on its active consumers (`showVixMap or consumptionReference == CONSUMPTION_VIX`, `showVix1dMap or consumptionReference == CONSUMPTION_VIX1D`) under Pine v6 dynamic requests, caching `configuredFinalTimestamp` and `automaticRthEndTimestamp` once per calendar day, and initializing constant session/timeframe/symbol/expiration parses once with `var` — without altering any calculated value, timestamp, validity gate, or resource budget. `CC-A05` was approved on 29 Dec 2026 for `2.0.0-rc.5`: adds an optional `Sigma Projection Model` (`Linear` default preserving bit-for-bit 1.5.4 pricing, or `Log-Normal (exp)` projecting `Anchor × exp(±σ × m)` with log-return `currentSigmaPosition = ln(close / Anchor) / σ`) plus two non-blocking diagnostics (`ANCHOR_CAPTURE_DRIFT` warning when `Underlying at IV Capture` diverges from Anchor above `Anchor/Capture Drift Limit (%)`, and `INTRADAY_RTH_ALIGNMENT` informational 0DTE remaining-RTH `√(t/T)` disclosure), expanding the input surface to 110 calls (86 rendered rows, Quick Setup unchanged at 10 rows) and the diagnostic catalog to 34 stable codes without modifying default geometry, validity gates, request counts, or alert contracts.

## 1. Purpose

Establish the non-negotiable behavioral baseline for the UI/UX overhaul before any interface code is changed. This specification separates presentation freedoms from calculation, timing, validation, request, alert, and resource contracts that must not drift accidentally.

Approval of this specification authorizes preparation of `SPEC-input-experience.md`. It does not authorize Pine implementation, publication, alert recreation, or release.

## 2. Scope

### In scope

- Record the exact 1.5.4 working-tree source used as the behavioral reference.
- Define frozen mathematical, anchor, session, CBOE, validity, alert, and resource invariants.
- Define which interface changes are permitted without changing those invariants.
- Define regression scenarios and evidence gates for future implementation.
- Preserve canonical-source and generated-variant ownership.

### Out of scope

- Input names, group layouts, tooltips, presets, and detailed defaults.
- New validation-status wording, severity presentation, or dashboard hierarchy.
- Dashboard dimensions, chart styling, and visual tokens.
- Pine implementation or test changes.
- TradingView publication or live-alert operations.
- P2/P3 functionality.

## 3. Baseline identity

The current repository working tree, not an older historical note or Git `HEAD`, is the source of truth for this contract.

| Artifact | Lines | Bytes | SHA-256 |
|---|---:|---:|---|
| `SPX_Implied_Sigma_Map.pine` | 1,883 | 119,150 | `53AC9A0B241E19EFD70554269CB467B547F30B09DC787823DB9A221EF141C4A8` |
| `Implied_Sigma_Map_Commented.pine` | 1,883 | 119,150 | `53AC9A0B241E19EFD70554269CB467B547F30B09DC787823DB9A221EF141C4A8` |
| `Implied_Sigma_Map_Compact.pine` | 1,548 | 109,267 | `7F74193D59CF289C5F19DF8E1E2F6D068DE4349B04224C58DC5A6B608273DB46` |

Baseline metadata and local evidence:

- Pine version: v6.
- Indicator version: 1.5.4 in both source header and dashboard metadata.
- Canonical source: `SPX_Implied_Sigma_Map.pine`.
- Local regression result at specification preparation: 23 passed, 0 failed.
- Variant synchronization result at specification preparation: synchronized.

The hashes identify the reference snapshot. Future approved UI edits will change them; post-change equality with these full-file hashes is not an acceptance criterion. Behavioral equivalence is established by the contracts and regression scenarios below.

## 4. Frozen behavioral contracts

### 4.1 ATM IV mathematics

The following calculations are immutable:

```text
Direct Call Daily IV % = entered Call Daily IV %
Direct Put Daily IV %  = entered Put Daily IV %

Annualized Call Daily IV % = entered Call Annual IV % / sqrt(Trading Days Per Year)
Annualized Put Daily IV %  = entered Put Annual IV % / sqrt(Trading Days Per Year)

Straddle 1σ points (CC-A03) = entered ATM Straddle Mid (pts) × sqrt(π / 2)
Straddle Daily ATM IV %     = (Straddle 1σ points / Anchor) × 100

Average Daily ATM IV % = (Call Daily IV % + Put Daily IV %) / 2
Average Daily ATM IV decimal = Average Daily ATM IV % / 100
```

For a sigma multiplier `m`:

```text
Symmetric upper distance = Anchor × Average Daily ATM IV decimal × m
Symmetric lower distance = Anchor × Average Daily ATM IV decimal × m

Asymmetric upper distance = Anchor × Call Daily IV decimal × m
Asymmetric lower distance = Anchor × Put Daily IV decimal × m

Upper level = Anchor + upper distance
Lower level = Anchor - lower distance
```

Additional invariants:

- Calculations retain full precision until display formatting.
- Relative-volatility comparisons use the symmetric Call/Put average even when chart geometry is asymmetric.
- The supported sigma set remains `0.25, 0.50, 0.75, 1.00, 1.25, 1.50, 1.75, 2.00, 2.50, 3.00`. Presets may hide levels but may not redefine their values.
- Daily IV inputs must remain positive and at or below the configured sanity ceiling before the ATM map is valid.
- Under `CC-A03`, `ATM Straddle Mid (pts)` is symmetric by definition, disables Call/Put IV divergence warnings, and validates the derived daily ATM IV percentage against `Maximum Daily ATM IV (%)` once a valid Anchor is resolved.
- Under `CC-A03`, `Expiration Preset` defaults to `Custom (YYYY-MM-DD)` (preserving manual behavior). `0DTE (Session Date)` resolves to the active session reference date in Current Session or the next weekday in Next Session; `1DTE (Next Weekday)` advances one weekday past the active session date (or two weekdays in Next Session) using noon-anchored calendar arithmetic for DST safety. Exchange holidays remain a manual responsibility via `Custom (YYYY-MM-DD)`.
- Under `CC-A05`, `Sigma Projection Model` defaults to `Linear` (`Anchor ± 1σ × m`, bit-for-bit identical to 1.5.4). Selecting `Log-Normal (exp)` projects all ATM, VIX1D, and VIX levels geometrically via `Anchor × exp(+σ × m)` and `Anchor × exp(-σ × m)` (preserving positive lower bounds under elevated volatility) and evaluates `currentSigmaPosition` via `ln(close / Anchor) / σ` so `±1.00σ` matches the log-normal bands exactly.
- Under `CC-A05`, `ANCHOR_CAPTURE_DRIFT` (warning-only) and `INTRADAY_RTH_ALIGNMENT` (informational 0DTE remaining-RTH `√(t/T)` disclosure) obey the warning-only boundary and never alter geometry, source selection, `mapIsValid`, `comparisonAcceptable`, or alert eligibility.

### 4.2 VIX1D and VIX mathematics

The source-specific conventions are immutable:

```text
VIX1D daily decimal = (VIX1D value / 100) / sqrt(252)
VIX daily decimal   = (VIX value / 100) / sqrt(365)
Reference 1σ points = Anchor × corresponding daily decimal
```

- VIX1D remains a one-business-day equivalent using 252.
- VIX remains a calendar-day equivalent using 365 for its price-level map and VIX Calendar-Day Equivalent movement reference.
- Under approved amendment `CC-A02` (`2.0.0-rc.2`), cross-horizon relative-volatility ratios and spreads (`ATM / VIX`, `VIX1D / VIX`, and `atmVixSpreadPct`) normalize VIX to a one-business-day equivalent `(VIX value / 100) / sqrt(252)` so comparisons against business-day ATM IV and VIX1D share one time basis.
- Custom symbols never silently acquire verified Cboe units; they remain explicitly user-verified annualized-percentage sources.
- Missing, invalid, or misaligned source data produces unavailable affected outputs rather than fabricated or index-paired values. A Current Session fallback may reuse the latest confirmed observation only with its original source timestamp and freshness state; it cannot be relabeled as a new observation or used as an exact Next Session final.

### 4.3 Anchor and session semantics

- `chart.is_standard` remains the top-level chart-context guard.
- Automatic anchors support time-based intraday charts excluding ticks, plus exact `1D` charts only.
- Current Session automatic mode resolves to the previous confirmed configured-session close.
- Next Session automatic mode captures the current configured-session final RTH close and keeps that anchor fixed for the prepared session.
- Intraday RTH identity remains tied to the configured session and timezone.
- The early-close fallback may accept only a confirmed exchange-designated last regular bar whose actual close does not exceed the configured RTH end.
- The configured premarket session drives rollover; exchange premarket flags are not substituted.
- Exact daily charts use confirmed exchange-defined daily bars. Multi-day, weekly, monthly, and tick charts do not silently become daily anchors.
- Manual Anchor is allowed only on standard charts. It changes the price anchor but does not manufacture the session-close event required for Next Session CBOE finalization.
- Non-standard charts fail closed for automatic and manual modes, maps, dependent metrics, and alerts.

### 4.4 CBOE acquisition and temporal semantics

- The script retains exactly two `request.security()` calls: one for VIX and one for VIX1D.
- Both requests retain `gaps_off`, explicit `lookahead_off`, and invalid-symbol handling.
- No `lookahead_on`, index pairing, relabeling of a carried observation as current, substitution for a missing exact final, or request expansion is permitted.
- CBOE source timeframes remain limited to 1, 3, or 5 minutes and must be less than or equal to the chart timeframe.
- Next Session finalization remains available only on supported intraday time bars or exact `1D` charts.
- The configured final time must align exactly with the selected source-timeframe grid.
- Current Session may use the latest live observation, falling back to the latest confirmed observation when the live value is unavailable.
- Next Session consumes only the exact final observation for the prepared session after its entitlement-dependent eligibility time.
- When both VIX and VIX1D are selected, source timestamps must match exactly. The cross-source tolerance remains zero minutes and remains independent from freshness tolerance.
- Feed mode is a user declaration. Auto remains a timestamp-based best effort and must not be presented as verified entitlement.
- An unavailable or invalid CBOE component must not suppress an independently valid ATM map.

### 4.5 Validity and comparison boundaries

Presentation may consolidate or restyle statuses, but the underlying truth conditions and their effects remain frozen.

| Condition | Frozen effect |
|---|---|
| Non-standard chart | All maps, dependent metrics, and alerts fail closed. |
| Invalid or unavailable Anchor | All price-map geometry is unavailable. |
| Invalid ATM IV inputs | ATM map and ATM-dependent comparisons are unavailable; independently valid CBOE maps remain eligible. |
| Invalid or unavailable VIX/VIX1D observation | Only the affected CBOE map and its dependent comparisons are unavailable. |
| Incompatible CBOE source timeframe | Selected CBOE maps fail closed; an independently valid ATM map remains eligible. |
| Unsupported Next Session CBOE finalization timeframe | Selected Next Session CBOE maps fail closed; Manual Anchor does not override the limitation. |
| Misaligned CBOE final time | Selected Next Session CBOE maps fail closed. |
| VIX/VIX1D timestamp mismatch | Cross-source comparison is unacceptable; observations are not paired by array index or nearest timestamp. |
| Missing or invalid expiration | ATM geometry remains eligible, but comparison confidence is not acceptable. |
| ATM Strike not supplied | Allowed; it is not silently inferred. |
| ATM Strike supplied without a valid explicit reference, or outside tolerance | ATM geometry remains eligible, but comparison confidence is not acceptable. |
| Expiration/current-snapshot attestations absent | Geometry remains eligible, but comparison timing remains unverified. |
| Invalid context-threshold ordering | Context classification and comparison confidence are unavailable; map geometry is unaffected. |
| Custom VIX/VIX1D source | Its map may remain usable with a visible unit warning; comparison confidence is not acceptable. |

Overall map validity remains component-based: a valid Anchor, at least one enabled map, and at least one independently valid enabled map. A presentation redesign may replace the current single-message priority chain only if it exposes every actionable active condition without changing these gates.

New diagnostics proposed by later modules are warning-only by default. Any proposal to make one affect geometry, source selection, `mapIsValid`, `comparisonAcceptable`, or alert eligibility requires an explicit amendment to this specification and separate approval.

### 4.6 Alert contract

The public alert surface remains exactly ten conditions:

1. `Price Crossed Above +0.50σ`
2. `Price Crossed Below -0.50σ`
3. `Price Crossed Above +1σ`
4. `Price Crossed Below -1σ`
5. `Price Crossed Above +1.50σ`
6. `Price Crossed Below -1.50σ`
7. `Price Crossed Above +2σ`
8. `Price Crossed Below -2σ`
9. `Price Re-entered Below +1σ`
10. `Price Re-entered Above -1σ`

Their direction, numerical thresholds, titles, messages, and Bar Close/Intrabar semantics remain unchanged. Alert eligibility continues to require a standard chart, an enabled and valid ATM map, an eligible session, the selected confirmation rule, and suppression during reset or anchor-transition bars.

Any alert-title or script-identity change that would require TradingView alert recreation belongs to `verification-migration` and requires explicit approval.

### 4.7 Request, drawing, and persistence budgets

| Resource | Baseline | Contract |
|---|---:|---|
| `request.security()` | 2 | Exactly 2; no additional data requests. |
| `alertcondition()` | 10 | Exactly 10 with the public contract above. |
| Persistent tables | 1 table, currently 2 × 60 | Exactly 1 persistent table; dimensions may change only within the approved dashboard specification. |
| Declared lines | 70 maximum | Must not exceed 70. |
| Declared labels | 70 maximum | Must not exceed 70. |
| Declared boxes | 12 maximum | Must not exceed 12. |
| Allocated inventory | Baseline 1.5.4: 65 lines, 65 labels, 9 boxes | Successor UI target under `CU-A01`: exactly 65 lines, 66 labels, 9 boxes. The 66th label is exclusively the status badge; no other expansion is authorized. |

- Persistent objects continue to be created once and updated on the last bar.
- Drawings remain bounded; `extend.right` is prohibited.
- Presets control visibility, not repeated allocation or deletion on every bar.

#### 4.7.1 Approved amendment `CU-A01`

`CU-A01` was approved on 4 Sep 2026 and is intentionally narrow:

- The 1.5.4 baseline remains 65 lines, 65 labels, and 9 boxes.
- The successor UI build must allocate exactly 65 lines, 66 labels, and 9 boxes.
- The additional label is reserved exclusively for the single on-chart status badge defined by `SPEC-chart-ui.md`.
- Declared maxima remain 70 lines, 70 labels, and 12 boxes.
- The amendment does not authorize another table, request, alert, line, box, or any unbounded drawing behavior.
- Before successor implementation begins, resource tests must distinguish the 1.5.4 baseline from the successor UI source so the approved extra label does not make the frozen baseline appear nonconforming.
- Inactive objects must be hidden or reused deterministically without stale visible remnants.

### 4.8 Source ownership and generated variants

- `SPX_Implied_Sigma_Map.pine` is the only hand-edited Pine source.
- `Implied_Sigma_Map_Commented.pine` and `Implied_Sigma_Map_Compact.pine` remain generated artifacts.
- After every canonical Pine change, variants are regenerated and executable Pine must be identical across all three files.
- The synchronization check must remain deterministic and non-mutating under `-Check`.

## 5. Permitted UI extension surface

The later UI modules may change:

- input titles, groups, order, tooltips, `inline`, `active`, and `display` properties;
- presentation defaults and named display presets;
- dashboard columns, row hierarchy, wording, typography, spacing, and theme-aware colors within one persistent table;
- line, label, zone, and badge styling within the frozen budgets;
- which existing levels are visible under each preset;
- additive diagnostics derived from explicit user inputs or already available values, provided they obey the warning-only default above; and
- version metadata required for an approved release.

They may not change without a separately approved amendment:

- any formula or annualization basis;
- Anchor resolution or rollover state;
- CBOE request count, source-selection timing, lookahead, finalization, or pairing;
- existing map-validity, comparison-validity, or alert gates;
- alert thresholds, direction, titles, or messages;
- custom-source unit assumptions;
- fail-closed behavior; or
- canonical/generated source ownership.

## 6. Regression requirements

### CC-001 — Baseline traceability

Every implementation validation record must identify the exact canonical source by version, line count, and SHA-256. The record must state whether it tests the 1.5.4 baseline or a successor UI build.

### CC-002 — Numeric golden cases

Automated regression must reproduce at minimum:

| Case | Inputs | Expected result |
|---|---|---|
| Direct symmetric ATM | Anchor `7745.06`; Call `0.9491%`; Put `0.9376%` | Average `0.94335%`; 1σ `73.06302351` points before display rounding. |
| Annualized ATM | Call `15%`; Put `17%`; 252 trading days | Daily average equals `16 / sqrt(252)` percent before display rounding. |
| VIX1D | Anchor `7674.10`; VIX1D `10.00` | Daily decimal `0.0062994079`; 1σ approximately `48.3423` points. |
| VIX | Anchor `7674.10`; VIX `15.13` | Daily decimal `0.0079194039`; 1σ approximately `60.7743` points. |

Numeric calculation tolerances remain at or below `1e-7` for IV conversions and `1e-4` points for golden sigma calculations. Display rounding is evaluated separately.

### CC-003 — Context and gating matrix

Automated contracts and TradingView checks together must cover:

- standard intraday Automatic Current Session;
- standard intraday Automatic Next Session;
- standard exact `1D` Automatic mode;
- multi-day, weekly, monthly, and tick limitations;
- Manual Anchor on a standard unsupported-automatic timeframe;
- at least one non-standard chart that fails closed;
- a CBOE source timeframe above the chart timeframe;
- a misaligned CBOE final time;
- unavailable VIX with a still-valid ATM map;
- unavailable VIX1D with a still-valid ATM map;
- exact and mismatched VIX/VIX1D timestamps; and
- expiration, strike-reference, attestation, custom-source, and invalid-threshold warning paths.

Unavailable TradingView plan capabilities must be recorded as unverified, never converted to a pass.

### CC-004 — Topology and resource regression

The local suite must fail if a future change:

- changes the exact two-request topology;
- introduces `lookahead_on`;
- changes the ten-alert public surface;
- creates more than one table;
- exceeds 70 lines, 70 labels, or 12 boxes;
- exceeds the approved allocated inventory for the source class under test: 65/65/9 for baseline 1.5.4, or exactly 65/66/9 for the successor UI build under `CU-A01`;
- repurposes the `CU-A01` label for anything other than the single status badge;
- introduces unbounded drawings; or
- causes generated executable Pine to drift from the canonical source.

### CC-005 — Presentation-only equivalence

For identical semantic input values, a successor UI build must produce the same underlying Anchor, daily IV values, sigma distances, price levels, selected CBOE observations, component-validity flags, comparison acceptability, and alert booleans as the 1.5.4 baseline.

Visual position, wording, color, hidden rows, and formatting may differ according to approved UI specifications. A screenshot alone cannot prove numerical equivalence.

## 7. Verification evidence gates

The following gates remain independent and must be reported separately for the exact source under test:

1. **Static contract:** synchronization check, local regression suite, source fingerprint, delimiter/UTF-8 safety, and diff review.
2. **Pine compilation:** TradingView Pine Editor accepts the exact source without compiler diagnostics.
3. **Visual runtime:** representative dark/light charts and the target dense five-pane workspace render without clipping, overlap, stale objects, or runtime errors.
4. **Replay:** required historical transitions and warnings behave correctly in Bar Replay.
5. **Live market:** any claimed realtime timing behavior is observed during an appropriate open-market/source window.
6. **Alert configuration:** alerts are recreated or verified against the exact compiled version when required.
7. **Alert delivery:** server-side trigger and each claimed delivery channel are observed independently.
8. **Cloud save/publication:** performed only with explicit authorization and never inferred from compilation or chart application.

A waiver, unavailable plan capability, prior-version observation, or successful local test is not evidence for a different gate.

## 8. Deliverables of the future compatibility-contract implementation

Before interface implementation starts, this module must produce:

- regression assertions covering all frozen invariants not already enforced by `tests\Run-Tests.ps1`;
- a machine-checkable baseline or deterministic test fixtures for the numeric golden cases;
- a documented source-fingerprint procedure;
- a reviewed diff showing no Pine behavioral change; and
- passing synchronization and local test results.

No production dependency may be added for these deliverables.

## 9. Approval criteria

Approve this specification only if it correctly identifies:

- the calculations and timing behavior that must remain frozen;
- the component-level fail-closed boundaries;
- the public alert and request topology;
- the persistent-resource ceilings;
- the presentation freedoms available to later modules; and
- the independent evidence required to claim equivalence.

Approval advances documentation to `SPEC-input-experience.md`. Any requested change to a frozen item must be resolved here before downstream specifications are drafted.
