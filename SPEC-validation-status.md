# Specification: validation-status

**Status:** Approved — 4 Sep 2026\
**Module ID:** `validation-status`\
**Parent:** [UI_UX_OVERHAUL_CAPABILITY_MAP.md](UI_UX_OVERHAUL_CAPABILITY_MAP.md)\
**Depends on:** [SPEC-compatibility-contract.md](SPEC-compatibility-contract.md) — approved; [SPEC-input-experience.md](SPEC-input-experience.md) — approved\
**Baseline release:** 1.5.4\
**Prepared:** 4 Sep 2026

**Approval record:** The user approved this specification on 4 Sep 2026. Its status vocabulary, aggregate resolver, component boundaries, diagnostic catalog, warning formulas, suppression rules, and visibility effects now govern downstream UI/UX specifications unless an explicit amendment is separately approved.

**Amendment record:** `CC-A05` was approved on 29 Dec 2026 for `2.0.0-rc.5`: expands the diagnostic catalog from 32 to 34 stable codes by adding warning-only `ANCHOR_CAPTURE_DRIFT` (`SCOPE_ATM`, `SEVERITY_WARNING`, `ACTION_VERIFY`) and informational `INTRADAY_RTH_ALIGNMENT` (`SCOPE_ATM`, `SEVERITY_INFO`, `ACTION_INFO`, folded into the consolidated `i Info` disclosure row). Neither code alters map validity, geometry, comparison acceptability, or alert eligibility.

## 1. Objective

Replace the current single-message priority chain with an operational status system that tells the trader, in this order:

1. whether any selected map is usable;
2. which component needs attention;
3. whether the condition requires a user correction, an external wait, or only review; and
4. what remains valid and visible while another component is unavailable.

The result must be compact enough for a dense intraday workspace, explicit enough for manual options-IV provenance, and accessible without relying on color. It must preserve every formula, source, timestamp, component-validity flag, comparison gate, and alert gate frozen by the compatibility contract.

This specification owns diagnostic semantics, status aggregation, suppression, action wording, and visibility effects. `display-presets`, `dashboard-ui`, and `chart-ui` own the final row composition, dimensions, palette, typography, and positioning.

## 2. Scope

### In scope

- Define one status vocabulary for the dashboard and on-chart badge.
- Separate diagnostic severity from operational availability.
- Preserve component-local fail-closed behavior for ATM, VIX1D, VIX, comparisons, and alerts.
- Replace the single `validationMessage` priority chain with deterministic diagnostics that do not hide simultaneously active conditions.
- Add warning-only IV capture-age and Call/Put divergence diagnostics approved in the input specification.
- Define diagnostic precedence, cascade suppression, actionability, and concise microcopy.
- Define static, numerical, state-transition, TradingView, accessibility, and compatibility acceptance tests.

### Out of scope

- Changing any calculation, annualization basis, Anchor rule, CBOE request, source timestamp rule, freshness rule, `mapIsValid`, `comparisonAcceptable`, or alert condition.
- Adding automatic broker data, inferred expiration, inferred strike, or inferred entitlement.
- Defining dashboard dimensions, exact row budgets, visual palette values, chart line styles, or display-preset content.
- Retaining an invalid component's prior levels as an apparently active “last valid” map.
- Pine implementation, publication, alert recreation, or release.

## 3. Current-state baseline

The 1.5.4 implementation already derives independent `atmMapValid`, `vix1dMapValid`, and `vixMapValid` flags. Overall `mapIsValid` requires a valid Anchor, at least one enabled map, and at least one valid enabled map. This is the correct behavioral foundation and remains frozen.

The current presentation compresses many conditions into one ordered `validationMessage`. As a result:

- only the first active condition is visible in Overall Status;
- a local VIX or VIX1D failure can read like a global failure even while ATM remains usable;
- expected waits and invalid configurations share similar yellow/red treatments;
- comparison-only warnings compete with map-availability failures;
- related messages are repeated across overall, component, and comparison rows; and
- status meaning depends too heavily on color and long uppercase strings.

The redesign changes that presentation model only. It does not reinterpret the underlying truth flags.

## 4. Status model

### 4.1 Three separate concepts

The implementation must keep these concepts distinct:

| Concept | Values | Purpose |
|---|---|---|
| Component availability | `DISABLED`, `VALID`, `WAITING`, `BLOCKED` | States whether ATM, VIX1D, or VIX can render now. |
| Diagnostic severity | `VALID`, `INFO`, `WARNING`, `BLOCKING` | States how seriously one condition should be presented. |
| Aggregate operational state | `READY`, `WAITING`, `REVIEW`, `PARTIAL`, `INVALID` | Gives one concise headline for the selected configuration. |

`WAITING` and `PARTIAL` are operational states, not diagnostic severities. A component can be waiting because of an informational temporal condition, and the aggregate can be partial because another component remains valid.

