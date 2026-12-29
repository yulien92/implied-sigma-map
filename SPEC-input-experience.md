# Specification: input-experience

**Status:** Approved — 4 Sep 2026\
**Module ID:** input-experience\
**Parent:** [UI_UX_OVERHAUL_CAPABILITY_MAP.md](UI_UX_OVERHAUL_CAPABILITY_MAP.md)\
**Depends on:** [SPEC-compatibility-contract.md](SPEC-compatibility-contract.md) — approved\
**Prepared:** 4 Sep 2026

**Approval record:** The user approved this specification on 4 Sep 2026. Its input inventory, grouping, dependencies, consolidation choices, migration tradeoffs, and warning-only additions now govern downstream UI/UX specifications unless an explicit amendment is separately approved.

**Amendment record:** `DP-A01` was approved on 4 Sep 2026 with `SPEC-display-presets.md`. The shared Sigma Level Preset and its Custom Major controls remain editable whenever any ATM, VIX1D, or VIX volatility map is enabled. `CC-A03` was approved on 28 Dec 2026 for `2.0.0-rc.3`: expands the successor input surface from 106 to 108 calls by pairing `ATM Straddle Mid (pts)` inline with `ATM IV Input Method` (`iv_method`) and pairing `Expiration Preset` inline with `Option Expiration (YYYY-MM-DD)` (`expiration`), keeping Quick Setup at 10 semantic rows and 84 total rendered rows. `CC-A05` was approved on 29 Dec 2026 for `2.0.0-rc.5`: expands the input surface from 108 to 110 calls (86 total rendered rows; Quick Setup unchanged at 10 semantic rows; >=34% reduction vs 1.5.4) by adding `Anchor/Capture Drift Limit (%)` in `06 · Validation & Warnings` and `Sigma Projection Model` in `08 · Advanced Calculation`.

## 1. Objective

Redesign the TradingView Inputs experience around the daily workflow of an intraday or 0DTE index-options trader. A user should be able to configure the session map, manual ATM IV snapshot, expiration, strike context, and primary display without navigating through unrelated styling or data-source controls.

Success means:

- the first group contains the complete daily setup path;
- controls that do not apply are visibly inactive;
- related values share compact inline rows;
- status-line input noise is eliminated;
- advanced controls remain discoverable after the daily groups;
- risky provenance and validation choices are explicit; and
- the calculation, map-validity, request, and alert contracts remain identical to the approved compatibility specification.

This specification defines the input surface only. Downstream specifications own the behavior of display modes, status severities, dashboard rows, and chart rendering.

## 2. Current-state baseline

The 1.5.4 source contains:

| Measure | Current value |
|---|---:|
| Input calls | 131 |
| Input groups | 12 |
| Inputs using inline | 0 |
| Inputs using active | 0 |
| Inputs explicitly using display | 0 |
| Appearance inputs | 43 |
| Sigma-level toggles | 10 |
| Alert controls | 11 |

In the observed TradingView session, traversing the Inputs dialog required roughly six page-height scrolls. Direct and Annualized IV fields, disabled map styles, zone controls, and premarket controls all remained editable even when their parent mode was inactive. Non-boolean/non-color values also populated an oversized status-line legend.

## 3. Assumptions adopted

1. Direct Daily IV is the default daily workflow; Annualized IV remains fully supported.
2. Session, CBOE, advanced calculation, appearance, and alert configuration remain available after the daily groups.
3. TradingView-facing labels remain in English.
4. IV Snapshot Time and Call/Put divergence are additive diagnostics. They do not alter geometry, source selection, map validity, comparison acceptability, or alert eligibility unless SPEC-validation-status later proposes and receives approval for a compatibility amendment.
5. The redesigned input surface belongs to a future major version. Saved v1.5.4 settings are not assumed to migrate automatically.
6. Pine can dim inputs with active but cannot dynamically hide groups or inputs.
7. No separate Configuration Level selector is added. Dashboard detail, visible analytical levels, and visual styling remain distinct concepts.

## 4. Technology and feasibility

| Capability | Classification | Contract |
|---|---|---|
| group, inline, tooltip, active, display | Native Pine v6 | Use directly on input calls. |
| Conditional input visibility | Not available | Use active to dim; never claim controls are hidden. |
| Manual date/time input | Native with limitation | Use input.time; Pine cannot capture broker time automatically. |
| Status-line suppression | Native | Set display = display.none explicitly. |
| Responsive control layout | Not available | Inline rows may wrap when the dialog is narrow. |
| Collapsible sections controlled by Pine | Not available | TradingView owns dialog behavior. |
| Broker option-chain or entitlement detection | Not available | Keep manual provenance and entitlement declarations. |

Official Pine v6 documentation confirms that group and inline organize the Inputs tab, active accepts an input-qualified boolean, display controls status-line/Data Window visibility, and input.time returns a user-entered UNIX timestamp.

## 5. Information architecture

Groups appear in this exact order:

1. **01 · Quick Setup**
2. **02 · Dashboard & Display**
3. **03 · Sigma Map**
4. **04 · Reference Levels**
5. **05 · Labels & Chart**
6. **06 · Validation & Warnings**
7. **07 · CBOE Reference Maps**
8. **08 · Advanced Calculation**
9. **09 · Appearance**
10. **10 · Alerts**

The numeric prefixes are intentional. They keep the workflow stable in TradingView and distinguish daily configuration from advanced inspection.

