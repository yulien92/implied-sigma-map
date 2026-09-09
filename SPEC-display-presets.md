# Specification: display-presets

**Status:** Approved — 4 Sep 2026\
**Module ID:** `display-presets`\
**Parent:** [UI_UX_OVERHAUL_CAPABILITY_MAP.md](UI_UX_OVERHAUL_CAPABILITY_MAP.md)\
**Depends on:** [SPEC-input-experience.md](SPEC-input-experience.md) — approved; [SPEC-validation-status.md](SPEC-validation-status.md) — approved\
**Baseline release:** 1.5.4\
**Prepared:** 4 Sep 2026

**Approval record:** The user approved this specification on 4 Sep 2026. Its dashboard field matrix, shared magnitude masks, display-axis precedence, chart-scope rules, zone-fill mapping, style tokens, Custom resolution, and amendment `DP-A01` now govern downstream UI/UX specifications unless an explicit amendment is separately approved.

## 1. Objective

Define a small set of deterministic presentation presets so an intraday or 0DTE trader can choose information density, analytical level coverage, and visual emphasis without changing calculations or navigating dozens of appearance controls.

The preset system must answer three separate questions:

1. **Dashboard Detail:** how much operational information appears in the table?
2. **Sigma Level Preset:** which supported sigma magnitudes are enabled for map presentation?
3. **Visual Style:** how should enabled information be visually differentiated?

Success means the default experience is compact and calm, advanced detail remains one selection away, Custom works through six category toggles rather than row-level clutter, and no display choice alters source acquisition, values, validity, comparison acceptability, or alerts.

This specification owns semantic field visibility, preset masks, style tokens, and precedence between display controls. `dashboard-ui` will translate the field masks into the one-table layout. `chart-ui` will translate level and style tokens into persistent chart objects, labels, and nearest-level behavior.

## 2. Scope

### In scope

- Define exact `Compact`, `Standard`, `Advanced`, and `Custom` dashboard field masks.
- Define the exact `Core`, `Execution`, `Full`, and `Custom Major` magnitude sets.
- Define deterministic interaction between level selection, dashboard detail, chart scope, labels, and nearest-level emphasis.
- Define `Minimal Institutional`, `Data-Rich Analytical`, and `Custom` visual token families.
- Define dark, light, and automatic contrast roles.
- Define Custom category ownership and preservation of inactive values.
- Define partial, waiting, warning, and invalid-state substitutions.
- Define tests that prove the display system is orthogonal to calculations and alerts.

### Out of scope

- Table columns, merged cells, exact physical row layout, pagination, typography implementation, or table position.
- Chart label collision handling, exact right-side offsets, badge placement, or object-update code.
- New calculations used by map geometry, CBOE timing, comparisons, or alerts.
- New market-data requests or inferred broker data.
- Pine implementation, publication, alert recreation, or release.

## 3. Assumptions and accepted upstream contracts

1. `Compact` remains the default Dashboard Detail.
2. `Execution` remains the default Sigma Level Preset.
3. `Minimal Institutional` remains the default Visual Style.
4. Dashboard Detail never controls chart lines or labels.
5. Sigma Level Preset never controls dashboard density, source requests, map validity, or alert evaluation.
6. Visual Style never controls field or level visibility.
7. Chart Level Scope filters ATM chart lines only; it does not filter dashboard values or CBOE-map lines.
8. Status, active blockers, and component-local fail-closed behavior follow the approved validation-status specification.
9. All new TradingView-facing labels remain English.
10. Upper and lower sigma lines use the same family color. Their sign is mathematical position, not bullish/bearish direction.

### 3.1 Pine v6 feasibility