### 4.2 Semantic tokens

Every visible state must combine a symbol, a text label, and a semantic color role:

| Meaning | Symbol | Text | Semantic color role |
|---|---:|---|---|
| Valid/ready | `✓` | `READY` or `VALID` | positive |
| Information | `i` | `INFO` | informational |
| Expected wait | `…` | `WAITING` | pending |
| Review required | `!` | `REVIEW` | caution |
| Partial availability | `!` | `PARTIAL` | caution-strong |
| Invalid/unavailable | `×` | `INVALID` or `BLOCKED` | critical |

Final colors belong to `dashboard-ui` and `chart-ui`. The palette must not make red-versus-green recognition the only way to distinguish a state.

### 4.3 Aggregate-state resolver

The aggregate state must be derived after the existing component-validity flags and the new diagnostic facts are known. It must follow this exact order:

```text
if enabledMapCount == 0 or a global blocking condition is active
    INVALID
else if validEnabledMapCount == 0
    WAITING when every enabled map is unavailable only because of an expected temporal wait
    INVALID otherwise
else if validEnabledMapCount < enabledMapCount
    PARTIAL
else if one or more active WARNING diagnostics exist
        or a relevant ATM-to-CBOE comparison is unacceptable while every enabled map remains valid
    REVIEW
else
    READY
```

Rules:

- `validEnabledMapCount` remains the exact count already derived from the frozen component-validity flags.
- A global blocking condition is a non-standard chart, an unsupported automatic Anchor timeframe, or an invalid/unavailable Anchor that is not an expected RTH-close wait.
- An active `INFO` diagnostic never demotes an otherwise `READY` configuration.
- A comparison is relevant when VIX or VIX1D is enabled, matching the existing comparison-status boundary. If all selected maps are valid but the frozen `comparisonAcceptable` flag is false, the aggregate is `REVIEW`; comparison unavailability never makes a valid map `PARTIAL` or `INVALID`.
- A warning can produce `REVIEW` only when every enabled map is valid. If any enabled component is waiting or blocked while another is valid, `PARTIAL` takes precedence.
- `PARTIAL` never authorizes the blocked component. It states that at least one independently valid selected map remains usable.
- A mix of waiting and blocked components with no valid map is `INVALID`, not `WAITING`.
- The resolver is presentation-only and must never feed `anchorValid`, any `*MapValid` flag, `mapIsValid`, `comparisonAcceptable`, source selection, or alert eligibility.

### 4.4 Component availability resolver

For each enabled map:

1. `VALID` means its existing `*MapValid` flag is true.
2. `WAITING` means its flag is false solely because the required confirmed RTH close, exact CBOE final observation, or post-final host update has not yet arrived.
3. `BLOCKED` means its flag is false for any other active invalid or unavailable condition.
4. `DISABLED` means its map selector is off; it is excluded from enabled and valid counts.

The comparison surface is not a map component and never participates in `validEnabledMapCount`. It remains available only when the frozen `comparisonAcceptable` truth is satisfied. Alerts remain an ATM-dependent output and continue to use the exact frozen `alertEventAllowed` gate.

## 5. Scope and fail-closed effects

### 5.1 Diagnostic scopes

| Scope | Affected output | Unaffected output |
|---|---|---|
| Global/chart | All maps, dependent metrics, and alerts | None |
| Anchor | All price-map geometry and ATM alerts | Input diagnostics that do not require geometry |
| ATM | ATM levels, zones, ATM-dependent metrics, and ATM alerts | Independently valid VIX1D/VIX maps |
| VIX1D | VIX1D levels and VIX1D-dependent comparisons | ATM and VIX when independently valid |
| VIX | VIX levels and VIX-dependent comparisons | ATM and VIX1D when independently valid |
| CBOE shared | Both selected CBOE maps or only cross-source comparison, according to the diagnostic | Independently valid ATM geometry |
| Comparison | Comparison classification only | All independently valid map geometry and ATM alerts |
| Presentation | Status copy or visibility only | All calculations, maps, comparisons, and alerts |

### 5.2 Visibility matrix