## 6. Global input rules

### 6.1 Display

- Every input call explicitly declares display = display.none.
- No raw input value appears beside the indicator title by default.
- A later chart or dashboard spec may render a concise status, but it must not re-enable TradingView's complete input-value legend.

### 6.2 Inline layout

- Inline identifiers are stable snake-case strings.
- A row contains at most four compact controls and normally two.
- The right-most input in an inline row owns the combined tooltip because TradingView displays the final tooltip for that row.
- Inputs with long dropdowns or date/time widgets receive their own row.
- Narrow-dialog wrapping is acceptable; semantic order must remain correct when wrapping occurs.

### 6.3 Active dependencies

- A child input is active only while its parent feature or mode can consume it.
- Inactive values remain stored and must not be reset or silently rewritten.
- An active expression may reference only previously declared inputs.
- Dimming changes editability, not calculation semantics.

### 6.4 Naming and units

- Put units in the label: **(%)**, **(minutes)**, **(bars)**, or **(trading days)**.
- Use **IV Capture** for the manual observation event and **Snapshot** only in explanatory text.
- Use **Session Map** for Current/Next, **Anchor Source** for Automatic/Manual, and **ATM IV Input Method** for Direct/Annualized.
- Do not use Buy, Sell, Bullish, Bearish, probability, confidence score, or auto-updating language.

## 7. Input inventory

All tooltips below are normative user-facing text. Unless stated otherwise, the input is visible to all users in its ordered group and uses display.none.

### 7.1 01 · Quick Setup

| Key | Exact label | Type, options, default, limits | Dependency / inline | Tooltip | Migration |
|---|---|---|---|---|---|
| session_map | Session Map | String: Current Session / Next Session; Current Session | — | Current uses the previous confirmed RTH close. Next uses today's confirmed RTH close for the following session. | Renames Map Mode; semantics unchanged. |
| anchor_source | Anchor Source | String: Automatic RTH Close / Manual Price; Automatic RTH Close | Inline anchor | Automatic follows Session Map. Manual uses the price entered beside it. | Renames Anchor Mode; semantics unchanged. |
| manual_anchor | Manual Anchor | Float 0.0; min 0.0; step 0.01 | Active when Anchor Source is Manual Price; inline anchor | Select Automatic RTH Close or Manual Price. A Manual Anchor of zero is invalid and no level is calculated. | Renames Manual Anchor Price; owns row tooltip. |
| iv_method | ATM IV Input Method | String: Direct Daily IV / Annualized IV / ATM Straddle Mid (pts); Direct Daily IV | Inline iv_method | Select broker IV units or enter an ATM straddle mid price in index points (`1σ = Straddle × sqrt(π/2)`). | Extends IV Calculation Method under `CC-A03`. |
| atm_straddle_mid | ATM Straddle Mid (pts) | Float 0.0; min 0.0; step 0.05 | Active for ATM Straddle Mid (pts); inline iv_method | Combined ATM Call + Put mid price in points for the selected expiration. Converted to symmetric `1σ = Straddle × sqrt(π/2)` without day-count distortion; zero is invalid. | New input under `CC-A03`; owns row tooltip. |
| call_daily_iv | Call Daily IV (%) | Float 0.0; min 0.0; step 0.0001 | Active for Direct Daily IV; inline daily_iv | Daily Call IV from the selected ATM contract. Call and Put must use the same strike, expiration, and capture time. | Renames existing input. |
| put_daily_iv | Put Daily IV (%) | Float 0.0; min 0.0; step 0.0001 | Active for Direct Daily IV; inline daily_iv | Daily Call and Put IV from the same ATM strike, expiration, and capture time. Values remain manual until replaced by the user. | Renames existing input; owns row tooltip. |
| call_annual_iv | Call Annualized IV (%) | Float 0.0; min 0.0; step 0.01 | Active for Annualized IV; inline annual_iv | Annualized Call IV. The indicator converts each leg to daily IV before averaging. | Renames existing input. |
| put_annual_iv | Put Annualized IV (%) | Float 0.0; min 0.0; step 0.01 | Active for Annualized IV; inline annual_iv | Annualized Call and Put IV from the same ATM strike, expiration, and capture time. Each leg is divided by the configured square-root trading-day basis. | Renames existing input; owns row tooltip. |
| expiration_mode | Expiration Preset | String: Custom (YYYY-MM-DD) / 0DTE (Session Date) / 1DTE (Next Weekday); Custom (YYYY-MM-DD) | Inline expiration | Choose Custom YYYY-MM-DD or quick 0DTE/1DTE weekday presets. Weekdays skip Saturday/Sunday; use Custom on exchange holidays. | New input under `CC-A03`. |
| expiration | Option Expiration (YYYY-MM-DD) | String empty | Active when Expiration Preset is Custom (YYYY-MM-DD); inline expiration | Expiration belonging to the entered IV or straddle. Pine validates the calendar format and date relationship but cannot query the option chain or exchange holiday rules. | Renames Expiration Date; owns row tooltip. |
| strike_reference | Strike Validation Reference | String: Underlying at IV Capture / Anchor; Underlying at IV Capture | — | Select the price used only to validate ATM-strike distance. Anchor is an explicit convenience and is never an automatic fallback. | Renames IV Snapshot Reference. |
| atm_strike | ATM Strike | Float 0.0; min 0.0; step 0.01 | Inline contract | Strike used for both entered IV values. Zero means not provided and does not change the volatility calculation. | Existing semantic input. |
| capture_underlying | Underlying at IV Capture | Float 0.0; min 0.0; step 0.01 | Active when Strike Validation Reference is Underlying at IV Capture; inline contract | Underlying price observed with the IV capture. It validates strike distance only and never becomes the Anchor implicitly. | Renames Underlying Price at IV Snapshot; owns row tooltip. |
| capture_time | IV Capture Time | Time; default 0/unset | — | Manual date and time when the IV values were captured. Pine cannot read the broker timestamp; zero means missing. | New warning-only input. |
| expiration_attestation | IV Matches Selected Expiration | Bool false | Inline attestations | User attestation only. Pine cannot independently verify the option contract. | Renames existing attestation. |
| current_capture_attestation | IV Entered From Current Capture | Bool false | Inline attestations | User attestation only. This does not make the IV update automatically; replace the values and time for each new capture. | Renames and retains the current-snapshot attestation; owns row tooltip. |

