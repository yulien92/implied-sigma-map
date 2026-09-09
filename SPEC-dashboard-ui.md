# Specification: dashboard-ui

**Status:** Approved — 4 Sep 2026
**Module ID:** `dashboard-ui`
**Parent:** [UI_UX_OVERHAUL_CAPABILITY_MAP.md](UI_UX_OVERHAUL_CAPABILITY_MAP.md)
**Depends on:** [SPEC-compatibility-contract.md](SPEC-compatibility-contract.md) — approved; [SPEC-input-experience.md](SPEC-input-experience.md) — approved with `DP-A01`; [SPEC-validation-status.md](SPEC-validation-status.md) — approved; [SPEC-display-presets.md](SPEC-display-presets.md) — approved
**Baseline release:** 1.5.4
**Prepared:** 4 Sep 2026

**Approval record:** The user approved this specification on 4 Sep 2026. Its one-table topology, row grammar, physical row ceilings, state layouts, formatting, palette, lifecycle, viewport targets, and row-plan seam now govern downstream UI/UX specifications unless an explicit amendment is separately approved.

Drafting this specification does not authorize Pine implementation, TradingView cloud changes, alert recreation, publication, commit, or push.

## 1. Objective

Replace the current long two-column data dump with one restrained, status-first, three-column operational dashboard for an intraday or 0DTE index-options workflow.

The default Compact experience must answer, in order:

1. Can the selected configuration be used now?
2. Which session, expiration, and Anchor does it describe?
3. What is the current manual ATM IV snapshot and expected move?
4. Which enabled CBOE reference maps are usable?
5. Where is price relative to the selected movement reference?
6. If attention is required, what should the user fix, verify, or wait for?

Success means:

- one persistent table per indicator instance;
- exactly three physical columns and at most 60 physical rows;
- no more than nine populated physical rows in Compact;
- one deterministic row order for each approved Dashboard Detail mode;
- full component-aware `WAITING`, `REVIEW`, `PARTIAL`, and `INVALID` presentation without stale values;
- readable dark and light theme behavior using text, symbols, and semantic surfaces rather than color alone;
- no change to calculations, source selection, validity gates, comparison logic, alerts, or request topology; and
- no empty disabled table continuing to occupy a chart corner.

## 2. Scope

### In scope

- the one-table topology and lifecycle;
- the three-column grammar;
- exact header, section, metric, level, status, and diagnostic row composition;
- row order and physical row ceilings;
- Compact, Standard, Advanced, and Custom layouts;
- READY, WAITING, REVIEW, PARTIAL, and INVALID layouts;
- field packing under the approved `display-presets` masks;
- labels, abbreviations, precision, date/time formatting, alignment, text sizing, separators, and background treatment;
- dark/light dashboard palettes and semantic status colors;
- deterministic overflow prevention and stale-cell clearing;
- table position behavior and known multiple-instance limitations; and
- static, deterministic, compilation, and visual acceptance criteria for this module.

### Out of scope

- chart-line hierarchy, labels, zone fills, label collision, and the on-chart status badge, which belong to `chart-ui`;
- any change to formulas, annualization bases, session rollover, Anchor resolution, CBOE timing, source pairing, or comparisons;
- any change to the two `request.security()` calls or ten `alertcondition()` selectors;
- alert creation, migration, delivery, or publication;
- a second table, interactive scrolling, expandable cards, tabs, or mouse-driven table controls;
- broker automation, options-chain retrieval, or inferred contract provenance; and
- implementation planning or Pine edits.

## 3. Evidence and accepted constraints

### 3.1 Current repository baseline

The current canonical source:

- creates one `2 × 60` persistent table;
- merges its title across both columns;
- clears all 120 cells on the last bar;
- then writes a long key/value list when the dashboard is enabled;
- can populate roughly forty rows when all sections are relevant; and
- uses repeated family-specific source, value, volatility, sigma, freshness, and status rows.

The live design audit found that this table can occupy roughly half the pane width and most of the pane height in the target dark, dense five-pane workspace. It also confirmed that two instances using the same table position can overlap and that the current invalid state leaves a large amount of low-value table content visible.

These observations justify changing table dimensions and composition. They are not compilation or release evidence for the future source.

### 3.2 Inherited contracts

This module consumes without redefining:

- the five aggregate states, four component availability states, diagnostic severities, priority order, and suppression rules from `validation-status`;
- the exact Dashboard Detail field masks, Custom category ownership, Warning Detail behavior, and shared Sigma Level Preset masks from `display-presets`;
- the approved position, text-size, detail, warning, theme, and background inputs from `input-experience`; and
- the one-table, exact-request, exact-alert, line, label, box, fail-closed, and evidence-gate contracts from `compatibility-contract`.

The approved `DP-A01` amendment is already reflected upstream: the shared Sigma Level Preset remains editable whenever any ATM, VIX1D, or VIX volatility map is enabled.

### 3.3 Pine v6 feasibility