| Active condition | ATM | VIX1D | VIX | Comparison | ATM alerts |
|---|---|---|---|---|---|
| Global chart blocker | Hidden | Hidden | Hidden | Unavailable | Disabled |
| Anchor blocker | Hidden | Hidden | Hidden | Unavailable | Disabled |
| Expected RTH-close wait | Hidden | Hidden | Hidden | Unavailable | Disabled |
| ATM blocker | Hidden | Unchanged if valid | Unchanged if valid | ATM-dependent comparisons unavailable | Disabled |
| VIX1D blocker/wait | Unchanged if valid | Hidden | Unchanged if valid | VIX1D-dependent comparisons unavailable | Unchanged by this condition |
| VIX blocker/wait | Unchanged if valid | Unchanged if valid | Hidden | VIX-dependent comparisons unavailable | Unchanged by this condition |
| Cross-source timestamp mismatch | Unchanged | Unchanged | Unchanged | Unavailable | Unchanged |
| Expiration/strike/attestation warning | Unchanged | Unchanged | Unchanged | Unacceptable under the existing gate | Unchanged |
| Capture-age/divergence warning | Unchanged | Unchanged | Unchanged | **Unchanged by the new warning** | Unchanged |
| Custom CBOE source-unit warning | Unchanged | Unchanged if valid | Unchanged if valid | Unacceptable under the existing gate | Unchanged |

“Unchanged” means the existing frozen validity and eligibility rules decide the output. No warning may manufacture eligibility.

### 5.3 No stale visual carry-forward

When an enabled component becomes `WAITING` or `BLOCKED`, its persistent line, label, and zone objects must be hidden or set to unavailable during the same last-bar render update. A prior valid value must not remain visible as though it still described the active session.

The implementation may retain bounded object handles for reuse, but it may not present a “last valid map” unless a future separately approved feature defines explicit historical styling, timestamp labeling, and non-actionable semantics.

## 6. Diagnostic catalog

Each diagnostic has one stable code, one scope, one severity, one concise message, one action class, and one defined effect. Codes are internal contracts; visible text remains English for consistency with the approved input specification.

Action classes are:

- **Fix:** user can correct an input or chart setting now.
- **Wait:** an expected external/session/host event is outstanding.
- **Verify:** user must review provenance, timing, or interpretation.
- **Info:** no correction is required.

### 6.1 Global and Anchor diagnostics

| Code | Severity | Action | Visible message | Availability/effect |
|---|---|---|---|---|
| `CHART_NON_STANDARD` | BLOCKING | Fix | `UNSUPPORTED · Use a standard price chart.` | Global blocker; all maps, metrics, and alerts fail closed. |
| `ANCHOR_TIMEFRAME_UNSUPPORTED` | BLOCKING | Fix | `UNSUPPORTED · Use a supported Anchor timeframe or Manual Price.` | Global Anchor blocker in Automatic mode. Manual Price remains subject to the standard-chart contract. |
| `NO_MAP_SELECTED` | BLOCKING | Fix | `MISSING · Enable at least one map.` | Aggregate `INVALID`; no component is enabled. |
| `WAIT_RTH_CLOSE` | INFO | Wait | `WAITING · Confirmed RTH close not available yet.` | All enabled maps are `WAITING` when they share the unavailable Anchor. |
| `ANCHOR_INVALID` | BLOCKING | Fix | `INVALID · Check the Anchor source or Manual Price.` | Global Anchor blocker. |

### 6.2 ATM and manual-contract diagnostics

Manual-contract diagnostics are relevant when the ATM map is enabled or an enabled CBOE map exposes ATM-to-CBOE comparison context. They do not infer broker facts.

| Code | Severity | Action | Visible message | Availability/effect |
|---|---|---|---|---|
| `ATM_IV_INVALID` | BLOCKING | Fix | `INVALID · Check Call and Put IV inputs.` | ATM `BLOCKED` when enabled and ATM-dependent comparison unavailable; ATM alerts disabled; independent CBOE maps remain eligible. |
| `EXPIRATION_MISSING` | WARNING | Fix | `MISSING · Add Expiration.` | ATM geometry remains eligible; frozen comparison gate remains unacceptable. |
| `EXPIRATION_INVALID` | WARNING | Fix | `MISMATCH · Check Expiration.` | ATM geometry remains eligible; frozen comparison gate remains unacceptable. |
| `STRIKE_REFERENCE_MISSING` | WARNING | Fix | `MISSING · Add the IV-capture underlying price.` | Active only when a strike is supplied and its explicit reference is missing; comparison remains unacceptable. |
| `STRIKE_DISTANCE_EXCEEDED` | WARNING | Verify | `MISMATCH · ATM Strike exceeds the distance limit.` | ATM geometry remains eligible; comparison remains unacceptable. |
| `ATTESTATION_EXPIRATION_MISSING` | WARNING | Verify | `UNVERIFIED · Confirm IV matches Expiration.` | Geometry remains eligible; comparison timing remains unacceptable. |
| `ATTESTATION_CAPTURE_MISSING` | WARNING | Verify | `UNVERIFIED · Confirm Current IV Snapshot.` | Geometry remains eligible; comparison timing remains unacceptable. |
| `CAPTURE_TIME_MISSING` | WARNING | Fix | `MISSING · Add IV Capture Time.` | New warning only; no effect on geometry, comparison, or alerts. |
| `CAPTURE_TIME_STALE` | WARNING | Verify | `STALE · IV capture is {age} min old; limit {limit}.` | New warning only. |
| `CAPTURE_TIME_FUTURE` | WARNING | Fix | `MISMATCH · IV Capture Time is ahead of the reference clock.` | New warning only. |
| `CAPTURE_TIME_BAR_RELATIVE` | INFO | Info | `INFO · IV age is bar-relative; live freshness unverified.` | Historical/replay disclosure only. |
| `IV_DIVERGENCE_HIGH` | WARNING | Verify | `DIVERGENCE · Call/Put IV differs by {value}%; limit {limit}%.` | New warning only; no effect on geometry, comparison, or alerts. |