Quick Setup must render in no more than ten input rows at normal dialog width.

### 7.2 02 · Dashboard & Display

| Key | Exact label | Type / default | Dependency / inline | Tooltip | Owner |
|---|---|---|---|---|---|
| show_dashboard | Show Dashboard | Bool true | — | Show the operational status and selected calculation sections. | dashboard-ui |
| dashboard_detail | Dashboard Detail | String: Compact / Standard / Advanced / Custom; Compact | Active when Show Dashboard | Controls table detail only. It does not change calculations or chart levels. | display-presets |
| dashboard_position | Dashboard Position | String: all nine TradingView table positions; Top Right | Active when Show Dashboard; inline dashboard_layout | Select the fixed TradingView table position. Two indicator instances can overlap when they use the same position. | dashboard-ui |
| dashboard_text_size | Dashboard Text Size | String: Tiny / Small / Normal; Small | Active when Show Dashboard; inline dashboard_layout | Sets text size for all dashboard cells. Position and size do not alter calculations. | dashboard-ui; owns row tooltip |
| custom_session | Custom · Session & Contract | Bool true | Active when Show Dashboard and Dashboard Detail is Custom; inline custom_1 | Include session, expiration, strike, and DTE. | display-presets |
| custom_iv | Custom · IV & Expected Move | Bool true | Same; inline custom_1 | Include manual capture, ATM IV, and expected-move rows. | display-presets; owns row tooltip |
| custom_sigma | Custom · Sigma Levels | Bool true | Same; inline custom_2 | Include selected sigma levels. | display-presets |
| custom_references | Custom · Reference Levels | Bool true | Same; inline custom_2 | Include enabled PDH, PDL, PMH, and PML values. | Replaces Show Market Structure in Dashboard; owns row tooltip |
| custom_validation | Custom · Validation | Bool true | Same; inline custom_3 | Include per-component validation results. | display-presets |
| custom_diagnostics | Custom · Diagnostics | Bool false | Same; inline custom_3 | Include feed timing, source alignment, and comparison diagnostics. | display-presets; owns row tooltip |

Status and any active Blocking condition cannot be hidden by Custom selections.

### 7.3 03 · Sigma Map

| Key | Exact label | Type / default | Dependency / inline | Tooltip | Migration |
|---|---|---|---|---|---|
| show_atm_map | Show ATM Sigma Map | Bool true | — | Show the expiration-specific ATM IV map when its Anchor and IV inputs are valid. | Renames Show ATM Map. |
| sigma_symmetry | Sigma Symmetry | String: Symmetric / Asymmetric; Symmetric | Active when Show ATM Sigma Map and method is not ATM Straddle Mid (pts) | Symmetric uses mean IV on both sides. Asymmetric uses Call IV above and Put IV below; it is not an exact probability distribution. | Renames ATM Map Shape; amended by `CC-A03`. |
| level_preset | Sigma Level Preset | String: Core / Execution / Full / Custom Major; Execution | Active when any ATM, VIX1D, or VIX volatility map is enabled | Select sigma magnitudes shared by every enabled ATM, VIX1D, and VIX map. This does not change calculations or alerts. Core shows 1σ, 2σ, and 3σ. Execution adds 0.50σ and 1.50σ. Full shows every supported level. Custom Major uses the controls below. | Replaces ten toggles as the primary flow; amended by `DP-A01`. |
| show_anchor | Show Anchor Line | Bool true | — | Show the resolved Anchor when it is valid. | Renames Show Anchor. |
| custom_050 | Custom · 0.50σ | Bool true | Active when Sigma Level Preset = Custom Major and any volatility map is enabled; inline custom_sigma_1 | Show both 0.50σ levels for each enabled ATM, VIX1D, and VIX map family. | Maps existing toggle; amended by `DP-A01`. |
| custom_100 | Custom · 1.00σ | Bool true | Same; inline custom_sigma_1 | Show both 1.00σ levels for each enabled ATM, VIX1D, and VIX map family. | Maps existing toggle; owns row tooltip; amended by `DP-A01`. |
| custom_150 | Custom · 1.50σ | Bool true | Same; inline custom_sigma_2 | Show both 1.50σ levels for each enabled ATM, VIX1D, and VIX map family. | Maps existing toggle; amended by `DP-A01`. |
| custom_200 | Custom · 2.00σ | Bool true | Same; inline custom_sigma_2 | Show both 2.00σ levels for each enabled ATM, VIX1D, and VIX map family. | Maps existing toggle; owns row tooltip; amended by `DP-A01`. |
| custom_300 | Custom · 3.00σ | Bool true | Same | Show both 3.00σ levels for each enabled ATM, VIX1D, and VIX map family. | Maps existing toggle; amended by `DP-A01`. |

