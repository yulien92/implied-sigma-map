# Specification: chart-ui

**Status:** Approved — 4 Sep 2026\
**Module ID:** `chart-ui`\
**Parent:** [UI_UX_OVERHAUL_CAPABILITY_MAP.md](UI_UX_OVERHAUL_CAPABILITY_MAP.md)\
**Depends on:** [SPEC-compatibility-contract.md](SPEC-compatibility-contract.md) — approved; [SPEC-input-experience.md](SPEC-input-experience.md) — approved with `DP-A01`; [SPEC-validation-status.md](SPEC-validation-status.md) — approved; [SPEC-display-presets.md](SPEC-display-presets.md) — approved\
**Parallel approved module:** [SPEC-dashboard-ui.md](SPEC-dashboard-ui.md) — approved\
**Baseline release:** 1.5.4\
**Prepared:** 4 Sep 2026

**Approval record:** The user approved this specification on 4 Sep 2026. Its line hierarchy, nearest emphasis, label formats and density, global Nearest Only selection, lane and collision rules, zone treatment, status badge, theme behavior, topology, limitations, testing boundaries, and compatibility amendment `CU-A01` now govern implementation unless explicitly amended.

Drafting this specification does not authorize Pine implementation, TradingView cloud changes, alert recreation, publication, commit, or push.

## 1. Objective

Define a restrained, theme-safe, bounded chart presentation that makes the active volatility structure legible during dense intraday and 0DTE work without changing any price, volatility, validity, comparison, or alert result.

The chart must answer, in order:

1. Where is the Anchor?
2. Which enabled ATM levels are operationally closest to current price?
3. Which 1σ, 2σ, and 3σ structures are primary, secondary, and tertiary?
4. Which visible levels belong to ATM, VIX1D, VIX, previous day, or premarket?
5. Is a selected component waiting, blocked, or only under review?
6. Can the user read the answer in a dense five-pane workspace without turning the chart into a wall of labels?

Success means the default `Minimal Institutional` presentation is immediately scannable, the optional `Data-Rich Analytical` presentation remains coherent, invalid components leave no stale geometry, and every object remains inside an explicitly tested persistent budget.

## 2. Scope

### In scope

- Anchor, ATM, VIX1D, VIX, previous-day, and premarket line treatment.
- Exact consumption of the approved level masks and visual-style tokens.
- ATM-only `Chart Level Scope`.
- Nearest-ATM emphasis.
- Label content, density, family prefixes, tooltips, right-side lanes, and deterministic duplicate suppression.
- Exact `Nearest Only` behavior across enabled families and references.
- Optional ATM sigma-zone boxes.
- One compact on-chart attention badge.
- Dark, light, Auto, and Custom contrast behavior.
- Persistent object allocation, mutation, hiding, and last-bar lifecycle.
- Chart-specific state behavior for `READY`, `WAITING`, `REVIEW`, `PARTIAL`, and `INVALID`.
- Static, compile, visual, replay, and performance acceptance criteria.

### Out of scope

- Dashboard row composition, table dimensions, table lifecycle, or table position.
- Input labels, groups, defaults, activation, or migration semantics already owned by `input-experience`.
- Status truth, diagnostic severity, message priority, suppression, or component validity already owned by `validation-status`.
- Sigma magnitude masks, chart-scope math, zone boundaries, palettes, or base style tokens already owned by `display-presets`.
- Any calculation formula, Anchor resolver, CBOE timing rule, source pairing rule, comparison gate, or alert gate.
- New market-data requests.
- A historical trail of prior-session maps.
- A second table, floating fixed-position warning panel, heatmap, current-price line, or trade-signal marker.
- TradingView publication or live-alert configuration.

## 3. Evidence and accepted constraints

### 3.1 Current repository baseline

Release 1.5.4 currently:

- declares maximums of 70 lines, 70 labels, and 12 boxes;
- allocates 65 lines, 65 labels, and 9 boxes;
- owns 20 line and 20 label handles for each of ATM, VIX1D, and VIX;
- owns one Anchor line/label pair;
- owns four reference line/label pairs;
- owns nine ATM zone boxes;
- creates objects once and mutates them inside the last-bar renderer;
- draws bounded lines and boxes from the active session start to a finite right-side bar;
- uses `extend.none`;
- places ATM, VIX1D, VIX, and reference labels in progressively offset right-side lanes; and
- blanks and makes inactive objects transparent instead of accumulating new history.

The canonical source remains `SPX_Implied_Sigma_Map.pine`. The two alternative Pine files are generated variants.

### 3.2 Inherited contracts

This module consumes without redefining:

- the exact two `request.security()` calls;
- the exact ten `alertcondition()` declarations and their public behavior;
- all frozen calculations and validity gates;
- the canonical magnitude order and shared base mask;
- ATM-only `Chart Level Scope`;
- the exact Minimal, Data-Rich, and Custom tokens;
- the exact zone extents and asymmetric-side geometry;
- the five aggregate states and component visibility rules;
- the one-table dashboard architecture; and
- separate evidence gates for local checks, Pine compilation, visual runtime, replay, live timing, alert delivery, cloud state, and Git state.

### 3.3 Pine v6 evidence

The design relies only on documented Pine v6 behavior:

- labels can contain dynamic series text and can be moved and updated through `label.set_*()`;
- labels remain bar-tethered, unlike tables, so Pine cannot promise a fixed viewport location for the status badge;
- line, box, and label IDs count against declared drawing limits even when their coordinates or content are unavailable;
- lines and boxes accept finite bar-index coordinates and `extend.none`;
- bar-index drawings can be placed up to 500 bars into the future, while the largest specified label lane is only 57 bars ahead;
- visual z-order groups are fixed as Lines, then Boxes, then Labels, then Tables; a script cannot place a box behind a line with an explicit z-index; and
- `chart.bg_color` and `chart.fg_color` expose chart-theme context suitable for token selection and readable label text.

Primary references:

- [TradingView — Text and shapes](https://www.tradingview.com/pine-script-docs/visuals/text-and-shapes/)
- [TradingView — Lines and boxes](https://www.tradingview.com/pine-script-docs/visuals/lines-and-boxes/)
- [TradingView — Visuals overview and z-index](https://www.tradingview.com/pine-script-docs/visuals/overview/)
- [TradingView — Chart information](https://www.tradingview.com/pine-script-docs/concepts/chart-information/)
- [TradingView — Limitations](https://www.tradingview.com/pine-script-docs/writing/limitations/)

### 3.4 Feasibility classification

| Recommendation | Classification | Constraint or implementation note |
|---|---|---|
| Persistent line hierarchy | Fully supported | Mutate the existing bounded line handles. |
| ATM-only scope filtering | Fully supported | Consume the approved mask; do not recalculate levels. |
| Nearest-ATM emphasis | Fully supported | Resolve a presentation token from existing level prices and current price. |
| Dynamic label text and tooltips | Fully supported | Reuse persistent label handles. |
| Right-side family lanes | Fully supported | Maximum future coordinate is `label_offset + 7 <= 57`. |
| Exact-tick duplicate suppression | Fully supported | Deterministic presentation-only comparison. |
| Pixel-perfect collision detection | Not feasible | Pine exposes no label bounds, viewport pixels, or chart zoom. |
| Fixed-corner status badge using a label | Not feasible | Labels are bar-tethered. |
| Last-bar status callout | Supported with limitations | It moves with the last bar and may conflict with third-party drawings. |
| Zone boxes behind all lines | Not feasible | Pine's fixed z-order places Boxes above Lines. |
| High-transparency borderless zones | Supported with limitations | Lines remain visible through the boxes but are still below them in z-order. |
| Auto dark/light tokens | Fully supported | Use the approved background-brightness resolver. |
| Guaranteed contrast for user-authored Custom colors | Not feasible | Custom colors remain user responsibility; label text stays theme-safe. |
| One additional persistent badge label | Fully supported within declared maximum | Authorized by approved amendment `CU-A01` because allocated labels rise from 65 to 66. |

## 4. Recommended visual direction

### 4.1 Minimal Institutional — default

`Minimal Institutional` remains the recommended default because it:

- uses one restrained ATM hue rather than a rainbow of magnitudes;
- communicates hierarchy through pattern, width, opacity, and concise text;
- keeps intermediate levels quiet;
- leaves zone fills off by default;
- labels only key levels by default;
- preserves chart candles as the dominant visual layer; and
- remains appropriate for the target five-pane intraday workspace.

### 4.2 Data-Rich Analytical — alternative

`Data-Rich Analytical` is appropriate for research, configuration review, screenshots, and single-chart analysis. It:

- increases width and opacity;
- differentiates key ATM magnitudes with the approved palette;
- retains redundant line patterns;
- does not turn on additional maps, levels, labels, references, zones, or dashboard rows; and
- carries a higher clutter cost in a compact multi-chart layout.

### 4.3 Rejected directions

| Direction | Reason rejected |
|---|---|
| One color per every sigma magnitude | Excessive visual entropy and poor five-pane performance. |
| Red upper / green lower levels | Implies direction or trade bias and fails non-color accessibility. |
| Full-width warning banner | Consumes chart space and cannot share the single table without coupling modules. |
| A second fixed-position status table | Violates the exact one-table contract. |
| Automatic vertical label nudging | Moves text away from the actual level price and can misrepresent geometry. |
| Per-bar label creation | Grows object history and violates persistent bounded rendering. |
| Automatic override of Custom colors | Makes user-authored color choices unpredictable. |
| A new current-price or current-zone line | Duplicates TradingView price context and adds clutter without a new decision. |

## 5. Chart module and seam

### 5.1 Module

`chart-ui` is one deep presentation module. It owns:

- chart-line visibility planning;
- resolved style application;
- nearest-level presentation ranking;
- label eligibility and content;
- label lanes and duplicate suppression;
- zone visibility and color-role selection;
- status-badge visibility, text, and placement; and
- mutation of the bounded persistent drawing handles.

It does not own calculations or validation truth.

### 5.2 Interface

Conceptually, the renderer consumes:

~~~text
ChartRenderInput
  geometry
    sessionStartBar
    currentPrice
    Anchor
    20 ATM prices
    20 VIX1D prices
    20 VIX prices
    PDH / PDL / PMH / PML
  authority
    existing map-validity flags
    reference availability
    component availability
    aggregate state
    primary diagnostic/action
  selection
    shared base magnitude mask
    ATM chart-scope mask
    family toggles
    label controls
    zone selector
  presentation
    resolved theme
    resolved line tokens
    resolved text tokens
    resolved semantic status pair
~~~

It produces a bounded presentation plan:

~~~text
ChartRenderPlan
  65 line slots
    visible / price / left / right / color / pattern / width / transparency
  65 level-label slots
    visible / price / x lane / text / tooltip / size / text role
  9 zone slots
    visible / top / bottom / left / right / color / transparency
  1 status-label slot
    visible / x / y location / text / semantic foreground / background
~~~

No output from `ChartRenderPlan` may feed a calculation, validity, comparison, or alert input.

### 5.3 Internal seams

Keep these responsibilities separately testable:

1. `resolveLinePlan` — applies existing validity, masks, scope, and style tokens.
2. `rankAtmLevels` — reuses the approved ATM distance and tie-break contract.
3. `resolveLabelCandidates` — applies content, density, family toggles, and line visibility.
4. `resolveNearestLabels` — selects the exact upper/lower global label subset.
5. `assignLabelLanes` — assigns deterministic family/subfamily x offsets.
6. `suppressSameTickDuplicates` — removes only same-lane, same-tick duplicate text.
7. `resolveZonePlan` — applies the approved zone selector without forcing boundary lines.
8. `resolveStatusBadge` — applies the approved mode/state visibility matrix.
9. `applyChartPlan` — mutates existing Pine object IDs on the last bar.

The seam is the resolved plan, not direct access to raw UI inputs from every drawing call.

## 6. Persistent topology and approved amendment

### 6.1 Exact future inventory

Under approved amendment `CU-A01`, the integrated UI implementation will use:

| Resource | Baseline allocated | Proposed allocated | Declared maximum |
|---|---:|---:|---:|
| Tables | 1 | 1 | 1 by contract |
| Lines | 65 | 65 | 70 |
| Labels | 65 | **66** | 70 |
| Boxes | 9 | 9 | 12 |

The 66th label is the single status badge. No other object expansion is authorized.

### 6.2 Approved amendment `CU-A01`

`SPEC-compatibility-contract.md` currently permits allocated inventory to remain or decrease and requires an explicit amendment for expansion.

Approval of this chart specification explicitly approves this narrow amendment:

> Change the allocated inventory contract from 65 lines / 65 labels / 9 boxes to 65 lines / 66 labels / 9 boxes solely to support one persistent on-chart status badge. Keep declared maximums at 70 lines / 70 labels / 12 boxes. Do not add a second table or any data request.

This specification's approval and the compatibility-contract amendment authorize the successor design to allocate the badge, but they do not authorize Pine implementation.

### 6.3 Lifecycle

- Allocate each line, level label, zone box, and the status label at most once per script execution.
- Keep IDs in `var` handles or fixed-size arrays.
- Resolve presentation facts on every bar where required by Pine semantics.
- Mutate drawing objects only in the last-bar render block.
- Do not delete and recreate line, label, or box families when a preset changes.
- Hide inactive lines with fully transparent color.
- Hide inactive level labels and the badge with empty text plus fully transparent foreground/background.
- Hide inactive boxes with fully transparent fill and border.
- Move a hidden object to a safe finite price when its semantic price is `na`; never expose that safe coordinate.
- In the same last-bar update that a component becomes waiting or blocked, hide all of that component's active lines and labels and its dependent ATM zones.
- Never carry a prior valid component forward as a current map.

## 7. Horizontal extent and session behavior

### 7.1 Finite geometry

Use the existing bounded geometry:

~~~text
lineLeftBar  = max(sessionStartBar, bar_index - MAX_DRAWING_BARS_BACK)
lineRightBar = bar_index + label_offset - 1
baseLabelBar = bar_index + label_offset
~~~

Rules:

- `label_offset` remains 1–50.
- Lines and active zone boxes end at `lineRightBar`.
- No line or box uses `extend.right`.
- Label sublanes extend no farther than `baseLabelBar + 7`.
- The largest future x-coordinate is therefore 57 bars, safely below Pine's 500-bar future limit.
- Turning Label Content Off hides labels but does not shorten, extend, or otherwise change visible line geometry.

### 7.2 Session-only presentation

- Draw only the active map from the current resolved session start to the finite right edge.
- Do not leave a prior-session map on chart as a historical trail.
- Preserve the existing Current Session and Next Session Anchor behavior exactly.
- During Bar Replay, move the same persistent objects with replay state; do not claim replay as live evidence.
- Reference levels retain their existing session calculations and availability.
- No visual setting may change session boundaries or Anchor rollover.

## 8. Line hierarchy

### 8.1 Semantic order

The chart hierarchy is:

1. Anchor.
2. ATM 1σ.
3. ATM 2σ.
4. ATM 3σ.
5. ATM execution levels at 0.50σ and 1.50σ.
6. ATM intermediate levels.
7. VIX1D reference-map family.
8. VIX reference-map family.
9. Previous-day references.
10. Premarket references.
11. Zone fills.
12. Diagnostics and warnings as text, not price geometry.

The list expresses visual priority, not calculation priority.

### 8.2 Exact token ownership

Pattern, base width, base transparency, and palette come directly from `SPEC-display-presets.md`:

- Minimal Institutional uses the exact table in section 10.2.
- Data-Rich Analytical uses the exact table in section 10.3.
- Custom uses the exact resolution rules in section 11.
- Upper and lower members of one role are identical in color, pattern, width, and base transparency.
- ATM line color never encodes bullish or bearish direction.
- VIX1D remains dashed and VIX remains dotted under preset and default Custom behavior.
- Previous day and premarket retain redundant pattern differences.

This specification adds only the nearest-emphasis delta in section 9.

### 8.3 Anchor

- Anchor uses its approved solid, width-3 role.
- `Show Anchor` controls both Anchor line eligibility and Anchor label candidacy.
- Anchor price and source remain unchanged.
- The line remains visible whenever its existing Anchor validity is true and the user enables it, even if the shared Custom Major magnitude mask is empty.
- An invalid Anchor never leaves a stale line.

### 8.4 Reference levels

- PDH, PDL, PMH, and PML remain secondary context, not volatility-map inputs.
- Each line requires a supported chart context, its user toggle, and its existing non-`na` value.
- An ATM or CBOE component failure does not hide an independently available reference level.
- A global unsupported-chart blocker hides reference drawings through the existing chart-context gate.
- Reference lines never affect aggregate state, map validity, comparison, or alerts.

## 9. ATM chart scope and nearest emphasis

### 9.1 Scope

Consume the exact approved scope rules:

- `All Enabled` draws every valid base-selected ATM signed level.
- `Nearest Pair` draws the closest two distinct valid base-selected signed ATM levels by absolute point distance.
- `Within Distance` draws valid base-selected ATM levels within the configured side-aware 1σ threshold.
- The exact tie-break is smaller absolute magnitude, then lower price before higher price.
- Fewer than two candidates produce only the candidates that exist.
- The two closest levels may both be above or both be below current price.
- No hidden fallback appears when `Within Distance` yields zero ATM candidates.

VIX1D, VIX, dashboard values, calculations, and alerts do not consume this ATM scope.

### 9.2 Emphasis token

When `Highlight Nearest Sigma Pair` is enabled:

1. Rank only valid ATM lines that survive the selected ATM scope.
2. Emphasize up to the closest two using the same ranking contract.
3. Increase the resolved line width by 1, capped at 4.
4. Decrease the resolved transparency by 12, floored at 0.
5. Preserve the resolved hue and pattern.

The emphasis token:

- never forces a hidden line visible;
- never changes the price or x-coordinates;
- never affects VIX1D, VIX, Anchor, references, zones, dashboard fields, or alerts; and
- may apply even when the corresponding label is hidden by Label Density.

## 10. Label system

### 10.1 Universal rules

- `Level Label Content = Off` hides every Anchor, sigma-family, and reference label.
- Labels use `yloc.price` at the exact corresponding level price.
- Never vertically nudge a level label away from its actual price.
- Use `label.style_none`, left alignment, and a transparent label background for price-level labels.
- Use the approved Tiny, Small, or Normal text size.
- Use theme-safe foreground text rather than blindly reusing a line color.
- Family name, sigma sign/magnitude, and line pattern provide redundant identification.
- A hidden line cannot have a visible label.
- A label setting cannot force a line visible.

### 10.2 Exact family prefixes

Always include a stable prefix on sigma-family labels:

| Family | Prefix |
|---|---|
| ATM manual-IV map | `ATM` |
| VIX1D reference map | `VIX1D` |
| VIX calendar-day-equivalent map | `VIX` |

Do not remove the ATM prefix merely because ATM is the only selected map. Stable prefixes make screenshots, multi-instance layouts, and later family activation unambiguous.

### 10.3 Exact sigma label content

Use a middle dot separator and the dashboard precision contract:

| Level Label Content | Example |
|---|---|
| Sigma + Price | `ATM +1σ · 6500.00` |
| Sigma + Distance | `ATM +1σ · +65.00 pt` |
| Sigma + Price + Distance | `ATM +1σ · 6500.00 · +65.00 pt` |
| Off | No label text. |

Rules:

- The distance in these three content modes is the signed model distance from Anchor, preserving the existing meaning.
- Upper distance is positive; lower distance is negative.
- Prices use `0.00`.
- Distances use `0.00 pt`.
- Zero normalizes to `0.00`, never `-0.00`.
- Unavailable values never render as zero or as a label.

### 10.4 Anchor and reference content

Anchor and reference labels do not pretend to have a sigma magnitude:

- `ANCHOR · 6435.00`
- `PDH · 6461.25`
- `PDL · 6408.50`
- `PMH · 6448.75`
- `PML · 6419.00`

The visible Anchor label uses the concise `ANCHOR` token. Its tooltip contains the full resolved Anchor source and exact price. Reference tooltips expand the abbreviation to Previous Day High, Previous Day Low, Premarket High, or Premarket Low.

### 10.5 Tooltips

Tooltips add detail without increasing visible label width:

- Sigma tooltip: full family name, signed sigma magnitude, price, signed distance from Anchor, and signed current-price delta.
- Anchor tooltip: resolved source plus price.
- Reference tooltip: expanded reference name plus price.

Tooltips are presentation-only and must not make a provenance or live-data claim absent from existing truth.

## 11. Label Density

### 11.1 Eligibility order

Build label candidates only after:

1. component validity;
2. map/reference enablement;
3. shared magnitude mask;
4. ATM Chart Level Scope;
5. line visibility; and
6. family label toggles.

Then apply Label Density. This order ensures labels never create geometry.

### 11.2 Key Levels — default

`Key Levels` includes:

- Anchor when its line is visible;
- every visible 1σ, 2σ, and 3σ line for each label-enabled map family; and
- each visible PDH, PDL, PMH, and PML line when `Show Reference Labels` is enabled.

It excludes 0.25σ, 0.50σ, 0.75σ, 1.25σ, 1.50σ, 1.75σ, and 2.50σ labels even when those lines are visible.

### 11.3 All Enabled

`All Enabled` includes:

- every visible eligible sigma-family line;
- visible Anchor when enabled; and
- visible reference lines when `Show Reference Labels` is enabled.

The exact same-tick suppression in section 13 still applies. `All Enabled` means every distinct eligible label, not a guarantee that multiple duplicate texts occupy the same tick and lane.

### 11.4 Nearest Only

`Nearest Only` is global across the already-visible eligible label candidates from:

- Anchor;
- ATM;
- VIX1D when family labels are enabled;
- VIX when family labels are enabled;
- previous-day references when reference labels are enabled; and
- premarket references when reference labels are enabled.

Selection:

1. Partition candidates into `at or above current price` and `at or below current price` after tick normalization.
2. Select the closest candidate in each partition by absolute point distance.
3. If the same exact-price object wins both partitions, render it once.
4. Fill the second slot, when available, with the closest remaining candidate from either side.
5. If remaining distances tie, choose the above-price candidate, then apply the stable tie-break below.
6. Render no more than two level labels.

Stable equal-distance tie-break:

1. Anchor.
2. ATM.
3. VIX1D.
4. VIX.
5. Previous day.
6. Premarket.
7. Smaller absolute sigma magnitude when both are sigma labels.
8. Lower price.
9. Canonical slot order.

This is a label-only rule. It does not reuse the ATM-only `Nearest Pair` line mask and does not hide lines.

## 12. Distance-to-price annotation

`Show Distance to Price` does not change the selected Label Content mode.

After Label Density and duplicate suppression:

1. Find the nearest visible label at or above current price.
2. Find the nearest visible label at or below current price.
3. Apply the same exact-price de-duplication rule as `Nearest Only`.
4. Append ` · ΔPx +3.25 pt`, ` · ΔPx -2.00 pt`, or ` · ΔPx 0.00 pt` only to those winner labels.

The signed delta is:

~~~text
level price - current price
~~~

Rules:

- It never forces a label through Label Density.
- It never annotates more than two labels.
- It may annotate Anchor or a reference when that is the nearest eligible visible label.
- It is separate from the sigma label's signed model distance from Anchor.
- The `ΔPx` prefix prevents the two distances from being confused.

## 13. Right-side lanes and collision handling

### 13.1 Lane assignment

`Right Label Offset (bars)` defines the first lane, not every family's final x-coordinate.

| Candidate | x-coordinate |
|---|---:|
| Anchor | `baseLabelBar + 0` |
| ATM intermediate magnitudes | `baseLabelBar + 0` |
| ATM 0.50 / 1.00 / 1.50 / 2.00 / 3.00 | `baseLabelBar + 1` |
| VIX1D intermediate magnitudes | `baseLabelBar + 2` |
| VIX1D 0.50 / 1.00 / 1.50 / 2.00 / 3.00 | `baseLabelBar + 3` |
| VIX intermediate magnitudes | `baseLabelBar + 4` |
| VIX 0.50 / 1.00 / 1.50 / 2.00 / 3.00 | `baseLabelBar + 5` |
| PDH / PDL | `baseLabelBar + 6` |
| PMH / PML | `baseLabelBar + 7` |

The stagger:

- separates map families without moving labels off their prices;
- gives major/execution levels a separate sublane from intermediate levels;
- preserves a clean common line endpoint;
- remains deterministic under every preset; and
- stays within the future-coordinate limit.

### 13.2 Exact-tick duplicate suppression

Pine does not expose label pixel bounds or zoom, so this module does not claim automatic pixel collision detection.

It does suppress deterministic duplicates:

1. Normalize each candidate price to the chart's `syminfo.mintick`.
2. Compare candidates only within the same assigned x lane.
3. When two or more candidates share one normalized tick and lane, keep one label.
4. Keep the higher visual-priority candidate using the `Nearest Only` tie-break.
5. For equal family and role, keep the smaller sigma magnitude, then canonical slot order.
6. Leave every underlying line visible.

If `syminfo.mintick` is unavailable or non-positive, skip tick normalization rather than invent a scale.

### 13.3 Honest limitation

Near-but-not-equal labels can still overlap at extreme zoom levels, unusually small volatility, large text size, or with third-party drawings. Mitigation is:

- Key Levels as the default;
- Nearest Only for the densest workspace;
- family/subfamily x lanes;
- user-controlled label size and base offset;
- exact-tick duplicate suppression; and
- an explicit visual QA matrix.

No acceptance record may claim universal no-overlap behavior from a single screenshot.

## 14. Sigma Zone Fill

### 14.1 Exact box mapping

Reuse all nine existing zone boxes:

| Box slots | Price extent | Color role |
|---|---|---|
| 0 | −0.50σ to +0.50σ | ATM execution |
| 1–2 | +0.50σ to +1.00σ and −0.50σ to −1.00σ | ATM 1σ |
| 3–4 | +1.00σ to +1.50σ and −1.00σ to −1.50σ | ATM execution |
| 5–6 | +1.50σ to +2.00σ and −1.50σ to −2.00σ | ATM 2σ |
| 7–8 | +2.00σ to +3.00σ and −2.00σ to −3.00σ | ATM 3σ |

Selection consumes the exact approved extents:

- Off: no boxes.
- Balance: slot 0.
- Through 1σ: slots 0–2.
- Through 2σ: slots 0–6.
- Full Map: slots 0–8.

### 14.2 Rules

- Zones require enabled, valid ATM and valid Anchor geometry.
- Zones use asymmetric upper/lower distances when ATM shape is asymmetric.
- Zones do not depend on ATM Chart Level Scope or the shared magnitude line mask.
- Zones never force a boundary line.
- Zone Transparency is applied unchanged to every visible box.
- Minimal and Data-Rich derive each box color from the mapped ATM role.
- Custom uses `sigma_color` for every active box, as already approved.
- Borders are fully transparent.
- Boxes share `lineLeftBar` and `lineRightBar`.
- A waiting or blocked ATM map hides all nine boxes in the same render update.

### 14.3 Z-order limitation

TradingView places Boxes above Lines and Labels above Boxes. The renderer cannot put zone boxes behind line objects.

Therefore:

- keep the approved default Zone Fill Off;
- keep the default transparency at 92 and the minimum allowed transparency at 70;
- use no box borders;
- verify key lines remain readable through each preset and theme; and
- stop and amend the design if visual QA shows the box layer materially obscures line hierarchy.

Do not replace the boxes with plots, linefills, or a new object family without separate approval and a new topology review.

## 15. On-chart status badge

### 15.1 Visibility

Consume the exact approved matrix:

| On-Chart Status | Visible states |
|---|---|
| Warnings & Errors | `WAITING`, `REVIEW`, `PARTIAL`, `INVALID` |
| Errors Only | `PARTIAL`, `INVALID` |
| Off | None |

`READY` never shows a badge. An informational disclosure alone does not show a badge.

### 15.2 Content

Use one line:

~~~text
{symbol} {aggregate state} · {primary concise action}
~~~

Examples:

- `… WAITING · Wait for confirmed RTH close`
- `! REVIEW · Verify IV capture time`
- `! PARTIAL · ATM unavailable; VIX remains valid`
- `× INVALID · Enter valid ATM IV or enable a valid map`

Rules:

- Copy comes from the centralized validation-status resolver.
- PARTIAL must identify both the unavailable component and what remains usable.
- The badge never lists every active diagnostic.
- Expanded warning detail belongs to the dashboard, not the badge.
- Do not use BUY, SELL, LONG, SHORT, probability, or directional arrow wording.
- Do not silently truncate the primary action. If accepted copy does not fit target viewports, amend the copy contract.

### 15.3 Visual treatment

- One persistent `label.style_label_center` object.
- `x = bar_index`.
- `yloc.abovebar` by default.
- When the dashboard is enabled in a top-row position, use `yloc.belowbar` as a best-effort separation.
- When the dashboard is in a middle or bottom-row position, use `yloc.abovebar`.
- Fixed Tiny text size, independent of Level Label Size.
- Center-aligned text.
- Opaque semantic foreground/background pair inherited exactly from `SPEC-dashboard-ui.md`.
- Status color never inherits dashboard transparency or Custom map colors.

### 15.4 Placement limitation

The badge is a last-bar callout, not a fixed-corner panel. It moves with the latest bar and may overlap a third-party drawing, a second indicator instance, or a user-selected dashboard position in an extreme layout.

TradingView tables float in viewport space but the one-table contract reserves that facility for the dashboard. The implementation must not create another table to simulate a fixed badge.

## 16. Theme, contrast, and accessibility

### 16.1 Theme resolver

Use the exact approved resolver:

~~~text
brightness = (red(chart.bg_color) + green(chart.bg_color) + blue(chart.bg_color)) / (3 × 255)
theme      = Light when brightness > 0.50; Dark otherwise
~~~

`Theme Contrast = Dark` or `Light` explicitly overrides Auto. An explicit mismatch is a user-authored choice; the renderer does not silently switch it.

### 16.2 Text roles

| Text | Role |
|---|---|
| Anchor label | Theme primary text |
| ATM/VIX1D/VIX level labels | Theme primary text |
| PDH/PDL/PMH/PML labels | Theme muted text |
| Nearest `ΔPx` suffix | Same text role as its label |
| Status badge | Exact semantic foreground on semantic background |

Using neutral text means family identity remains readable through the explicit prefix and corresponding line pattern even when a family hue is unsuitable for small text.

### 16.3 Accessibility rules

- State always uses symbol plus word plus action.
- Map family always uses a text prefix plus line pattern, not color alone.
- Upper/lower levels never use red/green direction encoding.
- Target at least 4.5:1 contrast for small preset label and badge text.
- Validate preset palettes in dark and light charts and under protanopia/deuteranopia simulation.
- Keep zone fills optional and low opacity.
- Do not use blinking, animation, or rapid color changes.

### 16.4 Custom colors

Custom line colors are user-authored and cannot be guaranteed accessible.

The P0/P1 treatment is:

- preserve the user's selected line colors;
- keep all label and status text on theme-safe tokens;
- retain pattern and family prefixes as redundant identification;
- disclose in documentation that Custom contrast requires visual verification; and
- include one deliberately low-contrast Custom palette in TradingView QA.

No new `CUSTOM_COLOR_LOW_CONTRAST` diagnostic is added. Such a diagnostic would require a separately approved validation-status amendment and an agreed contrast formula.

## 17. Operational-state chart behavior

| Aggregate state | Valid geometry | Invalid/waiting geometry | Badge |
|---|---|---|---|
| READY | Show according to selection. | None expected for selected components. | Hidden. |
| REVIEW | Keep every valid component visible. | Hide only geometry already blocked by existing truth. | Show in Warnings & Errors. |
| PARTIAL | Keep each independently valid selected component visible. | Hide each waiting/blocked component immediately. | Show in both non-Off modes. |
| WAITING | Show no waiting map geometry; independent references/valid Anchor may remain under their own gates. | Hide waiting map lines, labels, and ATM zones. | Show only in Warnings & Errors. |
| INVALID | Show only independently valid non-map context allowed by existing gates; a global chart blocker hides all drawings. | Hide blocked map geometry and any invalid Anchor geometry. | Show in both non-Off modes. |

Additional rules:

- `NO_MAP_SELECTED` does not fabricate a map. Independently enabled references and a valid enabled Anchor may remain visible.
- An ATM input blocker does not hide a valid VIX1D or VIX map.
- A VIX1D blocker does not hide ATM or VIX.
- A VIX blocker does not hide ATM or VIX1D.
- REVIEW never dims valid numeric geometry merely to look cautionary; the badge carries the warning.
- Status truth never branches calculations or alerts.

## 18. Reference wireframes

### 18.1 Default Minimal Institutional

~~~text
                                              ANCHOR · 6435.00
────────────────────────────────────────────────────────────  Anchor

----------------------------------------------- ATM +1σ · 6500.00
 - - - - - - - - - - - - - - - - - - - - -  ATM +1.50σ line, no key label
------------------------------------------------ ATM +2σ · 6565.00
................................................ ATM +3σ · 6630.00

       candles remain the dominant foreground
~~~

Default VIX1D/VIX are off, zone fill is off, and only enabled PDH/PDL references add context.

### 18.2 All maps with family lanes

~~~text
common finite line edge │  ATM key lane
                        │    VIX1D key lane
                        │      VIX key lane
                        │        prior-day / premarket lanes

------------------------│ ATM +1σ · 6500.00
- - - - - - - - - - - │   VIX1D +1σ · 6492.00
........................│     VIX +1σ · 6487.00
- - - - - - - - - - - │       PDH · 6480.25
~~~

The x stagger separates families while every label remains at its real y price.

### 18.3 Partial state

~~~text
 ! PARTIAL · VIX1D unavailable; ATM remains valid

----------------------------- ATM +1σ · 6500.00
------------------------------------------------ ATM +2σ · 6565.00

VIX1D lines and labels are absent; no stale prior VIX1D map remains.
~~~

### 18.4 Invalid global context

~~~text
 × INVALID · Use a standard time-based chart

No Anchor, map, zone, or reference drawing remains visible.
~~~

These are semantic wireframes, not pixel-accurate TradingView screenshots.

## 19. Code style

The future Pine implementation must:

- keep constants and exact input-option strings centralized;
- preserve canonical ascending magnitude order;
- use typed `na` initialization where required;
- use descriptive `camelCase` local names and `SCREAMING_SNAKE_CASE` constants;
- keep line planning, label planning, zone planning, and object mutation separate;
- prefer small pure helpers for ranking, formatting, masks, lane assignment, and status visibility;
- reuse one canonical formatter for price, point distance, and signed delta;
- reuse one ranking implementation for ATM scope and ATM emphasis;
- avoid repeated family-specific branches when indexed arrays can express the same bounded plan clearly;
- keep fixed-size arrays bounded and never append historical drawing state;
- update object properties only in the last-bar renderer;
- comment the non-obvious fail-closed, tie-break, and z-order intent;
- preserve UTF-8 sigma and status symbols in all generated variants; and
- avoid a new production dependency.

Do not introduce a large generic rendering framework. The module should expose a narrow plan seam and keep TradingView object mechanics behind it.

## 20. Project structure

| Path | Responsibility |
|---|---|
| `SPX_Implied_Sigma_Map.pine` | Canonical hand-edited chart plan and renderer integration after authorization. |
| `SPEC-chart-ui.md` | Product and engineering contract for chart presentation. |
| `SPEC-compatibility-contract.md` | Records approved `CU-A01` before implementation. |
| `SPEC-display-presets.md` | Authoritative masks, style tokens, palettes, and zone boundaries. |
| `SPEC-validation-status.md` | Authoritative state, diagnostic, and badge-visibility semantics. |
| `tests\Run-Tests.ps1` | Static topology, deterministic selection, formatting, and regression contracts after implementation. |
| `scripts\Sync-PineVariants.ps1` | Existing deterministic variant generation. |
| `Implied_Sigma_Map_Commented.pine` | Generated output only. |
| `Implied_Sigma_Map_Compact.pine` | Generated output only. |
| `docs\validation\` | Exact-source compile, visual, replay, live, and alert evidence. |

## 21. Commands

For this documentation phase:

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1 -Check
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
git diff --check
git diff -- SPEC-dashboard-ui.md SPEC-chart-ui.md
Get-FileHash -Algorithm SHA256 .\SPX_Implied_Sigma_Map.pine
~~~

After a separately authorized implementation:

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1 -Check
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
git diff --check
git diff -- SPX_Implied_Sigma_Map.pine Implied_Sigma_Map_Commented.pine Implied_Sigma_Map_Compact.pine tests SPEC-chart-ui.md SPEC-compatibility-contract.md
Get-FileHash -Algorithm SHA256 .\SPX_Implied_Sigma_Map.pine
~~~

Static success does not prove Pine compilation, chart appearance, replay, live timing, alert delivery, cloud state, or publication.

## 22. Testing strategy

### 22.1 Static topology contracts

After implementation, fail the local suite if:

- declared maximums exceed 70 lines, 70 labels, or 12 boxes;
- allocated inventory differs from approved 65 lines, 66 labels, and 9 boxes;
- more than one status label is allocated;
- more than one table exists;
- any line or box uses `extend.right`;
- any drawing family allocates inside an unbounded per-bar path;
- the two-request or ten-alert topology changes;
- `lookahead_on` appears;
- a generated variant differs from canonical executable Pine; or
- a generated variant is edited without synchronized canonical change.

### 22.2 Deterministic line-plan fixtures

Cover:

- every shared magnitude preset;
- empty Custom Major;
- all three ATM Chart Level Scopes;
- exact threshold equality and just-outside Within Distance;
- one, two, and zero ATM candidates;
- price above and below the entire map;
- symmetric and asymmetric ATM distances;
- equal-distance tie cases;
- every map-family validity combination;
- each reference toggle and missing reference value; and
- no stale visibility after VALID to WAITING/BLOCKED transitions.

### 22.3 Style-token fixtures

Assert:

- every role consumes the exact approved pattern, width, transparency, and palette;
- nearest emphasis adds exactly +1 width capped at 4;
- nearest emphasis subtracts exactly 12 transparency floored at 0;
- upper and lower members of one role match;
- VIX1D and VIX patterns remain distinct;
- explicit theme overrides do not alter masks; and
- Custom does not alter label/status text colors.

### 22.4 Label-plan fixtures

Cover every combination of:

- four Label Content choices;
- three Label Density choices;
- three text sizes;
- offsets 1, 8, and 50;
- VIX1D/VIX/reference label toggles;
- single and multiple map families;
- Key Levels exact magnitude subset;
- All Enabled exact candidate count;
- Nearest Only with candidates on both sides, one side only, and exactly at price;
- equal-distance family and magnitude ties;
- current price outside all levels;
- exact-tick duplicates within each lane;
- same-price candidates across different lanes;
- `Show Distance to Price` with zero, one, and two winners;
- positive, negative, and zero signed formatting; and
- tooltip provenance that makes no live-data overclaim.

Properties:

- a label exists only for a visible line;
- label controls never alter line visibility;
- no level label y differs from its line price;
- no label x exceeds `bar_index + 57`;
- same-lane, same-tick output has at most one visible label; and
- Nearest Only has at most two visible level labels.

### 22.5 Zone fixtures

Assert exact visible box slots for Off, Balance, Through 1σ, Through 2σ, and Full Map.

Also test:

- asymmetric top/bottom boundaries;
- empty magnitude mask with a selected zone;
- ATM scope producing zero lines while a selected valid zone remains;
- invalid/waiting ATM hiding every box immediately;
- Custom using `sigma_color` for all boxes;
- no visible border; and
- 9-box inventory unchanged.

### 22.6 Badge fixtures

Test all aggregate states under all three On-Chart Status modes.

Assert:

- READY and INFO-only configurations never show a badge;
- WAITING/REVIEW show only in Warnings & Errors;
- PARTIAL/INVALID show in both non-Off modes;
- PARTIAL names valid and unavailable components;
- text contains symbol, state, and concise action;
- no trade-signal wording appears;
- status colors match the approved semantic pair;
- top-row dashboard positions choose below-bar placement;
- other positions choose above-bar placement; and
- hiding the badge leaves no visible remnant.

### 22.7 TradingView compilation

For the exact successor source:

1. paste or open the canonical synchronized source in an isolated Pine Editor buffer;
2. compile with Pine v6;
3. confirm no compiler problem marker;
4. add or update the indicator on chart;
5. record source SHA-256, displayed version, chart symbol, timeframe, date/time, and screenshot; and
6. do not treat compilation as visual or live evidence.

### 22.8 Visual runtime matrix

Inspect at minimum:

- SPX 2-minute standard chart in the target five-pane 1920×1080 workspace;
- a 2560×1440 single-chart workspace;
- dark and light chart themes;
- Auto plus explicit Dark and Light;
- Minimal and Data-Rich;
- Custom defaults and one deliberately low-contrast palette;
- ATM only, VIX1D only, VIX only, and all maps;
- Execution and Full magnitude masks;
- all three ATM chart scopes;
- all Label Content and Label Density modes;
- Tiny, Small, and Normal labels;
- offsets 1 and 50;
- each zone selector;
- exact/near-coincident levels;
- each aggregate state;
- dashboard top, middle, and bottom positions with the badge;
- two indicator instances at different dashboard positions;
- zoom, pan, collapsed right margin, and expanded right margin; and
- transition from valid to waiting/blocked without stale objects.

Record pixel-level overlap as viewport-specific evidence, not a universal guarantee.

### 22.9 Replay, live, and performance

- Replay must cover session rollover, Next Session waiting/finalization, component loss/restoration, and movement of persistent objects.
- Live timing must be claimed only after an appropriate open-market/source observation.
- Profile the all-maps, Full, All Enabled, Full Map zone, Normal-label case.
- Verify no object-count growth across bars, realtime updates, input changes, and replay movement.
- Alert delivery and publication remain separate and require explicit authorization.

## 23. Boundaries

### Always

- Preserve every frozen calculation, Anchor, request, validity, comparison, and alert contract.
- Consume approved masks and tokens rather than duplicating them.
- Keep ATM Chart Level Scope ATM-only.
- Keep label density and line visibility orthogonal.
- Keep labels on the exact level price.
- Reuse bounded persistent objects.
- Hide unavailable component geometry in the same render update.
- Use theme-safe label text and semantic badge pairs.
- State Pine viewport/collision limitations honestly.
- Run synchronization checks, tests, diff review, exact-source compilation, and applicable runtime QA after implementation.

### Ask first

- Allocate any object beyond 65 lines, 66 labels, and 9 boxes.
- Change declared maximums or create a second table.
- Add a plot, linefill, polyline, or another drawing family.
- Change the `CU-A01` purpose or use its label for another feature.
- Change label density, Nearest Only, lane, or same-tick suppression semantics after approval.
- Add pixel/volatility-based collision heuristics or a new collision input.
- Add a new contrast diagnostic or alter aggregate-state truth.
- Automatically replace a user's Custom color.
- Add historical prior-session maps or right extensions.
- Change a line, zone, or badge setting so it affects calculations or alerts.
- Publish, save to TradingView cloud, recreate alerts, commit, or push.

### Never

- Fabricate, forward-fill, or visually preserve unavailable map values as current.
- Pair CBOE observations by index, nearest timestamp, or adjacent bar.
- Move a level label vertically away from its level to avoid overlap.
- Claim Pine can inspect pixel bounds, zoom, or third-party drawing collisions.
- Encode upper/lower as red/green directional advice.
- Present the indicator as a BUY/SELL signal or probability forecast.
- Create drawings on every bar without bounded reuse.
- Use `extend.right`.
- Add a third data request.
- Change an alert title, message, threshold, direction, or eligibility gate.
- Edit generated Pine variants directly.

## 24. Success criteria

1. Minimal Institutional is the default and preserves the approved exact token table.
2. Data-Rich changes treatment only, not visible fields, levels, maps, or truth.
3. The Anchor, 1σ, 2σ, and 3σ hierarchy is recognizable without magnitude-specific rainbow coloring.
4. ATM Chart Level Scope affects only ATM chart lines and dependent ATM labels.
5. Nearest emphasis affects no more than two already-visible ATM lines and uses the exact +1/−12 token.
6. Label Content produces the exact approved examples and precision.
7. Key Levels, All Enabled, and Nearest Only resolve deterministically.
8. Nearest Only renders no more than two level labels across all eligible families/references.
9. Show Distance to Price annotates no more than two already-visible labels and is distinguishable from Anchor distance.
10. Every visible sigma label has a stable ATM, VIX1D, or VIX prefix.
11. Every level label remains at its actual y price.
12. Family/subfamily lanes never exceed `bar_index + 57`.
13. Same-lane, same-tick duplicates resolve to one label without hiding any line.
14. Zone selector values map to exact existing box slots and force no line.
15. Zone boxes remain borderless, bounded, and immediately hidden when ATM becomes unavailable.
16. The badge follows the exact state/mode matrix and uses one persistent label.
17. PARTIAL retains valid map geometry and identifies both usable and unavailable components.
18. No waiting or blocked component leaves stale active geometry.
19. Preset labels and badge text meet the 4.5:1 target in dark/light QA.
20. Custom line colors never replace theme-safe label or status text.
21. Integrated topology is exactly one table, 65 lines, 66 labels, and 9 boxes after approved `CU-A01`.
22. Declared maximums remain 70 lines, 70 labels, and 12 boxes.
23. The exact two-request and ten-alert contracts remain unchanged.
24. Local static evidence, Pine compilation, visual QA, replay, live timing, alert delivery, cloud state, and Git state are reported separately.

## 25. Risks and mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Full labels remain dense | Candle/chart obstruction | Key Levels default, Nearest Only, lanes, exact-tick suppression. |
| Pine cannot detect pixel overlap | No universal collision guarantee | Honest limitation plus viewport-specific visual matrix. |
| Boxes sit above lines | Zone tint can reduce hierarchy | Off default, high transparency, no borders, exact QA gate. |
| Last-bar badge conflicts with table/drawings | Action state can be obscured | Adaptive above/below placement and movable dashboard; document limitation. |
| Additional badge changes frozen inventory | Silent topology drift | Explicit `CU-A01`, exact count test, no other expansion. |
| Custom colors disappear into background | Reduced line legibility | Theme-safe text, redundant patterns/prefixes, low-contrast QA case. |
| Nearest line and nearest label concepts diverge | User confusion | ATM scope/emphasis and global label selection are separately named and tested. |
| Labels show two types of distance | Misinterpretation | Signed model distance plus explicit `ΔPx` prefix for price delta. |
| Two indicator instances overlap | Visual ambiguity | Separate dashboard positions and explicit no-auto-detection limitation. |
| Status renderer leaks into truth | Calculation regression | One-way plan seam and static dependency tests. |

## 26. Approval-sensitive decisions

Approval accepts:

- Minimal Institutional as the chart default;
- the exact line-priority interpretation;
- the +1 width / −12 transparency nearest-ATM emphasis;
- stable ATM/VIX1D/VIX prefixes;
- exact label formats and tooltips;
- Key Levels, All Enabled, and global Nearest Only behavior;
- the exact global nearest-label tie-break;
- the `ΔPx` suffix contract;
- the eight right-side lane offsets;
- same-lane, same-tick suppression instead of false pixel collision claims;
- the exact nine-box zone/color-role mapping;
- one last-bar `label.style_label_center` status callout;
- adaptive above/below badge placement;
- theme-safe neutral label text;
- no dynamic Custom-contrast diagnostic;
- the state visibility matrix;
- the chart-plan seam;
- the visual/replay/performance validation matrix; and
- approved compatibility amendment `CU-A01`: 65 to 66 allocated labels solely for the badge.

## 27. Open questions

No unresolved question blocks approval.

If TradingView compilation or visual QA proves that `label.style_label_center`, the specified lanes, zone z-order mitigation, status placement, or 66-label topology cannot meet the target viewports, stop and amend this specification. Do not silently add a table, move labels off price, change the masks, or expand object budgets.

## 28. Approval gate

Approve this specification only if the line hierarchy, scope/emphasis behavior, label formats and density, global Nearest Only selection, lane/collision rules, zone treatment, status badge, theme behavior, exact object topology, limitations, and testing boundaries are acceptable.

Approval records the narrow `CU-A01` allocation amendment in `SPEC-compatibility-contract.md` and advances documentation to `SPEC-verification-migration.md`.

Approval does not authorize an implementation plan, Pine edits, TradingView cloud changes, alert recreation, publication, commit, or push.