### 6.3 CBOE component and timing diagnostics

| Code | Scope | Severity | Action | Visible message | Availability/effect |
|---|---|---|---|---|---|
| `CBOE_FINALIZATION_TF_UNSUPPORTED` | Selected CBOE components | BLOCKING | Fix | `UNSUPPORTED · Next Session finalization needs a supported timeframe.` | Selected Next Session CBOE maps `BLOCKED`; ATM remains eligible. |
| `CBOE_SOURCE_TF_INVALID` | Selected CBOE components | BLOCKING | Fix | `INVALID · CBOE Source Timeframe must not exceed chart timeframe.` | Selected CBOE maps `BLOCKED`; ATM remains eligible. |
| `CBOE_FINAL_TIME_MISALIGNED` | Selected CBOE components | BLOCKING | Fix | `MISMATCH · CBOE Final Time must align with source resolution.` | Selected Next Session CBOE maps `BLOCKED`. |
| `WAIT_HOST_UPDATE` | Affected CBOE component(s) | INFO | Wait | `WAITING · Host bar has not reached the final source time.` | Affected component `WAITING`; no neighboring observation is substituted. |
| `WAIT_CBOE_FINAL` | Affected CBOE component(s) | INFO | Wait | `WAITING · Exact final CBOE observation not available yet.` | Affected component `WAITING`; no carried observation is relabeled final. |
| `VIX1D_UNAVAILABLE` | VIX1D | BLOCKING | Verify | `UNAVAILABLE · VIX1D data is not usable.` | VIX1D `BLOCKED`; ATM/VIX remain independent. |
| `VIX_UNAVAILABLE` | VIX | BLOCKING | Verify | `UNAVAILABLE · VIX data is not usable.` | VIX `BLOCKED`; ATM/VIX1D remain independent. |
| `CBOE_STALE` | Affected comparison/source | WARNING | Verify | `STALE · CBOE observation exceeds freshness tolerance.` | Map validity remains frozen; comparison remains unacceptable. |
| `CBOE_EXPECTED_DELAY` | Affected comparison/source | WARNING | Wait | `DELAYED · Observation is within the declared feed delay.` | Map validity remains frozen; comparison remains unacceptable. |
| `CBOE_SOURCE_MISMATCH` | Cross-source comparison | WARNING | Wait | `MISMATCH · VIX and VIX1D timestamps differ.` | Individual valid maps remain visible; cross-source comparison remains unacceptable. |
| `CBOE_HISTORICAL_UNVERIFIED` | Comparison | WARNING | Verify | `UNVERIFIED · Historical CBOE freshness cannot be claimed.` | Geometry remains eligible; comparison timing remains unacceptable. |
| `CUSTOM_VOL_SOURCE` | Selected custom CBOE source | WARNING | Verify | `VERIFY · Custom source must use annualized percent units.` | Valid map may render; comparison remains unacceptable. |

### 6.4 Comparison and informational diagnostics

| Code | Severity | Action | Visible message | Effect |
|---|---|---|---|---|
| `CONTEXT_THRESHOLDS_INVALID` | WARNING | Fix | `INVALID · Discount threshold must be below premium threshold.` | Context classification and comparison confidence unavailable; maps unchanged. |
| `AUTO_FEED_BEST_EFFORT` | INFO | Info | `INFO · Auto feed timing is best effort, not entitlement verification.` | No validity change. |
| `BENCHMARK_CONTEXT_ONLY` | INFO | Info | `INFO · VIX benchmark is market context only.` | No validity change; prevents an unsupported SPX-linked interpretation. |

The implementation may abbreviate an action in a constrained cell only if the full message remains available in the dashboard or tooltip and the meaning is unchanged. It may not replace these messages with trading-direction or probability language.

## 7. New manual-IV diagnostics

### 7.1 Reference clock and capture age

`IV Capture Time` is a manually entered Unix timestamp. Zero means missing. Pine cannot confirm that the timestamp came from the broker or that it matches the entered IV values.

When the selected manual IV values are numerically valid and manual IV context is relevant, `snapshotMaxAgeMinutes` denotes the approved `snapshot_max_age` input:

```text
referenceClock = timenow                      on the realtime last bar
referenceClock = time_close                   on historical or replay bars
captureAgeMin  = (referenceClock - captureTime) / 60000.0
```

Classification:

1. `captureTime == 0` → `CAPTURE_TIME_MISSING`.
2. `captureAgeMin < -1.0` → `CAPTURE_TIME_FUTURE`.
3. `captureAgeMin > snapshotMaxAgeMinutes` → `CAPTURE_TIME_STALE`.
4. Otherwise the timestamp is within the configured age window.
5. On a historical or replay bar with a nonzero timestamp, also emit `CAPTURE_TIME_BAR_RELATIVE`; never label the timestamp “live,” “current,” or broker-verified solely because its bar-relative age is within the limit.

The one-minute future tolerance is fixed. It is a presentation tolerance for clock granularity only, not a data-alignment or comparison tolerance. The displayed timestamp uses the configured RTH timezone from the existing session contract. Negative age must never be clamped to zero before future-time classification.

Invalid IV inputs suppress capture-time age/future diagnostics because the timestamp cannot validate unusable values. They do not alter the existing current-snapshot attestation gate.

### 7.2 Call/Put IV divergence

Compute divergence only after the selected Call and Put inputs have resolved to valid daily percentages. `ivDivergenceLimitPct` denotes the approved `iv_divergence_limit` input:

```text
meanDailyIvPct = (callDailyAtmIvPct + putDailyAtmIvPct) / 2
divergencePct  = abs(callDailyAtmIvPct - putDailyAtmIvPct) / meanDailyIvPct * 100
```

Rules:

- Direct mode uses the entered daily percentages.
- Annualized mode uses each leg after the existing per-leg daily conversion.
- Warn only when `divergencePct > ivDivergenceLimitPct`; equality is acceptable.
- Format the visible value and limit consistently without using rounded display values for the comparison.
- Suppress the diagnostic when either selected leg is invalid or the mean is unavailable/non-positive.
- Do not reinterpret divergence as skew, direction, probability, or a trade signal.
- The diagnostic must not change symmetric averaging, asymmetric geometry, `comparisonAcceptable`, or alerts.

## 8. Prioritization and cascade suppression

### 8.1 Primary diagnostic selection

The status header uses the aggregate resolver. A separate primary diagnostic is selected for the compact action row or badge using this stable order:

1. global/chart blocker;
2. Anchor blocker or global wait;
3. component blocker for an enabled component, ordered ATM, VIX1D, VIX only for determinism—not to imply economic priority;
4. component wait;
5. user-fix warning or comparison-only blocker that already affects frozen comparison acceptability;
6. timing/provenance warning;
7. additive capture-age/divergence warning;
8. informational disclosure.

Within the same tier, use catalog order. The renderer must not reimplement a different priority order.

### 8.2 Suppression rules

- `CHART_NON_STANDARD` suppresses all derivative Anchor, map, timing, and comparison diagnostics.
- `NO_MAP_SELECTED` suppresses component diagnostics in the operational status surface.
- `ANCHOR_TIMEFRAME_UNSUPPORTED` suppresses the derived `ANCHOR_INVALID` message.
- `WAIT_RTH_CLOSE` suppresses generic `ANCHOR_INVALID` while the expected wait is the sole cause.
- `ATM_IV_INVALID` suppresses capture-time and Call/Put-divergence diagnostics.
- A missing capture time suppresses stale, future, and bar-relative capture-time messages.
- `CAPTURE_TIME_FUTURE` suppresses `CAPTURE_TIME_STALE` for the same timestamp.
- A missing ATM Strike is allowed and emits no strike diagnostic.
- `STRIKE_REFERENCE_MISSING` suppresses `STRIKE_DISTANCE_EXCEEDED`.
- `CBOE_SOURCE_TF_INVALID` suppresses CBOE final-time, waiting, unavailable, stale, delay, and cross-source mismatch messages that depend on a usable source timeframe.
- `CBOE_FINALIZATION_TF_UNSUPPORTED` suppresses Next Session final-wait and unavailable cascades.
- `CBOE_FINAL_TIME_MISALIGNED` suppresses final-wait and unavailable cascades for the affected Next Session component.
- `WAIT_HOST_UPDATE` suppresses `WAIT_CBOE_FINAL` and generic unavailable copy for the same component.
- `WAIT_CBOE_FINAL` suppresses generic unavailable copy for the same component.
- A component-unavailable diagnostic suppresses its stale/delay message.
- A custom-source unit warning is deferred while that source is blocked; it appears when the custom map is otherwise usable.
- Mutually exclusive missing/invalid conditions render only the most specific active code.
- One code renders at most once per surface even if more than one low-level flag activates it. A shared CBOE configuration defect is one shared diagnostic, not duplicated under VIX and VIX1D.