Full retains 0.25σ, 0.75σ, 1.25σ, 1.75σ, and 2.50σ. Arbitrary custom combinations of those five intermediate levels are intentionally removed from the primary UI in the future major version.

### 7.4 04 · Reference Levels

| Key | Exact label | Type / default | Dependency / inline | Tooltip | Migration |
|---|---|---|---|---|---|
| show_pdh | Previous Day High (PDH) | Bool true | Inline prior_day | Show the previous confirmed regular-session high. | Renames existing input. |
| show_pdl | Previous Day Low (PDL) | Bool true | Inline prior_day | Show the previous confirmed regular-session high and low. | Renames existing input; owns row tooltip. |
| show_pmh | Premarket High (PMH) | Bool false | Inline premarket | Show the high of the configured premarket session. | Renames existing input. |
| show_pml | Premarket Low (PML) | Bool false | Inline premarket | Show the high and low of the configured premarket session. | Renames existing input; owns row tooltip. |
| premarket_session | Premarket Session | Session 0400-0930 | Active when PMH or PML is enabled; inline premarket_config | Session used to calculate PMH and PML. | Existing input. |
| premarket_timezone | Premarket Timezone | String America/New_York | Same; inline premarket_config | IANA timezone used to evaluate the configured premarket session. | Existing input; owns row tooltip. |

### 7.5 05 · Labels & Chart

| Key | Exact label | Type / default | Dependency | Tooltip | Owner |
|---|---|---|---|---|---|
| label_content | Level Label Content | String: Off / Sigma + Price / Sigma + Distance / Sigma + Price + Distance; Sigma + Price | — | Controls label text without changing visible lines. | chart-ui |
| label_density | Label Density | String: Key Levels / All Enabled / Nearest Only; Key Levels | Active when Label Content is not Off | Key Levels labels Anchor, 1σ, 2σ, and 3σ. All Enabled labels every visible level. Nearest Only labels the closest upper and lower eligible levels. | chart-ui |
| label_size | Label Size | String: Tiny / Small / Normal; Small | Active when Label Content is not Off | Sets chart-label text size. | chart-ui |
| label_offset | Right Label Offset (bars) | Int 8; min 1; max 50 | Active when Label Content is not Off | Horizontal label distance from the latest bar. | Renames existing input. |
| show_price_distance | Show Distance to Price | Bool false | Active when Label Content is not Off | Append point distance only to the nearest eligible upper and lower labels. | chart-ui |
| highlight_nearest | Highlight Nearest Sigma Pair | Bool true | Active when Show ATM Sigma Map | Increase emphasis on the nearest enabled upper and lower ATM sigma levels without changing their values. | chart-ui |
| chart_scope | Chart Level Scope | String: All Enabled / Nearest Pair / Within Distance; All Enabled | Active when Show ATM Sigma Map | Reduce visible ATM levels without changing their calculations or Dashboard Detail. | chart-ui |
| max_visible_distance | Max Visible Distance (σ) | Float 1.50; min 0.25; max 6.00; step 0.25 | Active when Chart Level Scope is Within Distance | Show only enabled ATM levels within this sigma distance of current price. | chart-ui |
| zone_fill | Sigma Zone Fill | String: Off / Balance / Through 1σ / Through 2σ / Full Map; Off | Active when Show ATM Sigma Map | Add low-opacity fills between selected ATM sigma bands. | chart-ui |
| zone_transparency | Zone Transparency | Int 92; min 70; max 100; step 1 | Active when Sigma Zone Fill is not Off | Higher values produce lighter fills. | Existing concept, consolidated. |
| show_reference_labels | Show Reference Labels | Bool true | Active when any PDH/PDL/PMH/PML level is enabled | Label enabled prior-day and premarket reference levels. | Renames Show Market Structure Labels. |

### 7.6 06 · Validation & Warnings

| Key | Exact label | Type / default | Dependency | Tooltip | Semantic effect |
|---|---|---|---|---|---|
| snapshot_max_age | IV Capture Max Age (minutes) | Int 15; min 1; max 240 | Active when IV Capture Time is set | Age after which manually entered IV is marked stale. The result depends on the accuracy of the user-entered time. | Warning-only by default. |
| iv_divergence_limit | Call/Put IV Divergence Limit (%) | Float 25; min 0; max 200; step 1 | Active when selected Call and Put inputs are numerically valid | Warn when absolute Call minus Put IV divided by their mean exceeds this percentage. | Warning-only by default. |
| strike_distance_limit | ATM Strike Max Distance (%) | Float 0.50; min 0.05; max 10; step 0.05 | Active when ATM Strike is supplied | Warn when the strike is farther from its explicit reference than this percentage. | Renames existing threshold; behavior unchanged. |
| anchor_capture_drift_limit | Anchor/Capture Drift Limit (%) | Float 0.75; min 0.05; max 10; step 0.05 | Active when Strike Validation Reference is Underlying at IV Capture and price > 0 | Warn when the underlying price at IV capture diverges from the active Anchor by more than this percentage. Warning-only; does not alter map geometry. | Warning-only addition under `CC-A05`. |
| max_daily_iv | Maximum Daily ATM IV (%) | Float 10.0; min 0.10; max 100; step 0.10 | — | Blocking sanity ceiling after resolving the selected IV method to daily percentages. | Existing blocking behavior. |
| on_chart_status | On-Chart Status | String: Warnings & Errors / Errors Only / Off; Warnings & Errors | — | Show a compact chart badge when configuration requires attention. Dashboard status remains independent. | Presentation only. |
| warning_detail | Warning Detail | String: Concise / Expanded; Concise | — | Concise shows the corrective action. Expanded may also show the technical cause and source timing. | Presentation only. |
| show_review_warnings | Show Review Warnings in Dashboard | Bool true | Active when Show Dashboard | Display non-blocking contract, strike, capture-age, and divergence warnings. Blocking errors always remain visible. | Presentation only. |