TradingView documents `chart.bg_color` and `chart.fg_color` as chart-aware color values, and its official visual example derives a light/dark classification with `color.r()`, `color.g()`, and `color.b()`. The platform also supports dynamic `color.new()` transparency and the solid/dashed/dotted drawing styles used by these tokens. See [Chart information](https://www.tradingview.com/pine-script-docs/concepts/chart-information/), [Visuals FAQ](https://www.tradingview.com/pine-script-docs/faq/visuals/), and [Colors](https://www.tradingview.com/pine-script-docs/visuals/colors/).

Therefore Auto theme classification, semantic token lookup, and bounded style changes are natively feasible in Pine v6 without another request context or production dependency. Visual quality and contrast still require TradingView inspection; API availability is not runtime proof.

## 4. Orthogonal display axes

The following controls are independent:

| Axis | Control | Owns | Does not own |
|---|---|---|---|
| Table density | `Dashboard Detail` | Dashboard field mask | Chart levels, chart labels, calculations |
| Base magnitude set | `Sigma Level Preset` | Enabled sigma magnitudes shared by enabled volatility-map families | Dashboard density, alert eligibility |
| ATM chart filter | `Chart Level Scope` | Which base-enabled ATM lines are drawn near price | Dashboard values, VIX1D/VIX lines, calculations |
| Label subset | `Label Density` and family label toggles | Labels attached to already visible lines | Line visibility or values |
| Visual treatment | `Visual Style` and `Theme Contrast` | Colors, patterns, widths, transparency roles | Fields, magnitudes, validity |
| Zone extent | `Sigma Zone Fill` | Which existing ATM zones receive a fill | Line selection, alerts, map validity |

Resolution order is fixed:

~~~text
existing values and validity
        ↓
shared base magnitude mask from Sigma Level Preset
        ↓
dashboard field mask                    ATM Chart Level Scope
        ↓                                      ↓
dashboard-ui rows                       visible ATM line mask
                                               ↓
                                      label-density subset
        ↓                                      ↓
             Visual Style + Theme Contrast tokens
        ↓                                      ↓
                 dashboard-ui and chart-ui rendering
~~~

No downstream renderer may reverse this dependency or feed a resolved display mask back into calculation, validity, comparison, or alert logic.

Examples:

- `Compact + Full + All Enabled` keeps the dashboard compact while the chart may show all ten selected magnitudes.
- `Advanced + Core + Nearest Pair` exposes all Core values in the dashboard while the ATM chart shows only the two closest Core lines.
- `Standard + Execution + Data-Rich Analytical` changes neither values nor row selection beyond the Standard/Execution masks; Data-Rich changes styling only.
- `Custom` Dashboard Detail does not activate `Custom` Visual Style, and vice versa.

## 5. Dashboard field model

### 5.1 Visibility terms

The matrix uses these exact terms:

- **Always:** include whenever the dashboard is on.
- **Relevant:** include only when its map, input, or data relationship is selected.
- **Attention:** include only when it is the active warning, wait, partial, or blocking condition defined by validation-status.
- **Partial:** include only when the aggregate state is `PARTIAL`.
- **Selected:** include only for magnitudes in the resolved base magnitude mask.
- **No:** omit from that preset.
- **Custom category:** include when the named Custom toggle is on and the field is relevant.

An unavailable number is never rendered as zero. Section 12 defines when a field is replaced by status/action content instead.

`Attention` caused by a non-blocking warning respects `Show Review Warnings in Dashboard` in every mode. Waiting, Partial, and Blocking content never depends on that toggle. Hiding warning detail does not change the aggregate state.

### 5.2 Display-only value bundles

These bundles reuse existing values or presentation-only date arithmetic. They do not create new map or comparison formulas.

| Field ID | Content contract |
|---|---|
| `status.overall` | Aggregate symbol and `READY`, `WAITING`, `REVIEW`, `PARTIAL`, or `INVALID`. |
| `status.primary_action` | Highest-priority concise diagnostic from validation-status. |
| `status.components` | One state per enabled ATM, VIX1D, and VIX component; disabled components are omitted. |
| `session.map` | Current Session or Next Session. |
| `session.enabled_maps` | Ordered enabled-family list: ATM, VIX1D, VIX. |
| `anchor.summary` | Resolved Anchor price plus a short Automatic/Manual source tag where required. |
| `contract.expiration_dte` | Valid expiration plus calendar DTE; invalid/missing values use diagnostics, not invented dates. |
| `contract.strike` | Supplied strike and percentage distance from its explicit reference when calculable. |
| `contract.strike_reference` | Explicit Underlying-at-Capture or Anchor reference and price. |
| `iv.method` | Direct Daily IV or Annualized IV → Daily. |
| `iv.capture` | User-entered capture time, configured timezone, and realtime age or bar-relative disclosure. |
| `iv.atm_summary` | Symmetric average daily IV, or asymmetric Call/Put daily IV when the selected shape needs both legs. |
| `iv.call_put_legs` | Resolved Call daily IV and Put daily IV separately. |
| `iv.divergence` | Approved Call/Put divergence percentage and threshold state. |
| `move.atm` | Symmetric ±points/percentage or asymmetric +upper/−lower points and percentages. |
| `range.atm_1sigma` | Lower and upper ATM 1σ prices; it remains an expected-move summary even if the 1σ chart line is not selected. |
| `location.summary` | Signed normalized location, descriptive regime, and short movement-reference tag. |
| `location.distance` | Existing Move Consumed or Normalized Distance percentage with its correct label. |
| `location.current_price` | Current chart price for audit; unavailable on unsupported chart context. |
| `cboe.vix1d_summary` | VIX1D value, one-business-day equivalent percentage, and ±1σ points. |
| `cboe.vix_summary` | VIX value, calendar-day-equivalent percentage, and ±1σ points. |
| `sigma.major_pairs` | Paired lower/upper prices for selected 1σ, 2σ, and 3σ magnitudes, per enabled valid map family. |
| `sigma.intermediate_pairs` | Paired lower/upper prices for selected 0.25σ, 0.50σ, 0.75σ, 1.25σ, 1.50σ, 1.75σ, and 2.50σ magnitudes, per enabled valid family. |
| `references.enabled` | Values for enabled and available PDH, PDL, PMH, and PML only. |
| `comparison.summary` | Concise accepted/unavailable comparison state plus descriptive context where valid. |
| `comparison.details` | Existing ratios, ATM-versus-VIX spread, term-structure context, and exact acceptability result. |
| `cboe.configuration` | Source timeframe status, final-time alignment, feed declaration, benchmark applicability, and cross-source alignment. |
| `cboe.vix1d_details` | Symbol/provenance, source time, source age/final state, freshness, and component state. |
| `cboe.vix_details` | Symbol/provenance, source time, source age/final state, freshness, and component state. |
| `validation.components` | Per-component availability and comparison validity without repeated root-cause copy. |
| `diagnostics.active` | Active diagnostics ordered and suppressed according to validation-status. |
| `alerts.summary` | Number of enabled ATM alert selectors plus Bar Close/Intrabar confirmation mode; never a promise of server delivery. |

### 5.3 Calendar DTE presentation

`contract.expiration_dte` is a display-only calendar interval:

- same configured RTH calendar date → `0DTE`;
- next calendar date → `1DTE`;
- later valid date → the non-negative calendar-date difference;
- missing or invalid expiration → unavailable with the existing expiration diagnostic.

The implementation must normalize both dates in the configured Automatic RTH timezone and round date-to-date elapsed days so a daylight-saving transition cannot turn adjacent dates into zero or two days. It must be labeled `Calendar DTE` in expanded detail because Pine does not infer exchange holidays or option-specific trading-day calendars.

Calendar DTE must not feed expiration validity, IV conversion, map geometry, comparison acceptability, or alerts.

## 6. Dashboard Detail visibility matrix

### 6.1 Status and session

| Field | Compact | Standard | Advanced | Custom |
|---|---|---|---|---|
| `status.overall` | Always | Always | Always | Always |
| `status.primary_action` | Attention; one concise item | Attention; concise summary | Relevant; expanded according to Warning Detail | Blocking always; warnings when `custom_validation` and review warnings are enabled |
| `status.components` | Partial | Attention | Relevant | `custom_validation` |
| `session.map` | Always | Always | Always | `custom_session` |
| `session.enabled_maps` | No | Always | Always | `custom_session` |
| `anchor.summary` | Always | Always | Always | `custom_session` |
| Anchor-source detail beyond the short tag | Manual or Attention | Always | Always | `custom_session` |
| `contract.expiration_dte` | Relevant | Relevant | Relevant | `custom_session` |
| `contract.strike` | Attention through primary action only | When supplied or Attention | Relevant | `custom_session` |
| `contract.strike_reference` | No | When strike is supplied | Relevant | `custom_session` |

### 6.2 IV, expected move, and price location

| Field | Compact | Standard | Advanced | Custom |
|---|---|---|---|---|
| `iv.method` | No | Relevant | Relevant | `custom_iv` |
| `iv.capture` | Relevant; compact time/age | Relevant | Relevant | `custom_iv` |
| `iv.atm_summary` | Relevant | Relevant | Relevant | `custom_iv` |
| `iv.call_put_legs` | Encoded only in asymmetric ATM summary | Asymmetric mode or divergence Attention | Relevant | `custom_iv` |
| `iv.divergence` | Attention through primary action only | Attention | When calculable | `custom_iv` |
| `move.atm` | Relevant | Relevant | Relevant | `custom_iv` |
| `range.atm_1sigma` | Relevant | Relevant | Relevant | `custom_iv` |
| `cboe.vix1d_summary` | Relevant | Relevant | Relevant | `custom_iv` |
| `cboe.vix_summary` | Relevant | Relevant | Relevant | `custom_iv` |
| `location.summary` | Relevant | Relevant | Relevant | `custom_iv` |
| Movement-reference detail | Short tag in location summary | Relevant | Relevant | `custom_iv` |
| `location.distance` | No | Relevant | Relevant | `custom_iv` |
| `location.current_price` | No | No | Relevant | `custom_iv` |

### 6.3 Levels, references, comparison, and diagnostics

| Field | Compact | Standard | Advanced | Custom |
|---|---|---|---|---|
| `sigma.major_pairs` | No; ATM 1σ range is already summarized | Selected 1σ/2σ/3σ only | Selected | `custom_sigma` and Selected |
| `sigma.intermediate_pairs` | No | No | Selected | `custom_sigma` and Selected |
| `references.enabled` | No | Relevant | Relevant | `custom_references` |
| `comparison.summary` | Attention through primary action only | Relevant | Relevant | `custom_diagnostics` |
| `comparison.details` | No | No | Relevant | `custom_diagnostics` |
| `cboe.configuration` | No | Attention only | Relevant | `custom_diagnostics` |
| `cboe.vix1d_details` | No | Attention only | Relevant | `custom_diagnostics` |
| `cboe.vix_details` | No | Attention only | Relevant | `custom_diagnostics` |
| `validation.components` | Partial only | Attention | Relevant | `custom_validation` |
| `diagnostics.active` | Primary item only | Active concise diagnostics | Active diagnostics, deduplicated | Blocking always; non-blocking detail requires `custom_validation` or `custom_diagnostics` as assigned below |
| `alerts.summary` | No | No | When one or more selectors are enabled | `custom_diagnostics` |

### 6.4 Custom category ownership

Custom uses exactly the six approved toggles:

| Toggle | Owns |
|---|---|
| `custom_session` | Session Map, enabled maps, Anchor/source, expiration/Calendar DTE, strike, and strike reference. |
| `custom_iv` | IV method/capture, ATM legs/summary, divergence value, ATM expected move/range, enabled CBOE one-day summaries, and movement location/distance. |
| `custom_sigma` | All base-selected magnitude price pairs for each enabled valid map family. |
| `custom_references` | Enabled PDH, PDL, PMH, and PML values. |
| `custom_validation` | Component states and actionable contract/input validation messages. |
| `custom_diagnostics` | CBOE configuration/source timing, comparison summary/details, technical diagnostics, current alert summary, and provenance disclosures. |

Rules:

- Overall status is always visible while the dashboard is on.
- Blocking diagnostics remain visible regardless of Custom toggles.
- `Show Review Warnings in Dashboard = false` hides non-blocking warning detail but never changes `REVIEW` or another aggregate state.
- If review detail is hidden, the status surface discloses the hidden notice count as required by validation-status.
- Turning a Custom category off hides only its presentation. Stored inputs and every underlying calculation remain unchanged.
- Turning a category back on restores the same values without reinitialization.
- A field owned by two concerns appears once in the higher-actionability section; it is not duplicated.

Global, Anchor, ATM-input, expiration, strike, attestation, capture-time, divergence, and threshold diagnostics belong to `custom_validation`. CBOE source/finalization/freshness/alignment, custom-source, Auto-feed, benchmark, and comparison diagnostics belong to `custom_diagnostics`. A shared blocker still renders once even if both categories are enabled.

### 6.5 Mode intent and density targets

| Mode | Primary use | Semantic density target |
|---|---|---|
| Compact | Active execution | Status, daily contract context, Anchor, one summary per enabled map, ATM range when relevant, and price location; normally no more than nine populated data lines before physical dashboard compaction. |
| Standard | Normal daily use | Adds method/capture context, selected major levels, enabled references, concise comparison context, and active warnings. |
| Advanced | Configuration review and diagnostics | Exposes every relevant field bundle, every base-selected magnitude, source timing, comparison detail, and active diagnostic within the bounded one-table design. |
| Custom | User-selected categories | Exact union of enabled categories plus mandatory status/blockers; no row-level toggle proliferation. |

The physical dashboard may combine multiple compatible fields in a three-column row. `dashboard-ui` must preserve these semantic masks and define exact row ceilings without silently dropping actionable content.

### 6.6 Warning Detail

- `Concise` shows the corrective action only.
- `Expanded` adds the technical cause and relevant source/capture timing when available.
- Compact remains limited to one visible primary action line; Expanded detail moves to its context cell or tooltip rather than adding a diagnostic list.
- Standard may expand the primary diagnostic but does not expose the full technical inventory.
- Advanced expands every rendered active diagnostic.
- Custom applies the same rule only within the enabled owning category, except that blockers remain mandatory.

Warning Detail changes copy depth only. It does not activate another field, diagnostic, or calculation.

## 7. Sigma Level Preset

### 7.1 Exact shared magnitude masks

The canonical magnitude order is:

`0.25, 0.50, 0.75, 1.00, 1.25, 1.50, 1.75, 2.00, 2.50, 3.00`.

| Preset | Enabled magnitudes | Default |
|---|---|---|
| Core | 1.00, 2.00, 3.00 | No |
| Execution | 0.50, 1.00, 1.50, 2.00, 3.00 | **Yes** |
| Full | All ten canonical magnitudes | No |
| Custom Major | Exact enabled subset of 0.50, 1.00, 1.50, 2.00, and 3.00 | No |

Custom Major initially enables all five exposed major/execution toggles, matching the approved input defaults. The five intermediate magnitudes 0.25, 0.75, 1.25, 1.75, and 2.50 remain available through Full but do not receive individual Custom controls.

### 7.2 Shared-family rule

One resolved base magnitude mask applies identically to every enabled volatility-map family:

- ATM;
- VIX1D; and
- VIX calendar-day equivalent.

This preserves the current shared magnitude behavior and avoids three separate preset controls. Component validity still independently determines whether that family's selected levels can render.

An empty Custom Major subset is allowed as an intentional no-sigma-line presentation. It does not make the underlying map invalid, does not trigger `NO_MAP_SELECTED`, does not hide the Anchor automatically, and does not erase expected-move summaries from dashboard categories that request them. No magnitude is silently re-enabled.

### 7.3 Alert independence

Magnitude visibility and alerts remain independent:

- hiding 0.50σ or 1.50σ does not disable an already enabled alert at that threshold;
- showing a magnitude does not enable its alert;
- the ten alert titles, messages, thresholds, and eligibility gates remain frozen; and
- neither Dashboard Detail nor Chart Level Scope changes alert evaluation.

This behavior must be documented in the affected alert tooltips and migration notes so a hidden line cannot be mistaken for a disabled alert.

## 8. Chart filtering and dashboard-level rules

### 8.1 Dashboard rule

Dashboard sigma fields consume the shared base magnitude mask before Chart Level Scope:

- Compact uses the separate ATM 1σ expected-range bundle and does not list magnitude rows.
- Standard lists selected 1σ, 2σ, and 3σ pairs only.
- Advanced lists every selected magnitude pair.
- Custom with `custom_sigma` lists every selected magnitude pair.

`Chart Level Scope` and `Max Visible Distance` never remove a dashboard value.

### 8.2 ATM chart scope

`Chart Level Scope` resolves after the base mask and applies only to ATM chart lines:

| Scope | ATM chart-line rule |
|---|---|
| All Enabled | Draw every base-selected ATM upper/lower level that is valid. |
| Nearest Pair | Rank all valid base-selected signed ATM levels by absolute point distance to current price and draw the closest two distinct levels. |
| Within Distance | Draw each valid base-selected ATM level whose point distance to current price is no greater than `Max Visible Distance (σ)` multiplied by that level side's ATM 1σ point distance. |

Nearest Pair tie-breaking is deterministic: smaller absolute sigma magnitude first, then the lower price before the higher price. If fewer than two candidates exist, draw only the candidates that exist. If current price is outside the entire map, the two closest levels may both lie on the same side of price; they remain the most operationally relevant levels.

Within Distance has no hidden nearest-level fallback. A deliberately narrow threshold may yield no visible ATM sigma line. This is a presentation result, not invalid data.

### 8.3 Nearest emphasis and label subset

- `Highlight Nearest Sigma Pair` uses the same ATM ranking as Nearest Pair but never forces a line through a scope filter.
- When two or more ATM lines survive the selected scope, the closest two receive the chart-ui emphasis token.
- When one line survives, only that line may be emphasized.
- Label Density operates only on already visible valid lines.
- Family label toggles can further suppress VIX1D/VIX/reference labels but never their lines.
- Exact collision resolution and the interpretation of `Nearest Only` across multiple families belong to `chart-ui`.

## 9. Sigma Zone Fill

The approved zone selector uses existing ATM boundaries:

| Selection | Filled ATM extent |
|---|---|
| Off | No zone boxes visible. |
| Balance | −0.50σ through +0.50σ. |
| Through 1σ | −1.00σ through +1.00σ, preserving Balance/Decision segmentation. |
| Through 2σ | −2.00σ through +2.00σ, preserving 0.50/1.00/1.50/2.00 segmentation. |
| Full Map | −3.00σ through +3.00σ, adding the 2.00–3.00 tail segments. |

Rules:

- Zone Fill applies only when ATM and Anchor geometry are valid.
- It does not force any boundary line visible and does not modify the base magnitude mask.
- It uses already calculated ATM boundaries, including asymmetric upper/lower distances.
- A selected fill disappears immediately when ATM becomes waiting or blocked.
- `Zone Transparency` is the final Pine transparency applied to every active zone; higher values remain lighter.
- Preset colors are derived from the applicable ATM style roles. Custom uses `sigma_color` rather than restoring five separate zone-color controls.
- Zone boxes remain within the frozen 12-box ceiling.

## 10. Visual Style tokens

### 10.1 Semantic roles

All styles resolve these roles:

- `anchor`;
- `sigma-primary` — 1σ;
- `sigma-secondary` — 2σ;
- `sigma-tertiary` — 3σ;
- `sigma-execution` — 0.50σ and 1.50σ;
- `sigma-intermediate` — 0.25σ, 0.75σ, 1.25σ, 1.75σ, and 2.50σ;
- `vix1d-family`;
- `vix-family`;
- `prior-day`; and
- `premarket`.

Positive and negative levels within one role use identical color, pattern, width, and base transparency.

### 10.2 Minimal Institutional

Minimal Institutional is the default. It uses restrained family colors and pattern/opacity hierarchy rather than a different hue for every magnitude.

| Role | Pattern | Width | Transparency |
|---|---|---:|---:|
| Anchor | Solid | 3 | 8 |
| ATM 1σ | Solid | 2 | 8 |
| ATM 2σ | Dashed | 2 | 18 |
| ATM 3σ | Dotted | 1 | 30 |
| ATM 0.50σ / 1.50σ | Dashed | 1 | 25 |
| ATM intermediate | Dotted | 1 | 55 |
| VIX1D family | Dashed | 1 | 20 |
| VIX family | Dotted | 1 | 28 |
| Previous day | Dashed | 1 | 35 |
| Premarket | Dotted | 1 | 40 |

### 10.3 Data-Rich Analytical

Data-Rich Analytical preserves the same fields and levels but increases visual differentiation for research and configuration review.

| Role | Pattern | Width | Transparency |
|---|---|---:|---:|
| Anchor | Solid | 3 | 4 |
| ATM 1σ | Solid | 3 | 0 |
| ATM 2σ | Solid | 2 | 5 |
| ATM 3σ | Dotted | 2 | 10 |
| ATM 0.50σ / 1.50σ | Dashed | 2 | 8 |
| ATM intermediate | Dotted | 1 | 25 |
| VIX1D family | Dashed | 2 | 10 |
| VIX family | Dotted | 2 | 12 |
| Previous day | Dashed | 2 | 20 |
| Premarket | Dotted | 2 | 25 |

Data-Rich may use distinct magnitude hues defined below, but pattern remains a redundant identifier. It does not turn on labels, fills, reference levels, dashboard rows, or maps.

### 10.4 Preset chart palettes

`Theme Contrast = Auto` selects the dark or light token set from chart background context. Explicit Dark or Light forces that token set.

The Auto resolver is fixed:

~~~text
brightness = (red(chart.bg_color) + green(chart.bg_color) + blue(chart.bg_color)) / (3 × 255)
theme      = Light when brightness > 0.50; Dark otherwise
~~~

The comparison is strictly greater than 0.50. This resolver affects tokens only.

| Role | Minimal Dark | Minimal Light | Data-Rich Dark | Data-Rich Light |
|---|---|---|---|---|
| Anchor | #D1D5DB | #374151 | #E5E7EB | #1F2937 |
| ATM execution | #56B4E9 | #0072B2 | #4EA1D9 | #21618C |
| ATM 1σ | #56B4E9 | #0072B2 | #00B4D8 | #006D9C |
| ATM 2σ | #56B4E9 | #0072B2 | #E6B422 | #8A6500 |
| ATM 3σ | #56B4E9 | #0072B2 | #CC79A7 | #8F3F75 |
| ATM intermediate | #8FA8B8 | #64748B | #8FA8B8 | #596B7A |
| VIX1D | #18B68C | #007A5E | #18B68C | #006B52 |
| VIX | #CC79A7 | #8F3F75 | #C77DBB | #7C3A70 |
| Previous day | #9CA3AF | #4B5563 | #B0B7C3 | #44505F |
| Premarket | #A78BFA | #6D4BB2 | #A78BFA | #5B3B9E |

Line hue must not be reused automatically as small label text when it fails the dashboard/chart text contrast target. `chart-ui` may use the theme foreground token for label text while retaining a family-colored marker or border.

### 10.5 Dashboard theme tokens

| Token | Dark | Light | Auto |
|---|---|---|---|
| Surface base | #0B1220 | #F8FAFC | Matching chart-background family |
| Primary text | #F3F4F6 | #111827 | `chart.fg_color` or a contrast-safe derivative |
| Muted text | #B8C0CC | #475569 | Contrast-safe muted foreground |
| Divider/frame | #334155 | #CBD5E1 | Low-emphasis foreground derivative |

`Dashboard Background Transparency` is applied after selecting the surface base. Status roles remain owned by validation-status and their final palette by dashboard-ui/chart-ui.

Minimal uses neutral section accents and family color only where it improves identification. Data-Rich may use subdued family accents in section headings. Neither style uses full-cell saturated color as decoration.

## 11. Custom Visual Style resolution

### 11.1 Custom colors

Custom resolves the approved inputs as follows:

| Role | Source |
|---|---|
| Anchor | `anchor_color` |
| ATM 0.50σ, 1σ, 1.50σ, 2σ, 3σ | `sigma_color` |
| ATM 0.25σ, 0.75σ, 1.25σ, 1.75σ, 2.50σ | `intermediate_color` |
| VIX1D family | `vix1d_color` |
| VIX family | `vix_color` |
| Previous day | `prior_day_color` |
| Premarket | `premarket_color` |

The approved Custom defaults remain #B4B9C3, #56B4E9, #8FA8B8, #009E73, #CC79A7, #9CA3AF, and #7B61A8 respectively.

Custom colors are user-authored and therefore cannot be guaranteed accessible. Theme-safe dashboard text and status symbols remain independent from those colors.

### 11.2 Custom sigma pattern

| Input | Intermediate | 0.50/1.50 | 1σ | 2σ | 3σ |
|---|---|---|---|---|---|
| Hierarchical | Dotted | Dashed | Solid | Dashed | Dotted |
| All Solid | Solid | Solid | Solid | Solid | Solid |
| All Dashed | Dashed | Dashed | Dashed | Dashed | Dashed |

### 11.3 Custom sigma weight

| Input | Intermediate | 0.50/1.50 | 1σ | 2σ | 3σ |
|---|---:|---:|---:|---:|---:|
| Compact | 1 | 1 | 1 | 1 | 1 |
| Standard | 1 | 1 | 2 | 2 | 1 |
| Bold | 1 | 2 | 3 | 2 | 2 |

Custom `sigma_transparency` is the 1σ base. Add 15 for 0.50/1.50, 10 for 2σ, 20 for 3σ, and 35 for intermediate levels, capped at 100.

Anchor remains Solid, width 3, transparency 8. Custom VIX1D remains Dashed/width 1/transparency 20; Custom VIX remains Dotted/width 1/transparency 28. Their colors remain customizable without restoring the removed per-family style inputs.

### 11.4 Custom reference resolution

| Reference Pattern | Previous day | Premarket |
|---|---|---|
| Hierarchical | Dashed | Dotted |
| All Dashed | Dashed | Dashed |
| All Dotted | Dotted | Dotted |

| Reference Weight | Previous day | Premarket |
|---|---:|---:|
| Compact | 1 | 1 |
| Standard | 2 | 1 |
| Bold | 2 | 2 |

`reference_transparency` is the previous-day base. Premarket adds 10, capped at 100.

## 12. Invalid, waiting, partial, and warning presentation

Field masks do not override validation-status:

- **INVALID:** omit unavailable numeric map bundles and substitute aggregate status plus the primary corrective action. Advanced may retain non-numeric configuration facts needed to correct the issue.
- **WAITING:** omit the affected numeric bundle and show the exact wait reason. Do not show a carried level as current.
- **PARTIAL:** preserve every valid component summary/selected level and add the unavailable component state. Compact must identify both what remains usable and what is unavailable.
- **REVIEW:** keep valid numeric fields visible and show warnings according to the mode and `Show Review Warnings`.
- **READY:** show the preset fields without an on-chart success badge; dashboard header still reports `READY`.

Placeholders use an unavailable mark such as `—` only when the field remains structurally necessary. They must not create long rows of meaningless dashes. A component's root cause appears once and derived rows defer to it.

## 13. Upstream amendment `DP-A01` — approved

The originally approved input specification made `Sigma Level Preset` and its Custom Major children active only when `Show ATM Sigma Map` was enabled. The current 1.5.4 renderer applies one magnitude mask to ATM, VIX1D, and VIX.

Approved amendment `DP-A01` requires:

- `level_preset` becomes active when any of `show_atm_map`, `show_vix1d`, or `show_vix` is enabled.
- `custom_050`, `custom_100`, `custom_150`, `custom_200`, and `custom_300` become active when `level_preset = Custom Major` and any volatility map is enabled.
- The tooltip states: “Select sigma magnitudes shared by every enabled ATM, VIX1D, and VIX map. This does not change calculations or alerts.”

`SPEC-input-experience.md` has been amended only for these dependencies, tooltips, and its amendment record. `DP-A01` does not reopen the rest of the approved input inventory.

## 14. Code style and architecture

Use stable constants and resolved masks. A representative Pine v6 style is:

~~~pine
const string LEVEL_CORE = "Core"
const string LEVEL_EXECUTION = "Execution"
const string LEVEL_FULL = "Full"
const string LEVEL_CUSTOM_MAJOR = "Custom Major"

bool presetShows050 = levelPreset == LEVEL_EXECUTION or levelPreset == LEVEL_FULL or
    (levelPreset == LEVEL_CUSTOM_MAJOR and custom050)
bool presetShows100 = levelPreset == LEVEL_CORE or levelPreset == LEVEL_EXECUTION or
    levelPreset == LEVEL_FULL or (levelPreset == LEVEL_CUSTOM_MAJOR and custom100)

bool dashboardShowsAllSelectedLevels = dashboardDetail == DASHBOARD_ADVANCED or
    (dashboardDetail == DASHBOARD_CUSTOM and customSigma)
~~~

Requirements:

- Name input values separately from resolved masks, for example `levelPreset` versus `presetShows050`.
- Resolve each axis once and reuse it in dashboard/chart renderers.
- Use the canonical ascending magnitude order for arrays, dashboard rows, labels, and tie-breaking.
- Keep selection booleans independent from `*MapValid`; final visibility is their conjunction at the renderer boundary.
- Do not branch calculation or alert code on Dashboard Detail, Visual Style, Chart Level Scope, label density, or Custom section toggles.
- Centralize role-to-color/style/width/transparency lookup.
- Cap all transparency additions explicitly at 100.
- Keep persistent arrays and objects fixed; update them on the last bar.
- Do not add unbounded arrays, per-bar objects, a second table, or a new request context.

## 15. Project structure

| Path | Responsibility |
|---|---|
| `SPX_Implied_Sigma_Map.pine` | Canonical hand-edited preset constants, resolved masks, presentation-only derived bundles, and renderer integration. |
| `tests\Run-Tests.ps1` | Preset-mask truth tables, orthogonality checks, token contracts, resource checks, and upstream-amendment assertions. |
| `scripts\Sync-PineVariants.ps1` | Existing deterministic generation; use it rather than editing variants. |
| `Implied_Sigma_Map_Commented.pine` | Generated output only. |
| `Implied_Sigma_Map_Compact.pine` | Generated output only. |
| `SPEC-input-experience.md` | Upstream input inventory; amend only `DP-A01` after approval. |
| `SPEC-dashboard-ui.md` | Future physical table layout consuming this field mask. |
| `SPEC-chart-ui.md` | Future chart renderer consuming this level mask and style-token contract. |
| `docs\validation\` | Exact-source screenshots and separate compilation/replay/live evidence after implementation. |

## 16. Commands

After an authorized implementation:

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1 -Check
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
git diff --check
git diff -- SPX_Implied_Sigma_Map.pine Implied_Sigma_Map_Commented.pine Implied_Sigma_Map_Compact.pine tests SPEC-input-experience.md SPEC-display-presets.md
Get-FileHash -Algorithm SHA256 .\SPX_Implied_Sigma_Map.pine
~~~

Static success does not prove Pine compilation, visual correctness, replay, live timing, alert delivery, cloud save, publication, or Git release state.

## 17. Testing strategy

### 17.1 Static mask tests

Verify:

- Core resolves exactly three magnitudes.
- Execution resolves exactly five magnitudes.
- Full resolves exactly ten magnitudes.
- Custom Major resolves exactly the five user-controlled magnitudes and never exposes an intermediate magnitude individually.
- One base mask is consumed by ATM, VIX1D, and VIX.
- the preset is editable when any volatility map is enabled.
- an empty Custom Major mask remains empty without changing map validity.
- hidden magnitudes do not disable or enable alerts.

### 17.2 Dashboard field-mask tests

Create deterministic fixtures for every field in section 5 and assert the four columns in section 6. Include:

- ATM only;
- VIX1D only;
- VIX only;
- all three maps;
- symmetric and asymmetric ATM;
- no strike, valid strike, missing strike reference, and out-of-range strike;
- no active warning, review warning, wait, partial, and global blocker;
- every Custom toggle independently on/off; and
- review warnings hidden while aggregate `REVIEW` remains true.

The fixtures test semantic inclusion, not physical rows.

### 17.3 Orthogonality tests

For identical non-display inputs:

- switching Dashboard Detail leaves every level price, map-validity flag, comparison result, and alert boolean unchanged;
- switching Visual Style leaves field and line visibility masks unchanged;
- switching Theme Contrast changes only visual tokens;
- switching Chart Level Scope changes only ATM chart-line/label visibility;
- switching Label Density changes labels only;
- switching Sigma Level Preset changes the shared presentation mask but not calculated level values or alerts; and
- switching a Custom category changes only dashboard inclusion.

### 17.4 Deterministic selection tests

Test Nearest Pair with:

- price at Anchor;
- price exactly on an enabled level;
- price between two levels;
- price above +3σ;
- price below −3σ;
- asymmetric upper/lower ATM distances;
- a one-level and empty Custom Major mask; and
- equal-distance ties.

Test Within Distance at zero candidates, exact threshold equality, just above threshold, and asymmetric sides.

### 17.5 Style-token tests

Assert every role resolves a valid color, Pine line pattern, width 1–4, and transparency 0–100 for:

- Minimal Dark/Light;
- Data-Rich Dark/Light;
- Custom default values;
- all Custom sigma pattern/weight combinations;
- all Custom reference pattern/weight combinations; and
- transparency inputs near their maximum.

### 17.6 TradingView validation matrix

For the exact compiled source, inspect:

- all four Dashboard Detail choices with ATM only and all maps;
- all four Sigma Level Presets;
- all three ATM Chart Level Scopes;
- Minimal Institutional and Data-Rich Analytical in dark and light themes;
- Custom with default tokens and one deliberately low-contrast user palette;
- zone fill Off, Balance, Through 1σ, Through 2σ, and Full Map;
- Compact in the target five-pane workspace;
- two instances at separate table positions;
- Standard and Advanced with every enabled reference;
- READY, WAITING, REVIEW, PARTIAL, and INVALID states; and
- alerts at a hidden magnitude to confirm visibility does not gate them.

Record compilation, visual runtime, replay, live market, alert delivery, cloud save/publication, and Git evidence separately.

## 18. Boundaries

### Always

- Keep Dashboard Detail, Sigma Level Preset, Chart Level Scope, Label Density, Visual Style, and Zone Fill orthogonal.
- Preserve every frozen calculation, validity, request, comparison, and alert contract.
- Use the exact field and magnitude masks approved here.
- Keep one shared magnitude selection for all enabled volatility-map families.
- Preserve component-local rendering under `PARTIAL`.
- Use upper/lower-neutral colors plus redundant line patterns.
- Keep Custom category-level, not row-level.
- Preserve stored inactive input values.
- Run synchronization, tests, diff review, exact-source compilation, and proportionate runtime QA after implementation.

### Ask first

- Change a preset's exact field or magnitude mask.
- Make one volatility-map family use a different magnitude selector.
- Add individual intermediate-level Custom toggles.
- Couple a hidden level to its alert selector.
- Make Chart Level Scope affect CBOE maps or dashboard values.
- Make Visual Style alter labels, fills, rows, maps, or reference visibility.
- Change a style token after approval except to fix a demonstrated accessibility defect.
- Add a last-valid presentation or automatic non-empty fallback.
- Exceed the one-table or 70/70/12 object contracts.
- Publish, save to TradingView cloud, recreate alerts, commit, or push.

### Never

- Recalculate a sigma value differently because it is hidden.
- Treat Dashboard Detail as a configuration or validation level.
- Make Data-Rich silently enable more data than Minimal Institutional.
- Use red/green, hue, width, or opacity as the sole identifier.
- Present upper/lower sigma lines as bullish/bearish signals.
- Invent an exchange-aware DTE from calendar dates.
- Render stale prior-session levels as current when a component is waiting or blocked.
- Allocate display objects per bar or expand request topology.
- Edit generated Pine variants directly.

## 19. Success criteria

1. The three preset axes remain distinct in labels, tooltips, resolution, and code.
2. Compact is the default and exposes only the exact Compact field mask.
3. Standard adds daily context, major selected levels, references, comparison summary, and concise warnings without Advanced diagnostics.
4. Advanced exposes every relevant field bundle and every base-selected magnitude within the bounded dashboard architecture.
5. Custom is the exact union of six category toggles plus mandatory status/blockers.
6. Status and blocking conditions cannot be hidden while the dashboard is enabled.
7. Core, Execution, Full, and Custom Major resolve exactly 3, 5, 10, and 0–5 magnitudes respectively.
8. The default Execution set is 0.50σ, 1σ, 1.50σ, 2σ, and 3σ.
9. One base magnitude mask applies identically to ATM, VIX1D, and VIX.
10. The level controls are editable when any volatility map is enabled.
11. An empty Custom Major mask remains empty and does not alter validity.
12. Hidden levels and dashboard modes never change alerts.
13. Chart Level Scope filters only ATM chart lines and never dashboard/CBOE values.
14. Nearest Pair and Within Distance follow the deterministic section 8 rules.
15. Label density never forces or calculates a line.
16. Zone Fill uses existing asymmetric-aware boundaries, forces no lines, and remains within 12 boxes.
17. Minimal and Data-Rich resolve exact approved style tokens but identical visibility.
18. Custom controls resolve exact family ownership, patterns, weights, and capped transparency offsets.
19. Theme-safe dashboard text remains legible independently of Custom chart colors.
20. Calendar DTE is presentation-only, DST-safe, and never described as exchange-aware.
21. INVALID/WAITING suppress unavailable numeric bundles; PARTIAL preserves valid independent components.
22. The exact two-request, ten-alert, one-table, and 70/70/12 contracts remain intact.
23. Static, compilation, visual, replay, live, alert, publication, and Git evidence are reported separately.

## 20. Approval-sensitive decisions

Approval explicitly accepts:

- Compact, Execution, and Minimal Institutional as the three independent defaults;
- the exact dashboard field matrix in section 6;
- presentation-only Calendar DTE with no exchange-calendar inference;
- a shared level mask across ATM, VIX1D, and VIX;
- upstream amendment `DP-A01` so level controls remain editable for CBOE-only configurations;
- the exact Core/Execution/Full/Custom Major masks;
- an allowed empty Custom Major selection with no automatic fallback;
- alert independence from all display masks;
- Chart Level Scope applying only to ATM lines;
- absolute-price ranking for Nearest Pair, including two same-side levels outside the map;
- no hidden nearest fallback for Within Distance;
- the exact Minimal, Data-Rich, and Custom style-token mappings;
- one family color for upper and lower lines; and
- Custom accessibility remaining user-controlled while status/dashboard text stays theme-safe.

## 21. Open questions

No unresolved question blocks approval.

The exact three-column row composition, physical row ceilings, section separators, title/header treatment, label collision algorithm, `Nearest Only` behavior across multiple map families, and low-contrast Custom warning treatment are intentionally delegated to `dashboard-ui` or `chart-ui`. Those specifications must consume, not redefine, the masks and tokens approved here.

## 22. Approval gate

Approve this specification only if the dashboard field matrix, level masks, shared-family rule, display-axis precedence, nearest/distance behavior, zone-fill mapping, style tokens, Custom resolution, and upstream amendment `DP-A01` are acceptable.

Approval advances documentation to `SPEC-dashboard-ui.md`. It does not authorize an implementation plan, Pine edits, TradingView cloud changes, alert recreation, publication, commit, or push.