Suppression removes derivative noise only. It must not clear raw truth flags or make a blocked comparison/map valid.

## 9. Surface behavior

### 9.1 Dashboard

- When the dashboard is enabled, its header always shows the aggregate symbol and text.
- Compact shows the aggregate header and at most one primary corrective line when attention is required.
- Standard shows the aggregate header plus a concise warning summary.
- Advanced may expose each enabled component's availability, comparison state, timestamps, age, and active diagnostics.
- Custom respects its approved section toggles, but no toggle may hide the aggregate header or an active blocking diagnostic while the dashboard is on.
- `Show Review Warnings in Dashboard = false` may hide non-blocking detail rows. It must not recalculate the aggregate state. When warnings are hidden, a `REVIEW` header must disclose that notices are hidden rather than presenting `READY`.
- Exact row counts, truncation behavior, and column layout belong to `dashboard-ui`.

### 9.2 On-chart status badge

The approved `On-Chart Status` input behaves as follows:

| Mode | Visible aggregate states |
|---|---|
| Warnings & Errors | `WAITING`, `REVIEW`, `PARTIAL`, `INVALID` |
| Errors Only | `PARTIAL`, `INVALID` |
| Off | None |

`READY` does not require a badge. The badge uses the aggregate state plus the primary diagnostic; it does not list every active message.

If both dashboard and on-chart status are off, the user has explicitly chosen no status surface. The implementation must still fail closed correctly but must not force an undisclosed badge back onto the chart.

### 9.3 Accessibility and language

- Never encode a condition by color alone.
- Preserve the symbol and semantic word when space permits; the symbol alone is insufficient for the dashboard.
- Target at least 4.5:1 contrast for small status text in both dark and light themes.
- Verify critical/caution/positive roles under common protanopia and deuteranopia simulations.
- Keep action text literal and concise. Avoid `BUY`, `SELL`, `LONG`, `SHORT`, “expected move probability,” or certainty language.
- `Unavailable` is not `Neutral`; `Waiting` is not `Invalid`; `Partial` is not `Ready`.

## 10. Code style and architecture

The future Pine implementation must use this one-way dependency flow:

```text
inputs and source observations
        ↓
existing calculation and truth flags
        ↓
component availability + diagnostic facts
        ↓
aggregate state + primary diagnostic
        ↓
dashboard and badge renderers
```

Requirements:

- Keep existing calculation booleans as the authority. Do not replace them with status strings.
- Use typed booleans/integers and stable `const string` codes or equivalent Pine-safe constants. Strings may select copy; they may not control calculations or alerts.
- Centralize each visible message in one resolver/helper so dashboard, badge, and component rows do not drift.
- Derive diagnostic facts on every bar where their inputs are meaningful; mutate persistent visual objects only on the last bar.
- Keep diagnostic collections statically bounded. Do not append unbounded array history or create per-bar tables, labels, lines, or boxes.
- Prefer small pure helpers for age classification, divergence, aggregate resolution, severity/symbol lookup, and copy lookup.
- Keep raw condition derivation separate from display filtering. `Show Review Warnings` and `On-Chart Status` must never feed status truth.
- Preserve explicit typed `na` initialization where Pine requires it.
- Keep comments focused on non-obvious temporal or fail-closed intent.
- Do not add a production dependency or a third `request.*` context for diagnostics.

## 11. Project structure

Future implementation changes belong in:

| Path | Responsibility |
|---|---|
| `SPX_Implied_Sigma_Map.pine` | Canonical hand-edited calculation, diagnostic derivation, aggregate resolver, and rendering integration. |
| `tests\Run-Tests.ps1` | Static contracts, truth-table fixtures, formulas, suppression rules, and compatibility assertions. |
| `scripts\Sync-PineVariants.ps1` | Existing deterministic variant generation; do not change unless generation itself requires a separately justified fix. |
| `Implied_Sigma_Map_Commented.pine` | Generated output only. |
| `Implied_Sigma_Map_Compact.pine` | Generated output only. |
| `docs\validation\` | Exact-source TradingView compilation, visual, replay, live, and alert evidence when implementation is authorized. |

This specification remains the product contract for validation status. Later dashboard/chart specifications may reference but not silently redefine its state semantics.

## 12. Commands

After an authorized implementation, use the repository workflow in this order:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1 -Check
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
git diff --check
git diff -- SPX_Implied_Sigma_Map.pine Implied_Sigma_Map_Commented.pine Implied_Sigma_Map_Compact.pine tests SPEC-validation-status.md
Get-FileHash -Algorithm SHA256 .\SPX_Implied_Sigma_Map.pine
```

Static success does not prove Pine compilation, chart rendering, replay, live timing, alert delivery, cloud save, or publication. Record those gates separately for the exact tested source.