There is no Disable Strict Validation input. Fail-closed behavior is not a user preference.

### 7.7 07 · CBOE Reference Maps

| Key | Exact label | Type, options, default, limits | Dependency / inline | Tooltip | Migration |
|---|---|---|---|---|---|
| show_vix1d | Show VIX1D Reference Map | Bool false | — | Show the Cboe one-business-day volatility reference map. | Renames Show VIX1D Map. |
| vix1d_symbol | VIX1D Symbol | Symbol CBOE:VIX1D | Active when VIX1D is enabled | Source must provide annualized percentage units compatible with the VIX1D business-day conversion. Custom sources require user verification. | Existing input. |
| show_vix1d_labels | Show VIX1D Labels | Bool true | Active when VIX1D is enabled | Label visible VIX1D reference levels under the selected density rule. | Moved from the current VIX1D style group; capability preserved. |
| show_vix | Show VIX 30D Reference Map | Bool false | — | Show the 30-day VIX calendar-day-equivalent reference map. | Renames Show VIX Map. |
| vix_symbol | VIX Symbol | Symbol CBOE:VIX | Active when VIX is enabled | Source must provide annualized percentage units compatible with the VIX calendar-day conversion. Custom sources require user verification. | Existing input. |
| show_vix_labels | Show VIX Labels | Bool true | Active when VIX is enabled | Label visible VIX reference levels under the selected density rule. | Moved from the current VIX style group; capability preserved. |
| benchmark_applicability | VIX Benchmark Applicability | String: Auto / SPX-Linked / Context Only; Auto | Active when either CBOE map is enabled | Auto conservatively recognizes common SPX, SPY, XSP, ES, and MES relationships. Manual selections are authoritative. | Existing semantic input. |
| feed_profile | CBOE Feed Profile | String: Auto / Real-Time / Delayed ~15m; Auto | Active when either CBOE map is enabled | Pine cannot inspect CBOE entitlement. Real-Time and Delayed are user declarations; Auto is a timestamp-based best effort. | Renames CBOE Feed Mode; options unchanged. |
| source_timeframe | CBOE Source Timeframe | Timeframe: 1 / 3 / 5 minutes; 1 | Active when either CBOE map is enabled | Dedicated source resolution. It must be less than or equal to the chart timeframe. | Existing input. |
| freshness_buffer | Freshness Buffer (minutes) | Int 2; min 0; max 15 | Active when either CBOE map is enabled; inline freshness | Technical allowance added to source resolution when classifying observed timestamp freshness. | Renames existing input. |
| delayed_minutes | Delayed Feed (minutes) | Int 15; min 1; max 60 | Active when Feed Profile is Delayed ~15m; inline freshness | User-declared delay used for timing classification and Next Session eligibility. It is not detected by Pine. | Renames existing input; owns row tooltip. |
| catch_up_buffer | Catch-Up Buffer (minutes) | Int 2; min 0; max 15 | Active for Next Session with either CBOE map enabled | Additional wait after the configured final source time and declared delay before releasing an exact final observation. | Existing input. |
| final_session | CBOE Final Session | Session 0931-1615 | Same; inline cboe_final | Session ending at the exact source timestamp required for Next Session finalization. | Existing input. |
| cboe_timezone | CBOE Timezone | String America/New_York | Same; inline cboe_final | IANA timezone used for the CBOE final session and timing checks. | Existing input; owns row tooltip. |
| discount_ratio | Vol Discount Ratio | Float 0.80; min 0.01; step 0.05 | Active when either CBOE map is enabled; inline ratios | Lower boundary used for descriptive relative-volatility context. It does not change map calculations. | Renames existing input. |
| premium_ratio | Vol Premium Ratio | Float 1.20; min 0.01; step 0.05 | Same; inline ratios | Premium ratio must be greater than the discount ratio. Invalid ordering disables context classification but not map geometry. | Renames existing input; owns row tooltip. |

All existing CBOE timing controls remain configurable. This specification does not convert final session, timezone, delay, freshness, or catch-up behavior into constants.

### 7.8 08 · Advanced Calculation