TradingView tables support fixed row/column dimensions, nine anchor positions, automatic or percentage cell sizing, per-cell text/alignment/background formatting, selective clearing, deletion, and last-bar updates. They float in the script visual space rather than attaching to chart bars. The official documentation also warns that visible cell capacity depends on screen resolution and the portion of the display assigned to the chart. See [TradingView Pine Script v6 — Tables](https://www.tradingview.com/pine-script-docs/visuals/tables/).

Consequences:

- the design can guarantee a bounded logical row plan but cannot guarantee identical pixel dimensions on every device;
- independent CSS-like padding, responsive breakpoints, table scrolling, and collision detection are unavailable;
- visual rhythm must come from concise text, section bands, alignment, and controlled line breaks;
- calculations must continue on every required bar, while table calls remain in the last-bar rendering path; and
- screenshot QA is required in addition to local static checks.

### 3.4 Feasibility classification

| Recommendation | Classification | Constraint |
|---|---|---|
| One `3 × 60` table, merged fixed header, nine positions, per-cell text/alignment/colors, clear/delete lifecycle | Fully supported | Must remain bounded and use last-bar table calls. |
| Conditional Compact/Standard/Advanced/Custom rows and state-specific content | Fully supported | Inputs trigger script recalculation; the renderer must clear stale cells. |
| Bounded row-plan module with shared writers | Fully supported | Use fixed bounds; do not create an unbounded per-bar structure. |
| Dark/light token resolution and semantic cell colors | Fully supported | Auto contrast is heuristic; explicit Dark/Light remains available. |
| Identical responsive sizing on every viewport | Supported with limitations | Table capacity and visible size depend on device resolution and pane allocation. |
| Independent padding and responsive breakpoints | Simulated workaround | Use section bands, concise strings, alignment, and deliberate line breaks. |
| Multi-family sigma compression | Simulated workaround | Use newline-separated family values inside one magnitude row. |
| Scrollable/collapsible table sections or interactive row expansion | Not recommended / not feasible | Pine tables do not provide these controls. |
| Automatic collision detection or relocation across indicator instances | Not feasible | Each script instance cannot inspect another instance's table. |

## 4. Recommended structure and alternatives

### 4.1 Alternatives considered

| Structure | Advantages | Disadvantages | Decision |
|---|---|---|---|
| Two-column key/value list | Familiar and simple to implement. | Repeats family labels, wastes vertical space, mixes state with data, and recreates the current density problem. | Reject. |
| Unsectioned three-column metric grid | High information density. | Column meaning becomes ambiguous and warnings compete with values. | Reject as the sole grammar. |
| Separate summary and diagnostics tables | Clear conceptual split. | Violates the one-table contract, creates position collisions, and leaves two objects to manage. | Reject. |
| One hybrid three-column table | Keeps one stable object, supports status-first scanning, pairs related values, and compresses sigma families by magnitude. | Requires a disciplined row grammar and explicit mode budgets. | Adopt. |

### 4.2 Final recommendation

Use one hybrid table with:

- a fixed title/status header;
- optional status/action rows immediately below it;
- section bands in Standard, Advanced, and eligible Custom sections;
- key/value/context rows for ordinary metrics;
- lower/upper columns for sigma levels;
- paired low/high columns for market references; and
- a final diagnostics section only when the approved field mask requires it.

The table is not a collection of unrelated cards. It is one ordered operational narrative.

## 5. Dashboard module and seam

### 5.1 Module

The dashboard is one deep module whose implementation owns field eligibility, diagnostic de-duplication, row packing, labels and formats, section insertion, mode ceilings, palette selection, stale-cell clearing, and table painting.

Callers must not know physical row numbers or reproduce mode-specific visibility branches.

### 5.2 Interface

The module interface is the following semantic contract:

~~~text
Input
  resolved display masks
  resolved aggregate/component/diagnostic facts
  existing calculated display values
  position, text-size, theme, and background choices

Output
  one ordered bounded row plan
  then one rendered 3 × 60 TradingView table
  or no table object when Show Dashboard is false
~~~

Each row-plan item contains only row kind, field text, value text, context text, semantic role, per-column alignment, and whether a deliberate line break is required.

This is the test seam. Tests assert the observable row plan and its ceiling rather than duplicating the renderer's internal branches.

### 5.3 Internal seams

The implementation may use private helpers for:

1. status/action resolution;
2. value formatting;
3. section-aware row composition; and
4. final table-cell painting.

Those helpers are internal seams, not new user settings or public contracts. Do not introduce a user-defined type or parallel abstraction solely to satisfy this document if a bounded cursor and small internal helpers are clearer in Pine.

## 6. Physical topology and lifecycle

### 6.1 Fixed capacity

| Constant | Exact value |
|---|---:|
| `DASHBOARD_COLUMNS` | 3 |
| `DASHBOARD_ROWS` | 60 |
| Column indices | 0, 1, 2 |
| Row indices | 0 through 59 |
| Maximum table cells | 180 |
| Persistent tables per script instance | 1 |

The 60-row capacity preserves the baseline row ceiling while adding the third column authorized by the compatibility contract. Only populated rows affect visible height in automatic-sizing mode.

### 6.2 Lifecycle

The future implementation must follow this state machine:

~~~text
Show Dashboard = true and table is na
    create one 3 × 60 table
    merge header cells (0,0) through (1,0) once

Show Dashboard = true and barstate.islast
    clear cells (0,0) through (2,59)
    render the current bounded row plan

Show Dashboard = false and table exists
    delete the table
    assign the table handle to na
~~~

Requirements:

- initialize the handle as `var table dashboard = na`;
- never call `table.new()` on every bar;
- never retain an empty cleared table while the dashboard is disabled;
- never create a second table for warnings, diagnostics, or status;
- never write table cells outside the last-bar renderer;
- calculate series values outside the table-render block when Pine history semantics require it;
- clear the full prior capacity before rendering a smaller mode so no stale row survives; and
- when a cell is rewritten, set all properties it depends on because a `table.cell()` call replaces prior cell properties.

The delete-on-disable rule is deliberate. A cleared persistent table can continue occupying its chart corner and obscure another table even when it appears empty.

### 6.3 Position

- Default: `Top Right`, inherited from `input-experience`.
- All nine TradingView positions remain selectable.
- Position affects only the table anchor.
- No automatic relocation is attempted.
- Pine cannot detect another script instance's table. Two instances at the same position may overlap; the approved input tooltip must continue to disclose this.
- The header includes the chart ticker so two instances placed in different corners remain identifiable.

## 7. Three-column grammar

### 7.1 Ordinary metric rows

| Column | Role | Default alignment |
|---:|---|---|
| 0 | Field | Left |
| 1 | Primary value | Right |
| 2 | Context, source, secondary value, or state | Left |

Examples:

| Field | Primary value | Context |
|---|---|---|
| `Anchor` | `{price}` | `Auto · Prev RTH` |
| `ATM Move` | `±{points} pt` | `{percent} · {lower}/{upper}` |
| `Location` | `{signed sigma}σ` | `{regime} · ATM` |

### 7.2 Header row

- Row 0 is always the header while the dashboard exists.
- Columns 0 and 1 are merged.
- Header text: `{TICKER} SIGMA MAP · {CURRENT|NEXT}`.
- Column 2 shows the exact aggregate symbol and word: `✓ READY`, `… WAITING`, `! REVIEW`, `! PARTIAL`, or `× INVALID`.
- The release version is omitted from Compact and Standard. Advanced and Custom Diagnostics show `v{version}` in column 2 of the Sources section band, without consuming another row.
- `CURRENT` and `NEXT` describe Session Map, not a claim that manual IV is live.

### 7.3 Section rows

Section rows are unmerged and use all three cells:

| Column 0 | Column 1 | Column 2 |
|---|---|---|
| Uppercase section name | Optional subheading | Optional subheading |

Rules:

- do not merge dynamic section rows;
- do not insert blank spacer rows;
- use a neutral section surface and bold text;
- section rows count toward the physical row ceiling; and
- omit an entire section when no approved field in it is eligible.

### 7.4 Sigma rows

Sigma rows switch the grammar:

| Column 0 | Column 1 | Column 2 |
|---|---|---|
| Magnitude | Lower | Upper |

One physical row represents one selected magnitude. Within the Lower and Upper cells, enabled valid families appear in this exact order:

1. `ATM`;
2. `1D` for VIX1D; and
3. `VIX`.

Example:

~~~text
1.00σ | ATM {lower}
      | 1D  {lower}
      | VIX {lower}

      | ATM {upper}
      | 1D  {upper}
      | VIX {upper}
~~~

In the actual table, the family values in each side cell use deliberate newline separators. One enabled family produces one visual line; three families produce three visual lines. A blocked family is omitted from the numeric list and represented by its component/status row; no stale level or dash placeholder remains.

The dashboard always follows the shared base magnitude mask. `Chart Level Scope`, `Nearest Only`, nearest-pair emphasis, label density, and zone-fill choices never filter dashboard values.

### 7.5 Paired reference rows

Market references use:

| Column 0 | Column 1 | Column 2 |
|---|---|---|
| Reference group | Low | High |

- `Previous Day` → `PDL {price}` / `PDH {price}`.
- `Premarket` → `PML {price}` / `PMH {price}`.
- A pair row appears when at least one member is enabled and available.
- If only one member is eligible, the other cell is blank, not zero and not a fabricated value.

### 7.6 Status and diagnostic rows

Status/action rows use:

| Column 0 | Column 1 | Column 2 |
|---|---|---|
| Symbol plus action class or affected component | Exact concise message or corrective action | Technical cause, source/timing context, or component summary |

Rules:

- preserve the catalog's visible meaning;
- keep the validation-status priority order;
- never convert `Unavailable` to `Neutral`;
- never show a number for a blocked component;
- never use color without the symbol and status word;
- Expanded Warning Detail uses the context cell and, only when necessary, one deliberate line break;
- the full actionable meaning must remain visible without hover; and
- a diagnostic already expressed in its owning metric/source row is not repeated in Diagnostics.

## 8. Section order and row composition

### 8.1 Canonical section order

The canonical order is:

1. Header;
2. Primary Action and Component State;
3. Session & Contract;
4. IV & Expected Move;
5. Sigma Levels;
6. Reference Levels;
7. Comparison;
8. Sources;
9. Diagnostics; and
10. Alerts.

Compact removes section bands but preserves the same conceptual order.

### 8.2 Field-to-row packing

| Approved field bundle | Physical row contract |
|---|---|
| `status.overall` | Header column 2. |
| `status.primary_action` | One row immediately after the header when required. |
| `status.components` / `validation.components` | One ordered `ATM · 1D · VIX` component row; in Compact Partial it shares the primary-action context cell. |
| `session.map` + `session.enabled_maps` | One `Session` row. |
| `anchor.summary` + source detail | One `Anchor` row; short source in Compact, full approved source label in expanded modes. |
| `contract.expiration_dte` | One `Expiration` row; packed into `Session` in Compact. |
| `contract.strike` + `contract.strike_reference` | One `ATM Strike` row when eligible. |
| `iv.method` + `iv.capture` | One `IV Snapshot` row in Standard/Advanced and eligible Custom views. Compact moves capture context into `ATM IV` and does not add this row. |
| `iv.atm_summary` + `iv.call_put_legs` + `iv.divergence` | One `ATM IV` row; Compact also packs capture context here, while expanded modes use the separate Snapshot row. Asymmetric legs and divergence occupy the context cell when eligible. |
| `move.atm` + `range.atm_1sigma` | One `ATM Move` row. |
| `cboe.vix1d_summary` | One `VIX1D` row. |
| `cboe.vix_summary` | One `VIX 30D` row. |
| `location.summary` + `location.distance` + `location.current_price` | One `Location` row; detail increases by mode without adding a second row. |
| `sigma.major_pairs` + `sigma.intermediate_pairs` | One row per selected magnitude, combining enabled valid families vertically within Lower/Upper cells. |
| `references.enabled` | At most two paired rows: Previous Day and Premarket. |
| `comparison.summary` | One `Comparison` row. |
| `comparison.details` | At most three additional rows: ATM/VIX1D, ATM/VIX, and VIX1D/VIX plus term/spread context packed where compatible. |
| `cboe.configuration` | At most two rows: Source Contract and Finalization. |
| `cboe.vix1d_details` | At most two rows: VIX1D Source and VIX1D Timing. |
| `cboe.vix_details` | At most two rows: VIX Source and VIX Timing. |
| `diagnostics.active` | One row per residual blocking/warning diagnostic after ownership de-duplication; informational disclosures may share one ordered Info row. |
| `alerts.summary` | One row. |

If a component becomes unavailable, its summary/source row changes to its state and action; the renderer does not add a duplicate numeric row plus an error row.

## 9. Mode layouts and physical row ceilings

### 9.1 Exact ceilings

| Mode | Maximum populated physical rows | Normal target | Section bands |
|---|---:|---:|---|
| Compact | 9 | 7–8 | No |
| Standard | 24 | 18–22 | Yes |
| Advanced | 60 | Configuration-dependent | Yes |
| Custom | 60 | Exact selected-category union | Only for eligible sections |

The header counts as one populated physical row. Cleared unused rows are not part of visible height.

### 9.2 Compact slots

Compact uses these slots in order:

1. Header.
2. Primary Action, only when attention is required.
3. Session plus Expiration/Calendar DTE.
4. Anchor.
5. ATM IV plus capture context, when relevant.
6. ATM Move plus 1σ range, when relevant.
7. VIX1D summary, when relevant.
8. VIX 30D summary, when relevant.
9. Location, when relevant.

In `PARTIAL`, the action row's context cell also carries the ordered component summary. A blocked family summary row may remain in its natural slot, but it replaces the numeric summary and therefore does not expand the ceiling.

Hidden in Compact:

- selected sigma-pair rows;
- PDH/PDL/PMH/PML rows;
- comparison ratios;
- detailed source timing;
- diagnostic inventory beyond the primary action;
- alert summary; and
- release version.

### 9.3 Standard allocation

| Area | Maximum rows |
|---|---:|
| Header | 1 |
| Primary action and component/notice summary | 2 |
| Session & Contract, including section band | 5 |
| IV & Expected Move, including section band | 7 |
| Sigma Levels: section band plus 1σ/2σ/3σ selected rows | 4 |
| Reference Levels: section band plus two paired rows | 3 |
| Comparison: section band plus summary | 2 |
| **Maximum** | **24** |

CBOE or validation attention detail is packed into the two attention rows or replaces the affected family row. Standard never appends an Advanced diagnostic inventory.

### 9.4 Advanced allocation

| Area | Maximum rows |
|---|---:|
| Header | 1 |
| Primary action, component state, and hidden-notice disclosure | 3 |
| Session & Contract | 5 |
| IV & Expected Move | 7 |
| Sigma Levels: section band plus all ten supported magnitudes | 11 |
| Reference Levels | 3 |
| Comparison | 5 |
| Sources | 7 |
| Diagnostics: section band, up to 15 residual actionable rows, and one ordered Info row | 17 |
| Alerts | 1 |
| **Maximum** | **60** |

This is a capacity allocation, not a requirement to render empty rows. Diagnostics first reuse their owning field/source rows. The residual budget is therefore reserved for conditions that cannot be expressed there without duplication.

### 9.5 Custom allocation

Custom is the exact union of the six approved category masks:

- Session & Contract;
- IV & Expected Move;
- Sigma Levels;
- Reference Levels;
- Validation; and
- Diagnostics.

Overall status and blockers remain mandatory. All categories enabled must produce the same semantic content and remain within the same 60-row ceiling as Advanced. A section with no eligible row is omitted even when its Custom toggle is on.

### 9.6 Overflow contract

The row planner must never silently truncate actionable content.

Before release:

1. exhaustive deterministic fixtures must prove every reachable supported row plan is within its mode ceiling;
2. diagnostics must be de-duplicated and co-located according to this specification;
3. informational disclosures may be consolidated, but their codes/meanings remain visible; and
4. no field approved for that mode may be dropped merely to satisfy the ceiling.

The implementation must also include a final bounds guard. If an untested state would exceed row 59, the last row becomes:

| Field | Value | Context |
|---|---|---|
| `× LAYOUT ERROR` | `Dashboard content exceeded its bound.` | `Configuration must not be published.` |

That guard is an implementation-defect signal, not a user validation state. Encountering it blocks release and requires a specification or composition fix.

## 10. State layouts

### 10.1 READY

- Header shows `✓ READY`.
- No action row appears.
- Every eligible valid value follows the chosen detail mask.
- Informational disclosures appear only where the approved mode requires them.
- No green full-row decoration is added.

### 10.2 WAITING

- Header shows `… WAITING`.
- First body row uses the exact highest-priority wait message.
- No prior Anchor/map value is carried forward as active.
- Relevant session/finalization context may remain.
- Numeric sections that depend on the awaited fact collapse rather than fill with dashes.

### 10.3 REVIEW

- Header shows `! REVIEW`.
- Valid maps and values remain visible.
- The first body row provides the primary fix/verify/wait action.
- If review warnings are hidden, the first body row reads `Notices` / `{count} hidden` / `Enable review warnings to inspect.`.
- Hiding warning rows never changes the aggregate state to READY.

### 10.4 PARTIAL

- Header shows `! PARTIAL`.
- Valid families remain visible.
- Blocked/waiting families show a status row in their natural location; their numeric values and levels are omitted.
- Compact combines the primary action and ordered component summary in one row.
- Advanced preserves all relevant diagnostics without repeating the root cause under each dependent field.

### 10.5 INVALID

- Header shows `× INVALID`.
- The first body row states the one highest-priority corrective action.
- Only facts needed to fix or understand the invalid configuration remain.
- Dependent calculations, comparisons, sigma levels, references tied to unsupported chart context, and alerts are omitted.
- The table never displays a field-by-field wall of `—` values.
- No last-valid map, source value, or status remains visible.

## 11. Required wireframes

Placeholders in braces show layout fields, not observed market values.

### 11.1 Compact — READY

Three columns, normally eight populated rows:

~~~text
┌──────────────────────────────────────┬──────────────┐
│ {TICKER} SIGMA MAP · CURRENT         │ ✓ READY      │  Header
├────────────┬─────────────────────────┼──────────────┤
│ Session    │ {expiration} · {DTE}    │ ATM · 1D · VIX
│ Anchor     │ {price}                 │ Auto · Prev RTH
│ ATM IV     │ {daily IV}%             │ {capture time} · {age}
│ ATM Move   │ ±{points} pt            │ {percent}% · {low}/{high}
│ VIX1D      │ ±{points} pt            │ {index} · {daily eq.}%
│ VIX 30D    │ ±{points} pt            │ {index} · {cal-day eq.}%
│ Location   │ {signed distance}σ      │ {regime} · ATM
└────────────┴─────────────────────────┴──────────────┘
~~~

Emphasis: aggregate state, Anchor, ATM Move, and Location.

Hidden: sigma rows, references, ratios, detailed diagnostics, source audit, alerts, and version.

Warning behavior: one action row is inserted below the header, keeping the maximum at nine rows.

### 11.2 Compact — PARTIAL

Three columns, at most nine populated rows:

~~~text
┌──────────────────────────────────────┬──────────────┐
│ {TICKER} SIGMA MAP · CURRENT         │ ! PARTIAL    │
├────────────┬─────────────────────────┼──────────────┤
│ VIX1D ×    │ UNAVAILABLE · Data not usable.│ ATM ✓ · 1D × · VIX ✓
│ Session    │ {expiration} · {DTE}    │ ATM · 1D · VIX
│ Anchor     │ {price}                 │ Auto · Prev RTH
│ ATM IV     │ {daily IV}%             │ {capture time} · {age}
│ ATM Move   │ ±{points} pt            │ {percent}% · {low}/{high}
│ VIX1D      │ × BLOCKED               │ See action above
│ VIX 30D    │ ±{points} pt            │ {index} · {cal-day eq.}%
│ Location   │ {signed distance}σ      │ {regime} · ATM
└────────────┴─────────────────────────┴──────────────┘
~~~

No prior VIX1D value or VIX1D sigma level remains visible.

### 11.3 Standard

Three columns, normally 18–22 and never more than 24 populated rows:

~~~text
┌──────────────────────────────────────┬──────────────┐
│ {TICKER} SIGMA MAP · CURRENT         │ ! REVIEW     │
├────────────┬─────────────────────────┼──────────────┤
│ Verify     │ {primary action}        │ {concise cause}
│ SESSION & CONTRACT                   │              │
│ Session    │ Current · ATM/1D/VIX    │ {expiration} · {DTE}
│ Anchor     │ {price}                 │ {source}
│ ATM Strike │ {strike} · {distance}%  │ {reference} {price}
│ IV & EXPECTED MOVE                   │              │
│ IV Snapshot│ {method}                │ {capture time} · {age}
│ ATM IV     │ {average or C/P}%       │ {divergence when relevant}
│ ATM Move   │ ±{points} pt            │ {percent}% · {low}/{high}
│ VIX1D      │ ±{points} pt            │ {index} · {daily eq.}%
│ VIX 30D    │ ±{points} pt            │ {index} · {cal-day eq.}%
│ Location   │ {signed distance}σ      │ {metric}% · {reference}
│ SIGMA LEVELS                         │ LOWER        │ UPPER
│ 1.00σ      │ ATM/1D/VIX {lower}      │ ATM/1D/VIX {upper}
│ 2.00σ      │ ATM/1D/VIX {lower}      │ ATM/1D/VIX {upper}
│ 3.00σ      │ ATM/1D/VIX {lower}      │ ATM/1D/VIX {upper}
│ REFERENCE LEVELS                     │ LOW          │ HIGH
│ Previous Day│ PDL {price}            │ PDH {price}
│ Premarket  │ PML {price}             │ PMH {price}
│ COMPARISON                            │              │
│ Context    │ {accepted/unavailable}  │ {concise context}
└────────────┴─────────────────────────┴──────────────┘
~~~

Intermediate sigma magnitudes, detailed source audit, comparison ratios, diagnostic inventory, alerts, and version remain hidden.

### 11.4 Advanced

Three columns, configuration-dependent and bounded at 60 populated rows:

~~~text
┌──────────────────────────────────────┬──────────────┐
│ {TICKER} SIGMA MAP · NEXT            │ ! REVIEW     │
├────────────┬─────────────────────────┼──────────────┤
│ Verify     │ {primary action}        │ {expanded technical cause}
│ Components │ ATM {state}             │ 1D {state} · VIX {state}
│ SESSION & CONTRACT                   │              │
│ ... all eligible session/contract rows ...          │
│ IV & EXPECTED MOVE                   │              │
│ ... method, capture, legs, move, CBOE summaries ... │
│ SIGMA LEVELS                         │ LOWER        │ UPPER
│ 0.25σ      │ {family values}         │ {family values}
│ 0.50σ      │ {family values}         │ {family values}
│ ... one row for each selected magnitude ...         │
│ 3.00σ      │ {family values}         │ {family values}
│ REFERENCE LEVELS                     │ LOW          │ HIGH
│ ... enabled reference pairs ...                     │
│ COMPARISON                            │              │
│ ... summary, ratios, spread, term context ...       │
│ SOURCES                               │              │
│ ... source contract, timestamps, age, finality ... │
│ DIAGNOSTICS                           │              │
│ {symbol/code}│ {full action}         │ {technical context}
│ ... every eligible de-duplicated active diagnostic │
│ Alerts      │ {enabled selector count}│ {confirmation} · not delivery
└────────────┴─────────────────────────┴──────────────┘
~~~

Advanced emphasizes auditability. It remains one table and does not change chart lines, calculations, comparison gates, or alerts.

Hidden in Advanced: disabled or irrelevant fields, raw implementation-only flags, and any value suppressed by an owning blocker. No eligible approved field is hidden for density.

### 11.5 INVALID

Three columns, normally three to six populated rows regardless of Dashboard Detail:

~~~text
┌──────────────────────────────────────┬──────────────┐
│ {TICKER} SIGMA MAP · CURRENT         │ × INVALID    │
├────────────┬─────────────────────────┼──────────────┤
│ Fix        │ UNSUPPORTED             │ Use a standard price chart.
│ Context    │ {chart context}         │ Maps hidden
│ Components │ {enabled maps: ×}       │ Global blocker
└────────────┴─────────────────────────┴──────────────┘
~~~

Only the applicable catalog message is shown. Dependent numeric sections are absent rather than rendered as zero, `—`, or last-valid values.

### 11.6 WAITING

Three columns, normally three to six populated rows:

~~~text
┌──────────────────────────────────────┬──────────────┐
│ {TICKER} SIGMA MAP · NEXT            │ … WAITING    │
├────────────┬─────────────────────────┼──────────────┤
│ Wait       │ WAITING                 │ Confirmed RTH close not available yet.
│ Session    │ Next                    │ Await confirmed Anchor
│ Components │ {enabled maps: …}       │ No carried values
└────────────┴─────────────────────────┴──────────────┘
~~~

The exact wait message and component mix come from `validation-status`.

## 12. Terminology and abbreviations

| Full concept | Dashboard label | Compact form | Rule |
|---|---|---|---|
| Session Map | `Session` | Same | Value is Current or Next. |
| Option Expiration | `Expiration` | Packed into Session | Always pair with Calendar DTE when valid. |
| Calendar days to expiration | `Calendar DTE` | `0DTE`, `1DTE`, or `{n}DTE` | Never imply a trading-day calendar. |
| Resolved Anchor | `Anchor` | Same | Source belongs in Context. |
| IV method and capture | `IV Snapshot` | `ATM IV` | Never call manually entered IV live or broker-verified. |
| ATM Expected Move | `ATM Move` | Same | Points first, percentage/range second. |
| VIX calendar-day equivalent | `VIX 30D` | Same | Avoid calling it expiration-matched ATM volatility. |
| Price Location | `Location` | Same | Descriptive only; no directional signal. |
| Previous Day High/Low | `Previous Day` | Hidden | Cells retain PDH/PDL tags. |
| Premarket High/Low | `Premarket` | Hidden | Cells retain PMH/PML tags. |
| VIX1D family in sigma cell | `1D` | Not applicable | Section/header establishes VIX1D meaning. |

Forbidden dashboard wording includes `BUY`, `SELL`, `LONG`, `SHORT`, certainty claims, probability claims, and any claim that a VIX/VIX1D value is contract-specific.

## 13. Formatting rules

### 13.1 Numeric formats

Formatting never changes the stored calculation or comparison precision.

| Value | Exact display precision |
|---|---|
| Anchor, strike, current price, sigma prices, PDH/PDL/PMH/PML | `0.00` |
| Expected-move and sigma distances | `0.00 pt` |
| Call, Put, average daily IV and CBOE daily equivalents | `0.0000%` |
| VIX1D/VIX index values | `0.00` |
| Expected move as percentage | `0.00%` |
| Call/Put divergence and limit | `0.00%` |
| Ratios | `0.00×` |
| Source/capture age | `0.0 min` |
| Move Consumed / Normalized Distance | `0.0%` |
| Signed normalized location | explicit `+` or `−` plus `0.00σ` |
| Calendar DTE | non-negative integer plus `DTE` |

Rules:

- symmetric moves use `±`;
- asymmetric moves use `+{upper} / −{lower} pt`;
- lower prices always appear before upper prices;
- unavailable values use status/action wording, never zero;
- a disabled or irrelevant field is omitted rather than shown as unavailable;
- no false extra decimals are added to dates, state labels, or counts; and
- percentages always include `%` in the value, not only in the field label.

### 13.2 Date and time

| Mode | Date/time form |
|---|---|
| Compact | `HH:mm` in the resolved RTH timezone; Context says `RTH time` and may include `{age} min`. |
| Standard | `YYYY-MM-DD HH:mm`; Context carries the resolved timezone label or age. |
| Advanced / Custom Diagnostics | `YYYY-MM-DD HH:mm` plus explicit configured/resolved timezone and source finality context. |

The display must:

- use the configured RTH timezone from the accepted session contract;
- distinguish user-entered IV Capture Time from CBOE Source Time;
- use `BAR-RELATIVE` on historical/replay freshness disclosures;
- never label bar-relative age as live/current/broker-verified; and
- keep Calendar DTE date arithmetic display-only.

### 13.3 Long text

- Ordinary metric cells remain one visual line.
- Sigma side cells may use one line per enabled valid family.
- Expanded diagnostic context may use at most two visual lines.
- Do not use a hover-only tooltip as the sole carrier of a blocker or warning.
- Do not silently truncate a catalog action.
- Long source symbols and timezone identifiers are allowed in Advanced; Compact and Standard use their approved short context and do not expose that field.

## 14. Typography, alignment, spacing, and borders

### 14.1 Text size

| Input | Body | Header and section |
|---|---|---|
| Tiny | Tiny | Small, bold |
| Small | Small | Normal, bold |
| Normal | Normal | Normal, bold |

Status text uses the header size. Muted context does not become smaller than the selected body size.

### 14.2 Alignment

- Field and prose context: left.
- Scalar numeric values: right.
- Lower and Upper sigma/reference values: right.
- Header title: left.
- Header state: center.
- Section labels: left.
- Symbols remain adjacent to their status word.
- All cells use middle vertical alignment.

### 14.3 Spacing

Pine tables do not expose independent per-cell padding. Therefore:

- do not add blank spacer rows;
- do not pad with repeated spaces;
- use one section band as the separator;
- use concise labels and automatic cell sizing;
- use a single deliberate newline only for multi-family sigma values or Expanded diagnostic context; and
- keep Compact cells single-line except an Expanded primary diagnostic when required.

### 14.4 Borders

- Outer frame width: 1.
- Per-cell border width: 0.
- Section separation: background band, not a grid.
- Status emphasis: semantic status surface in the header/action cell.
- No decorative boxes around every value.

## 15. Theme and status palette

### 15.1 Neutral surfaces

The module inherits Surface base, Primary text, Muted text, and Divider/frame from `display-presets` and adds:

| Role | Dark | Light |
|---|---|---|
| Header surface | `#172B46` | `#DCEAF7` |
| Section surface | `#162033` | `#E8EEF5` |
| Header text | `#F8FAFC` | `#0F172A` |

`Dashboard Background Transparency` applies after resolving the neutral base, header surface, and section surfaces. Its approved range remains 0–40 and default remains 8. The semantic status cells remain the explicit exception below.

### 15.2 Semantic status pairs

Semantic status cells use these foreground/background pairs:

| Role | Dark background | Dark text | Light background | Light text |
|---|---|---|---|---|
| Positive | `#123B2A` | `#BBF7D0` | `#DCFCE7` | `#14532D` |
| Informational | `#123248` | `#BAE6FD` | `#E0F2FE` | `#0C4A6E` |
| Pending | `#2B2548` | `#DDD6FE` | `#EDE9FE` | `#4C1D95` |
| Caution | `#443719` | `#FEF3C7` | `#FEF3C7` | `#713F12` |
| Caution-strong | `#4A2818` | `#FED7AA` | `#FFEDD5` | `#7C2D12` |
| Critical | `#4B1D24` | `#FECACA` | `#FEE2E2` | `#7F1D1D` |

These opaque pairs have calculated contrast ratios of at least 7.79:1. Status cells do not inherit user background transparency because doing so could destroy contrast over an arbitrary chart.

The header's column 2 uses the opaque semantic pair. On an action row, column 0 uses the semantic pair as a compact status chip while columns 1 and 2 retain the neutral dashboard surface and contrast-safe text.

Mapping:

- READY/VALID → Positive;
- INFO → Informational;
- WAITING → Pending;
- REVIEW/WARNING → Caution;
- PARTIAL → Caution-strong; and
- INVALID/BLOCKED → Critical.

### 15.3 Theme behavior

- `Theme Contrast = Auto` uses the exact brightness resolver approved in `display-presets`.
- Explicit Dark or Light forces the corresponding token set.
- Minimal Institutional uses neutral section bands.
- Data-Rich Analytical may add a subdued family accent to a section band, but label text remains contrast-safe.
- Custom chart colors never replace the semantic dashboard text palette.
- No full row uses a saturated map-family color as decoration.
- Every state remains understandable in grayscale because symbol and text are mandatory.

## 16. Viewport and density targets

Automatic sizing is the default because fixed percentage widths would make Compact unnecessarily wide and can clip on smaller panes.

Visual acceptance targets:

| Context | Target |
|---|---|
| Target 1920 × 1080 dense five-pane workspace, Compact, Small | No clipping; no more than 34% of the host pane width and 42% of its height. |
| 1366 × 768 single chart, Compact, Small | No clipping; all text and state visible without changing browser zoom. |
| 1920 × 1080 dense five-pane workspace, Standard, Small | No clipping; no more than 48% of the host pane width and 85% of its height. |
| 1920 × 1080 single-chart review layout, Advanced, Small | No clipping; no more than 60% of chart width and 95% of chart height in the worst valid all-family Full-level fixture. |
| Any supported viewport, dashboard disabled | No table surface, frame, cleared-cell hit area, or corner obstruction remains. |

If an accepted full source symbol or Expanded diagnostic makes a target fail, first shorten only the approved visible label or use a deliberate line break. Do not hide actionable meaning or change values to meet a screenshot target.

Advanced is an audit view, not the default execution view. Compact remains the default for the dense trading workspace.

## 17. Error prevention and stale-state rules

- Aggregate state is resolved before row composition.
- Component validity gates numeric row eligibility.
- A component status row replaces, rather than supplements, an invalid numeric row.
- Switching Advanced → Compact clears all prior rows before repopulation.
- Switching a map off removes its row and family lines from every sigma cell.
- Switching a Custom category off removes only its rows; status and blockers remain.
- Switching Dashboard off deletes the table handle.
- Changing theme rewrites every populated cell's dependent foreground/background attributes.
- Changing text size rewrites every populated cell's size.
- Changing session mode rewrites the header CURRENT/NEXT tag and all relevant dates/times.
- No dashboard choice feeds calculations or alert booleans.
- No stale numeric text may survive a valid → waiting/blocked transition.

## 18. Code style

The future implementation must:

- use `DASHBOARD_COLUMNS` and `DASHBOARD_ROWS` constants rather than magic bounds;
- use one monotonically increasing row cursor;
- guard the cursor before every physical-row write;
- centralize number/date/time formatting;
- centralize semantic role → foreground/background resolution;
- centralize row-kind formatting;
- resolve field masks once and pass/consume them at the dashboard module seam;
- preserve canonical ATM, VIX1D, VIX, and magnitude ordering;
- avoid nested copies of the diagnostic priority resolver;
- avoid one helper per individual field when a shared metric/status/section writer is sufficient;
- keep calculations outside table-cell calls;
- avoid unbounded arrays or per-bar table creation; and
- keep comments focused on non-obvious row packing and fail-closed behavior.

Suggested conceptual helpers:

~~~text
resolveDashboardRows(...)
writeDashboardHeader(...)
writeDashboardSection(...)
writeDashboardMetric(...)
writeDashboardStatus(...)
writeDashboardSigma(...)
clearOrDeleteDashboard(...)
~~~

Names may change during implementation planning, but the single-module interface and observable contracts may not.

## 19. Project structure

| Path | Role |
|---|---|
| `SPX_Implied_Sigma_Map.pine` | Future canonical implementation target; not changed by this specification. |
| `Implied_Sigma_Map_Commented.pine` | Generated variant; never edit directly. |
| `Implied_Sigma_Map_Compact.pine` | Generated variant; never edit directly. |
| `SPEC-dashboard-ui.md` | This dashboard contract. |
| `SPEC-display-presets.md` | Approved field and magnitude masks consumed here. |
| `SPEC-validation-status.md` | Approved state, diagnostic, and suppression contracts consumed here. |
| `SPEC-input-experience.md` | Approved dashboard controls and defaults. |
| `SPEC-compatibility-contract.md` | Frozen behavior and resource ceiling. |
| `tests/` | Future static, deterministic row-plan, formatting, and regression checks. |
| `scripts/Sync-PineVariants.ps1` | Future deterministic variant regeneration. |

No production dependency is required or authorized.

## 20. Commands

Current documentation verification:

~~~powershell
rg -n "^#|Status:|DASHBOARD_|Compact|Standard|Advanced|Custom|WAITING|PARTIAL|INVALID" SPEC-dashboard-ui.md
git diff --check
~~~

Mandatory after any future canonical Pine change:

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1 -Check
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
git diff --check
~~~

TradingView compilation and chart validation are separate manual/runtime evidence gates and cannot be replaced by these commands.

## 21. Testing strategy

### 21.1 Static architecture contracts

The local suite must fail if the future source:

- declares a table other than the one dashboard handle;
- creates a table other than `3 × 60`;
- omits conditional creation or delete-and-`na` behavior;
- clears fewer than columns 0–2 and rows 0–59 before a redraw;
- writes table cells outside the last-bar rendering path;
- writes an unguarded row index;
- reintroduces a two-column row helper as the primary renderer;
- branches formulas, source selection, validity, comparisons, or alert eligibility on a dashboard mode;
- changes the two-request or ten-alert contract;
- exceeds drawing budgets; or
- edits generated variants without canonical synchronization.

### 21.2 Deterministic row-plan fixtures

At minimum, fixtures must assert exact row order, labels, and content class for:

1. Compact READY with ATM only;
2. Compact READY with ATM + VIX1D + VIX;
3. Compact REVIEW with Expanded primary detail;
4. Compact PARTIAL with each family independently blocked;
5. Compact WAITING on Anchor;
6. Compact INVALID for every global blocker;
7. Standard symmetric and asymmetric ATM;
8. Standard with supplied strike/reference;
9. Standard with each reference pair combination;
10. Advanced Full levels with all three families;
11. Advanced with all diagnostics allowed by suppression;
12. Custom with each category alone;
13. Custom with all 64 category combinations;
14. review warnings hidden with a nonzero hidden count; and
15. Dashboard off.

Assertions:

- Compact ≤ 9 rows;
- Standard ≤ 24 rows;
- Advanced/Custom ≤ 60 rows;
- header/status is always first when dashboard is on;
- blockers remain visible in Custom;
- disabled families are absent;
- invalid/waiting families have no numeric values;
- all selected dashboard magnitudes appear regardless of Chart Level Scope;
- sigma family order is ATM, 1D, VIX;
- lower precedes upper;
- no duplicate diagnostic code is rendered; and
- no supported fixture produces `LAYOUT ERROR`.

### 21.3 Property and formatting tests

Use dependency-free deterministic PowerShell fixtures to cover:

- all eight enabled-map combinations;
- all four Dashboard Detail modes;
- all five aggregate states where reachable;
- all four Sigma Level Presets and all 32 Custom Major masks;
- all 16 reference-level masks;
- Concise/Expanded Warning Detail;
- review-warning visible/hidden behavior;
- symmetric/asymmetric ATM formatting;
- missing, zero, negative, and unavailable values;
- positive, zero, and negative signed location;
- 0DTE/1DTE/later calendar dates across DST transitions;
- realtime versus bar-relative capture age wording; and
- exact decimal/unit suffixes.

Tests cross the row-plan interface and assert observable output. They must not lock private helper names or duplicate implementation branches.

### 21.4 TradingView compilation

For the exact future source:

- Pine v6 compiles without diagnostics;
- the one table initializes in every supported position;
- mode/theme/size changes compile and render;
- no runtime table index error occurs; and
- the source fingerprint is recorded separately from local static results.

### 21.5 Visual runtime matrix

Observe and capture:

- Dark, Light, and Auto contrast;
- Minimal Institutional, Data-Rich Analytical, and Custom;
- Compact, Standard, Advanced, and representative Custom unions;
- Tiny, Small, and Normal text;
- top-right default plus all eight other positions;
- READY, WAITING, REVIEW, PARTIAL, and INVALID;
- one, two, and three enabled map families;
- Core, Execution, Full, and empty/non-empty Custom Major;
- Concise and Expanded warnings;
- review warnings hidden;
- Advanced all-family Full-level maximum;
- dense five-pane 1920 × 1080;
- single-chart 1366 × 768;
- dashboard on → off → on;
- Advanced → Compact → Custom transitions; and
- two instances at the same position to confirm the documented overlap limitation rather than claim collision avoidance.

Record clipping, pane coverage, contrast, stale cells, and runtime errors separately.

### 21.6 Regression and evidence separation

The future release still requires independent evidence for:

1. static contracts;
2. Pine compilation;
3. visual runtime;
4. replay;
5. live market timing;
6. alert configuration;
7. alert delivery; and
8. cloud save/publication.

A passing row fixture or screenshot does not prove numeric equivalence or alert delivery.

## 22. Boundaries

### Always

- keep one persistent table;
- keep the dashboard display-only;
- show aggregate status with symbol and text;
- preserve component-level fail-closed behavior;
- clear old cells before a smaller redraw;
- delete the table when disabled;
- preserve exact mode masks and Custom category ownership;
- show all selected dashboard magnitudes independent of chart filtering;
- format unavailable data as status/action, not zero;
- preserve every actionable diagnostic required by the selected mode;
- meet row ceilings before implementation approval; and
- report local, compile, visual, replay, live, alert, and publication evidence separately.

### Ask first

- changing `3 × 60`;
- adding another table or another dashboard category;
- changing the Compact/Standard/Advanced ceilings;
- changing the title or aggregate words;
- changing semantic palette pairs;
- hiding any approved Advanced field;
- adding row-level user toggles;
- introducing scroll/pagination simulation;
- changing the default position, text size, detail mode, or background transparency;
- adding a dependency; or
- changing any upstream calculation, validation, request, alert, or resource contract.

### Never

- create tables per bar;
- leave an empty disabled table occupying a corner;
- use a second table for diagnostics;
- carry a last-valid number into an active waiting/blocked state;
- show zero for unavailable data;
- use color as the sole status signal;
- hide blockers through Custom settings;
- let chart scope filter dashboard levels;
- let dashboard choices affect formulas or alerts;
- silently truncate actionable content;
- imply broker verification, contract provenance, direction, probability, or trade instruction;
- edit generated Pine variants directly; or
- claim TradingView/runtime/publication evidence from local documentation tests.

## 23. Success criteria

This specification is successfully implemented only when all of the following are true:

1. The source owns exactly one `3 × 60` table.
2. Disabled dashboard state leaves no table object or chart-corner obstruction.
3. Compact renders no more than nine physical rows in every supported state.
4. Standard renders no more than 24 physical rows.
5. Advanced and Custom never exceed 60 rows or silently omit approved content.
6. All modes preserve the exact field masks from `display-presets`.
7. The header always exposes ticker, session map, aggregate symbol, and aggregate word.
8. WAITING, PARTIAL, and INVALID states show no stale dependent numbers.
9. Every selected sigma magnitude appears in the dashboard for every enabled valid family, independent of chart filtering.
10. Exact precision, units, time disclosure, and Calendar DTE labels match section 13.
11. Dark/light status pairs meet at least 4.5:1 contrast; the specified pairs remain at or above 7.79:1.
12. Compact and Standard meet the target viewport coverage without clipping.
13. Mode, map, theme, size, warning, and category transitions leave no stale cells.
14. Existing formulas, requests, map validity, comparison acceptability, and alert booleans remain equivalent to baseline for identical semantic inputs.
15. Sync, local tests, diff review, Pine compilation, and visual validation are reported as separate evidence.

## 24. Risks and mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Third column widens the panel | More candle occlusion | Compact string budget, auto sizing, paired rows, viewport acceptance targets. |
| Multi-family sigma cells become tall | Advanced may dominate a small pane | Compact default; one physical magnitude row; Advanced single-chart QA; Tiny option remains available. |
| Long warnings widen or wrap | Status can obscure chart | Exact concise catalog copy; Expanded cause in context; at most one deliberate break. |
| Mode switch leaves stale cells | Misleading old values | Full 3 × 60 clear before every enabled redraw. |
| Disabled empty table collides | Another table remains obscured | Conditional creation and delete-plus-`na` lifecycle. |
| Diagnostic combinations exceed the plan | Actionable content could be lost | Co-location, de-duplication, exhaustive row fixtures, visible internal layout guard, release block. |
| Custom colors reduce contrast | Text becomes unreadable | Semantic/neutral text independent of user chart colors. |
| Device resolution changes capacity | Clipping outside tested layouts | Auto sizing, two reference viewports, explicit limitations, no universal pixel claim. |
| Two indicator instances overlap | One table hides another | User-selectable position and explicit tooltip; no false auto-collision claim. |
| Dense last-bar cell updates cost runtime | Realtime redraw overhead | One table, bounded rows, no per-bar allocation, profiler/visual runtime gate. |

## 25. Approval-sensitive decisions

Approval accepts:

- the hybrid one-table recommendation;
- the exact `3 × 60` topology;
- the delete-on-disable lifecycle;
- the three-column grammars;
- the title/status header;
- the canonical section order;
- the field-to-row packing rules;
- row ceilings of 9, 24, and 60;
- multi-family sigma values packed vertically by magnitude;
- collapsed invalid/waiting layouts;
- exact formatting and abbreviation rules;
- neutral and semantic palettes;
- Compact as the dense-workspace default;
- Advanced as an audit-oriented view;
- viewport targets and known instance-overlap limitation; and
- the row-plan seam and overflow release block.

## 26. Open questions

No unresolved question blocks approval.

If future TradingView compilation or visual QA proves that 180 cells, deliberate line breaks, automatic sizing, or the specified header merge cannot satisfy a tested viewport, stop and amend this specification. Do not silently change dimensions, omit fields, or add a second table.

## 27. Approval gate

Approve this specification only if the one-table architecture, three-column grammar, row budgets, state layouts, wireframes, formats, typography, palette, lifecycle, viewport targets, and implementation boundaries are acceptable.

Approval advances documentation to `SPEC-chart-ui.md`. It does not authorize an implementation plan, Pine edits, TradingView cloud changes, alert recreation, publication, commit, or push.