## 13. Testing strategy

### 13.1 Static and architecture tests

The local suite must verify:

- every catalog code is unique and centrally defined;
- the five aggregate labels and required symbols exist;
- `mapIsValid`, `comparisonAcceptable`, and `alertEventAllowed` remain derived from their frozen inputs rather than aggregate/status values;
- capture time and divergence do not appear in map, comparison, or alert gates;
- the exact two-request and ten-alert topology remains unchanged;
- persistent object ceilings and one-table architecture remain unchanged;
- generated variants match the canonical source; and
- no direct edit is made only to a generated variant.

### 13.2 Deterministic formula tests

Add dependency-free fixtures for:

| Case | Expected result |
|---|---|
| Capture time unset | `CAPTURE_TIME_MISSING` only. |
| Age exactly at limit | No stale warning. |
| Age greater than limit | `CAPTURE_TIME_STALE`. |
| Capture time exactly one minute ahead | No future warning. |
| Capture time more than one minute ahead | `CAPTURE_TIME_FUTURE`, not stale. |
| Historical/replay timestamp within limit | `CAPTURE_TIME_BAR_RELATIVE`; no live-freshness claim. |
| Call = Put | Divergence 0%; no warning. |
| Call 2%, Put 3% | Divergence 40%. |
| Divergence exactly at limit | No warning. |
| Divergence above limit | `IV_DIVERGENCE_HIGH`. |
| Annualized mode | Convert each leg with the frozen divisor before divergence. |
| Invalid selected IV leg | Suppress capture-age and divergence diagnostics. |

### 13.3 Aggregate and visibility truth table

At minimum, test:

| Scenario | Aggregate | Visible maps | Comparison | Alerts |
|---|---|---|---|---|
| All selected components valid, no warnings | `READY` | All selected | Existing gate | Existing gate |
| No map selected | `INVALID` | None | Unavailable | Disabled |
| Non-standard chart | `INVALID` | None | Unavailable | Disabled |
| Automatic Next Session before confirmed RTH close | `WAITING` | None | Unavailable | Disabled |
| ATM invalid, VIX valid | `PARTIAL` | VIX | Unavailable | Disabled |
| ATM valid, VIX1D unavailable | `PARTIAL` | ATM | Affected comparison unavailable | Existing ATM gate |
| Only VIX selected and waiting for exact final | `WAITING` | None | Unavailable | Not selected/disabled |
| ATM valid, VIX waiting for exact final | `PARTIAL` | ATM | Affected comparison unavailable | Existing ATM gate |
| All selected maps valid, expiration missing | `REVIEW` | All selected | Unacceptable | Existing gate |
| All selected maps valid, capture stale only | `REVIEW` | All selected | **Unchanged** | **Unchanged** |
| All selected maps valid, high IV divergence only | `REVIEW` | All selected | **Unchanged** | **Unchanged** |
| VIX/VIX1D timestamps differ | `REVIEW` | Both individually valid maps | Unacceptable | Existing ATM gate |
| Custom CBOE source otherwise valid | `REVIEW` | Valid selected maps | Unacceptable | Existing ATM gate |
| Informational Auto-feed disclosure only | `READY` | All selected | Existing gate | Existing gate |

Also test every suppression rule in section 8 with intentionally simultaneous low-level conditions.

### 13.4 TradingView validation matrix

For the exact compiled source, inspect at least:

- standard time-based Current Session and Next Session charts;
- Automatic and Manual Anchor paths;
- expected RTH-close wait and post-final host-update wait;
- ATM-only, VIX1D-only, VIX-only, and all-map selections;
- one unavailable CBOE component while ATM remains valid;
- invalid IV with valid CBOE data;
- source timeframe above chart timeframe and misaligned final time;
- stale, delayed, historical, and cross-source-mismatch paths;
- missing/invalid expiration, optional missing strike, supplied strike without reference, and out-of-range strike;
- both attestation warnings;
- unset, stale, future, and bar-relative capture timestamps;
- divergence below, equal to, and above threshold;
- Compact, Standard, Advanced, and Custom dashboard detail;
- both on-chart status modes plus Off;
- dark and light themes, dense five-pane layout, and two non-overlapping instances; and
- historical replay without any claim of live-market evidence.

Pine compilation, visual runtime, replay, genuine live timing, alert delivery, cloud save, publication, and Git state remain separate evidence gates.

## 14. Boundaries

### Always

- Preserve component-level fail-closed behavior and all frozen truth gates.
- Tell the user what remains valid under `PARTIAL`.
- Distinguish expected waiting from invalid configuration.
- Keep new capture-time and divergence diagnostics warning-only.
- Show text and symbol in addition to color.
- Suppress derivative/cascading messages without changing raw truth.
- Hide invalid or waiting component drawings rather than presenting stale active levels.
- Keep status resolution deterministic, bounded, and presentation-only.
- Run synchronization, tests, diff review, exact-source compilation, and appropriate runtime validation after implementation.