| Key | Exact label | Type / default | Dependency | Tooltip | Migration |
|---|---|---|---|---|---|
| automatic_rth_session | Automatic RTH Session | Session 0930-1600 | Active when Anchor Source is Automatic RTH Close | Session used to capture the confirmed automatic Anchor on supported intraday charts. | Existing input. |
| automatic_rth_timezone | Automatic RTH Timezone | String America/New_York | Same | IANA timezone used to evaluate Automatic RTH Session. | Existing input. |
| trading_days_basis | Annualization Basis (trading days) | Int 252; min 1; max 366 | Active for Annualized IV | Used only to convert Annualized ATM IV to daily IV. Direct Daily IV ignores it. | Renames Trading Days Per Year. |
| sigma_projection_model | Sigma Projection Model | String: Linear / Log-Normal (exp); Linear | — | Linear projects Anchor ± (1σ × m). Log-Normal projects Anchor × exp(±σ × m), preserving positive lower bounds and geometric symmetry under elevated volatility. | Optional projection mode under `CC-A05`; Linear default preserves 1.5.4 pricing. |
| movement_reference | Movement Metric Reference | String: ATM IV / VIX1D / VIX Calendar-Day Equivalent; ATM IV | — | Select the denominator for movement context. It does not select or modify a volatility map. | Renames Consumption Reference. |
| preview_next_metrics | Preview Next-Session Movement Metrics | Bool false | Active for Next Session | Research override that calculates movement context before the prepared regular session begins. Manual Anchor does not override session timing. | Existing input. |

### 7.9 09 · Appearance

The new appearance surface intentionally replaces 43 current appearance inputs and additional per-family style controls with a restrained system. Exact style tokens and theme behavior belong to SPEC-display-presets and SPEC-chart-ui.

| Key | Exact label | Type / default | Dependency | Tooltip | Replaces |
|---|---|---|---|---|---|
| visual_style | Visual Style | String: Minimal Institutional / Data-Rich Analytical / Custom; Minimal Institutional | — | Apply a coherent line, label, fill, and table hierarchy. Custom enables the controls below. | New parent selector. |
| theme_contrast | Theme Contrast | String: Auto / Dark / Light; Auto | — | Auto derives contrast from the chart background and foreground colors. Dark and Light are explicit overrides. | New. |
| anchor_color | Anchor Color | Color #B4B9C3 | Active for Custom | Custom Anchor color. | Existing color; width/pattern/transparency become style tokens. |
| sigma_color | Sigma Color | Color #56B4E9 | Active for Custom | Primary ATM sigma color. Upper and lower levels use the same color because they are not directional signals. | Replaces five major sigma colors. |
| intermediate_color | Intermediate Sigma Color | Color #8FA8B8 | Active for Custom | Lower-emphasis color for quarter-step and secondary levels. | Renames existing intermediate color. |
| sigma_pattern | Sigma Line Pattern | String: Hierarchical / All Solid / All Dashed; Hierarchical | Active for Custom | Hierarchical uses pattern to distinguish primary sigma magnitudes. | Replaces six per-family style dropdowns. |
| sigma_weight | Sigma Line Weight | String: Compact / Standard / Bold; Standard | Active for Custom | Adjust relative widths while preserving hierarchy. | Replaces six width inputs. |
| sigma_transparency | Sigma Transparency | Int 12; min 0; max 80 | Active for Custom | Base transparency for ATM sigma lines; style hierarchy may further de-emphasize intermediate levels. | Replaces six transparency inputs. |
| vix1d_color | VIX1D Color | Color #009E73 | Active for Custom and VIX1D enabled | Custom color for the VIX1D reference family. | Retains color; style tokens replace width/pattern/transparency. |
| vix_color | VIX Color | Color #CC79A7 | Active for Custom and VIX enabled | Custom color for the VIX reference family. | Retains color; style tokens replace width/pattern/transparency. |
| prior_day_color | Previous Day Color | Color #9CA3AF | Active for Custom and PDH or PDL enabled | Custom color for PDH and PDL. | Renames existing color. |
| premarket_color | Premarket Color | Color #7B61A8 | Active for Custom and PMH or PML enabled | Custom color for PMH and PML. | Renames existing color. |
| reference_pattern | Reference Line Pattern | String: Hierarchical / All Dashed / All Dotted; Hierarchical | Active for Custom | Hierarchical uses dashed prior-day and dotted premarket lines. | Replaces two style dropdowns. |
| reference_weight | Reference Line Weight | String: Compact / Standard / Bold; Standard | Active for Custom | Adjust PDH, PDL, PMH, and PML width as one reference family. | Replaces two width inputs. |
| reference_transparency | Reference Transparency | Int 35; min 0; max 80 | Active for Custom | Base transparency for prior-day and premarket reference lines. | Replaces two transparency inputs. |
| dashboard_background | Dashboard Background Transparency | Int 8; min 0; max 40 | Active when Show Dashboard | Set dashboard background transparency after applying Theme Contrast. | New. |

The future major version does not preserve arbitrary per-magnitude color combinations or separate zone colors. Version 1.5.4 remains the legacy path for users who require those combinations.

### 7.10 10 · Alerts

The ten public alert conditions and their enablement combinations remain fully representable. No master switch or direction filter is introduced in P0/P1.