### Ask first

- Make capture age or divergence affect geometry, `comparisonAcceptable`, or alerts.
- Change the one-minute future tolerance or the strict `>` divergence threshold.
- Add a “last valid” map or any historical carry-forward display.
- Change an existing validity, freshness, source-alignment, or alert gate.
- Force a status badge when both user-selected status surfaces are off.
- Change the aggregate resolver, severity of a catalog item, or visibility effect after approval.
- Add diagnostics requiring a new external data request.
- Publish, save to TradingView cloud, recreate alerts, commit, or push.

### Never

- Convert missing, stale, delayed, misaligned, or unavailable data into a plausible value.
- Pair CBOE observations by array index, nearest timestamp, or adjacent bar.
- Treat an attestation or manual timestamp as broker verification.
- Label historical/replay age as proven live freshness.
- Hide a valid independent map because another component failed.
- Keep a failed component's old levels looking current.
- Use a status string, warning toggle, dashboard mode, or color as a calculation gate.
- Describe a diagnostic as a BUY/SELL signal or probability forecast.
- Edit generated Pine variants directly.

## 15. Success criteria

1. Aggregate state follows the exact resolver in section 4.3 for every tested combination.
2. `PARTIAL` appears whenever at least one, but not all, enabled map components are valid.
3. `WAITING` appears only when no selected map is valid and every selected map is blocked solely by an expected temporal wait.
4. `REVIEW` appears for active warnings only when all selected maps are valid.
5. Informational disclosures alone do not demote `READY`.
6. Every diagnostic has one stable code, scope, severity, action class, message, and effect.
7. Cascade suppression removes duplicate symptoms without changing any underlying validity flag.
8. An ATM failure never hides an independently valid CBOE map.
9. A VIX or VIX1D failure never hides an independently valid ATM or other CBOE map.
10. A cross-source timestamp mismatch invalidates only the affected comparison, not either individually valid map.
11. Missing/invalid expiration, strike validation, attestations, thresholds, stale/delayed CBOE context, and custom-source units preserve their frozen effects.
12. Capture time uses `timenow` only on the realtime last bar and `time_close` for historical/replay labeling.
13. Capture timestamps more than one minute in the future warn; exactly one minute does not.
14. Call/Put divergence uses resolved daily legs and warns only above the configured limit.
15. Capture-age and divergence warnings do not change `mapIsValid`, `comparisonAcceptable`, geometry, source selection, or alerts.
16. Invalid selected IV inputs suppress dependent capture-age and divergence noise.
17. Invalid or waiting component drawings disappear on the current last-bar render; no active-looking last-valid carry-forward remains.
18. Dashboard blockers remain visible while the dashboard is on, independent of Custom and review-warning toggles.
19. The on-chart badge follows the exact mode matrix and is not forced when Off.
20. Status is understandable without color and meets the approved contrast/accessibility checks.
21. The exact two-request, ten-alert, one-table, and 70/70/12 resource contracts remain intact.
22. Static, compilation, visual, replay, live, alert, publication, and Git evidence are reported separately.

## 16. Approval-sensitive decisions

Approval explicitly accepts:

- the five aggregate states and their exact resolver order;
- `PARTIAL` as aggregate availability rather than a severity;
- component-local blocking with continued rendering of independent valid maps;
- `WAITING` only for recognized temporal waits, not generic unavailability;
- warning-only IV capture time and Call/Put divergence;
- a fixed one-minute future-time tolerance;
- `timenow` for realtime-last-bar age and `time_close` with bar-relative/unverified labeling elsewhere;
- the divergence formula based on resolved daily IV legs and a strict greater-than threshold;
- no last-valid active map carry-forward;
- no forced badge when dashboard and on-chart status are both disabled;
- informational Auto-feed and benchmark-context disclosures that do not demote `READY`; and
- no change to `comparisonAcceptable` or the existing current-snapshot attestation gate.

## 17. Open questions

No unresolved question blocks approval.

The exact semantic palette, maximum diagnostic rows per dashboard mode, text truncation, badge placement, and component-row density are intentionally delegated to `dashboard-ui` and `chart-ui`. The inherited `input.time(0)` feasibility fallback remains governed by the approved input specification and would require an amendment if TradingView compilation rejects it or its marker behavior is materially disruptive.

## 18. Approval gate

Approve this specification only if the state vocabulary, aggregate resolver, component boundaries, diagnostic catalog, new warning formulas, suppression rules, visibility effects, and user-control behavior are acceptable.

Approval advances documentation to `SPEC-display-presets.md`. It does not authorize an implementation plan, Pine edits, publication, or alert recreation.