| Key | Exact label | Type / default | Dependency / inline | Tooltip |
|---|---|---|---|---|
| alert_confirmation | Alert Confirmation | String: Bar Close / Intrabar; Bar Close | Active when Show ATM Sigma Map | Bar Close requires a confirmed bar. Intrabar can trigger before the candle closes. |
| cross_above_050 | Cross Above +0.50σ | Bool false | Active when Show ATM Sigma Map; inline alert_050 | Enable the existing upper 0.50σ crossing condition. |
| cross_below_050 | Cross Below -0.50σ | Bool false | Same; inline alert_050 | Enable upper and lower 0.50σ conditions independently. Alert titles, messages, and thresholds remain unchanged. |
| cross_above_100 | Cross Above +1.00σ | Bool false | Same; inline alert_100 | Enable the existing upper 1.00σ crossing condition. |
| cross_below_100 | Cross Below -1.00σ | Bool false | Same; inline alert_100 | Enable upper and lower 1.00σ conditions independently. Alert titles, messages, and thresholds remain unchanged. |
| cross_above_150 | Cross Above +1.50σ | Bool false | Same; inline alert_150 | Enable the existing upper 1.50σ crossing condition. |
| cross_below_150 | Cross Below -1.50σ | Bool false | Same; inline alert_150 | Enable upper and lower 1.50σ conditions independently. Alert titles, messages, and thresholds remain unchanged. |
| cross_above_200 | Cross Above +2.00σ | Bool false | Same; inline alert_200 | Enable the existing upper 2.00σ crossing condition. |
| cross_below_200 | Cross Below -2.00σ | Bool false | Same; inline alert_200 | Enable upper and lower 2.00σ conditions independently. Alert titles, messages, and thresholds remain unchanged. |
| reentry_below_100 | Re-entry Below +1.00σ | Bool false | Same; inline alert_reentry | Enable the existing re-entry below the upper 1.00σ condition. |
| reentry_above_100 | Re-entry Above -1.00σ | Bool false | Same; inline alert_reentry | Enable both re-entry directions independently. Alert titles, messages, and thresholds remain unchanged. |

## 8. Removed or consolidated inputs

Approval of this specification accepts these future-major-version UI migrations:

| Current surface | Replacement | Compatibility treatment |
|---|---|---|
| Ten independent sigma visibility toggles | Sigma Level Preset plus five Custom Major toggles | All ten magnitudes remain available through presets; arbitrary intermediate combinations are removed. |
| Per-magnitude color, width, style, and transparency | Visual Style plus family-level Custom controls | Calculated levels are unchanged; exact legacy styling may not reproduce. |
| Five zone visibility toggles and five zone colors | Sigma Zone Fill plus one transparency and style-derived colors | Same zone boundaries; fewer independent combinations. |
| Separate VIX/VIX1D width, style, and transparency | Visual Style tokens plus one family color each | Map calculations and labels remain available. |
| Separate prior-day and premarket widths/styles/transparency | Reference family controls | Reference calculations remain unchanged. |
| Show Market Structure in Dashboard | Custom · Reference Levels | Standard/Advanced visibility is preset-owned. |
| Raw status-line display of non-boolean inputs | Explicit display.none | Values remain editable in Inputs and available internally. |

These migrations are presentation changes, not mathematical compatibility promises. SPEC-verification-migration must document saved-layout effects before release.

## 9. Code style

Input declarations use stable constants, typed variables, explicit named arguments, and parent-first dependency order:

~~~pine
const string GROUP_QUICK = "01 · Quick Setup"
const string INLINE_DAILY_IV = "daily_iv"

string ivCalculationMethod = input.string(
     METHOD_DIRECT,
     "ATM IV Input Method",
     options = [METHOD_DIRECT, METHOD_ANNUAL],
     group = GROUP_QUICK,
     tooltip = DIRECT_METHOD_TOOLTIP + "\n\n" + ANNUAL_METHOD_TOOLTIP,
     display = display.none)

bool usingDirectMethod = ivCalculationMethod == METHOD_DIRECT

float callDailyIvPct = input.float(
     0.0,
     "Call Daily IV (%)",
     minval = 0.0,
     step = 0.0001,
     inline = INLINE_DAILY_IV,
     group = GROUP_QUICK,
     active = usingDirectMethod,
     display = display.none)

float putDailyIvPct = input.float(
     0.0,
     "Put Daily IV (%)",
     minval = 0.0,
     step = 0.0001,
     inline = INLINE_DAILY_IV,
     group = GROUP_QUICK,
     tooltip = "Daily Call and Put IV from the same ATM strike, expiration, and capture time.",
     active = usingDirectMethod,
     display = display.none)
~~~

Implementation conventions:

- Keep input declarations together before calculation state.
- Use semantic variable names; do not encode group numbers into variable names.
- Use constants for group names, option values, inline identifiers, and repeated tooltips.
- Do not duplicate calculation logic in active expressions.
- Do not infer or mutate one input from another.

## 10. Project structure

| Path | Responsibility |
|---|---|
| SPX_Implied_Sigma_Map.pine | Canonical input declarations and future presentation integration. |
| Implied_Sigma_Map_Commented.pine | Generated exact canonical copy; never edit directly. |
| Implied_Sigma_Map_Compact.pine | Generated compact variant; never edit directly. |
| tests/Run-Tests.ps1 | Static input contracts and unchanged behavioral regressions. |
| SPEC-input-experience.md | Normative requirements for this module. |
| SPEC-display-presets.md | Future ownership of preset option behavior. |
| SPEC-validation-status.md | Future ownership of diagnostic severity and gating proposals. |
| SPEC-dashboard-ui.md | Future ownership of dashboard position, size, and rows. |
| SPEC-chart-ui.md | Future ownership of labels, scope, styles, and fills. |
| SPEC-verification-migration.md | Future ownership of saved-input and alert migration evidence. |

## 11. Commands

Run from the repository root:

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1 -Check
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
git diff --check
git diff -- SPX_Implied_Sigma_Map.pine tests\Run-Tests.ps1
~~~

TradingView compilation and Inputs-dialog inspection are separate manual gates and must use the exact post-sync canonical source.

## 12. Testing strategy

### Static contracts

The future implementation must add tests that verify:

- exactly the approved group headings and order;
- every input call explicitly contains display = display.none;
- no Configuration Level or Disable Strict Validation input exists;
- required inline IDs occur on the intended pairs;
- every dependent input includes the correct active expression;
- new defaults, options, limits, and step values match this specification;
- the ten public alert conditions remain unchanged;
- request and object budgets remain unchanged; and
- generated executable Pine matches the canonical source.

### TradingView input QA

Test a new future-major-version instance using:

1. Direct Daily IV versus Annualized IV.
2. Automatic versus Manual Anchor.
3. Current Session versus Next Session.
4. Dashboard off, each Dashboard Detail, and Custom section toggles.
5. ATM-only, VIX1D-only, VIX-only, and combined map selections.
6. Default versus Custom appearance.
7. Bar Close versus Intrabar alert configuration.
8. Normal and narrow settings-dialog widths.

For each case, confirm enabled controls, dimmed controls, grouping, inline wrapping, tooltips, saved values after toggling parents off/on, and absence of raw input values from the status line.

### Workflow acceptance

- Quick Setup is the first group and occupies at most ten rows at normal dialog width.
- Direct-to-Annualized switching requires no scrolling away from Quick Setup.
- A new daily configuration can be entered without visiting groups 07–10.
- Inputs dialog rendered rows are reduced by at least 30% from the 131-row no-inline baseline at the same TradingView viewport.
- No inactive child control remains editable.
- No enabled control lacks an explanation of manual provenance or units where relevant.

Runtime screenshots are evidence of organization only; they do not prove mathematical compatibility.

## 13. Boundaries

### Always

- Preserve every frozen compatibility contract.
- Keep both manual IV methods and both user attestations.
- Keep all CBOE timing controls and ten alert enablement combinations.
- Use display.none, parent-first active dependencies, and combined inline tooltips.
- Treat zero or empty manual values as missing/invalid according to existing validation.
- Run synchronization, tests, diff review, and exact-source TradingView compilation after implementation.

### Ask first

- Change a default that affects calculations, map selection, request timing, comparison acceptability, or alerts.
- Remove an input not explicitly listed in the consolidation table.
- Add a diagnostic that gates geometry, comparison acceptability, or alerts.
- Change the IV Capture Time control from input.time to a parsed string.
- Expand P2/P3 customization.
- Publish, save to TradingView cloud, commit, or push.

### Never

- Add a switch that disables strict validation or fail-closed behavior.
- Present manual IV or its timestamp as automatically refreshed.
- Infer broker expiration, strike, option source, or CBOE entitlement.
- Use input organization to change calculation order or values.
- Edit generated Pine variants directly.
- Claim active dynamically hides an input or group.
- Replace independent alert selectors with a less expressive master/direction model.

## 14. Success criteria

1. The ten group headings and their order exactly match section 5.
2. Quick Setup contains the complete daily configuration flow in at most ten rendered rows.
3. The target input inventory contains no more than 106 input calls.
4. Inline organization reduces rendered input rows by at least 30% at the same viewport.
5. Every input explicitly uses display.none.
6. Direct IV fields are inactive in Annualized mode and Annualized fields are inactive in Direct mode.
7. Manual Anchor is inactive under Automatic RTH Close.
8. Premarket session controls are inactive unless PMH or PML is enabled.
9. Custom dashboard controls are inactive outside Custom detail.
10. CBOE child controls are inactive unless their parent map or relevant feed mode is enabled.
11. Next Session finalization controls are inactive when they cannot affect the selected mode.
12. Appearance Custom controls are inactive outside Visual Style = Custom.
13. Alert selectors are inactive while the ATM map is disabled but retain their stored values.
14. All ten existing alert combinations, titles, messages, and thresholds remain available.
15. IV Capture Time is explicitly manual and defaults to unset.
16. Capture-age and Call/Put-divergence settings are warning-only unless a later approved amendment says otherwise.
17. Configuration Level and Disable Strict Validation do not exist.
18. The default status line contains no serialized input-value chain.
19. Toggling a parent off and back on preserves child values.
20. Static contracts, Pine compilation, Inputs-dialog QA, migration QA, and live runtime remain separately reported.

## 15. Approval-sensitive decisions

Approval explicitly accepts:

- input.time with an unset zero value for IV Capture Time, including TradingView's date/time widget behavior;
- a future-major-version migration rather than guaranteed preservation of saved input positions;
- reduction from 131 to at most 106 input calls;
- removal of arbitrary custom combinations for the five intermediate sigma levels;
- consolidation of per-level styles, zone colors, and reference styles into presets and family-level controls;
- preservation of the current-snapshot attestation in addition to the new manual time input; and
- preservation of independent alert selectors instead of the earlier master/direction concept.

## 16. Open questions

No unresolved question blocks approval. If TradingView compilation shows input.time(0) is rejected or its marker behavior is materially disruptive, the fallback is a validated manual date/time string. That fallback requires a specification amendment because it changes parsing and error states.

## 17. Approval gate

Approve this specification only if the daily workflow, exact labels, group order, dependencies, consolidation choices, and migration tradeoffs are acceptable.

Approval advances documentation to SPEC-validation-status.md. It does not authorize an implementation plan or Pine edits.
