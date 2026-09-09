# Specification: verification-migration

**Status:** Approved — 4 Sep 2026\
**Module ID:** `verification-migration`\
**Parent:** [UI_UX_OVERHAUL_CAPABILITY_MAP.md](UI_UX_OVERHAUL_CAPABILITY_MAP.md)\
**Depends on:** [SPEC-compatibility-contract.md](SPEC-compatibility-contract.md) — approved with `CU-A01`; [SPEC-input-experience.md](SPEC-input-experience.md) — approved with `DP-A01`; [SPEC-validation-status.md](SPEC-validation-status.md) — approved; [SPEC-display-presets.md](SPEC-display-presets.md) — approved; [SPEC-dashboard-ui.md](SPEC-dashboard-ui.md) — approved; [SPEC-chart-ui.md](SPEC-chart-ui.md) — approved\
**Baseline release:** 1.5.4\
**Proposed successor release:** 2.0.0\
**Prepared:** 4 Sep 2026

**Approval record:** The user approved this specification on 4 Sep 2026. Its 2.0.0 and release-candidate identity, baseline preservation, G0–G11 taxonomy, exact-source evidence and status rules, manual input and layout migration, alert replacement workflow, release gates, authorization boundaries, and rollback policy now govern planning and implementation unless explicitly amended.

Approval of this specification authorizes preparation of `tasks/plan.md` only. It does not authorize Pine edits, TradingView cloud changes, alert creation or retirement, publication, commit, tag, release, or push.

## 1. Objective

Define the verification, migration, rollout, evidence, and rollback contract for the approved SPX Implied Sigma Map UI/UX overhaul.

The successor must be demonstrably compatible with the frozen 1.5.4 calculations and alert semantics while deliberately changing the Inputs surface, dashboard, chart styling, and resource allocation approved by the downstream specifications. A release must never be described as verified merely because local text tests pass, Pine compiles, or a chart looks plausible.

This module must answer five operational questions:

1. Which exact source was tested?
2. Which frozen behaviors remained equivalent?
3. Which UI changes were intentionally non-equivalent?
4. What must a 1.5.4 user reconfigure or recreate?
5. Which evidence gates have actually been observed, and which remain open?

## 2. Scope

### 2.1 In scope

- Freeze a recoverable 1.5.4 pre-change baseline before the first Pine edit.
- Define exact-source identity and evidence-record requirements.
- Define local, deterministic, TradingView, visual, replay, live-market, alert, cloud, and Git gates.
- Define requirement traceability across every approved specification.
- Define representative numeric, state, preset, dashboard, chart, and migration fixtures.
- Define the 1.5.4-to-2.0.0 saved-input migration procedure.
- Define TradingView layout, indicator-instance, and alert coexistence rules.
- Define a reversible rollout and rollback path.
- Define the proposed release-candidate and final-version sequence.
- Define what may be claimed at each evidence level.

### 2.2 Out of scope

- Changing any approved calculation, timing, validation, comparison, request, or alert contract.
- Designing additional inputs, rows, chart objects, presets, diagnostics, or alert conditions.
- Implementing the overhaul.
- Creating `tasks/plan.md` before this specification is approved.
- Saving or publishing any TradingView script or layout.
- Creating, pausing, deleting, or replacing any TradingView alert.
- Committing, tagging, releasing, or pushing Git state.
- Treating screenshots as numerical proof.
- Treating Pine compilation as runtime, replay, live-feed, alert-delivery, cloud, or Git proof.

## 3. Verification principles

### 3.1 Source authority

Conflicts are resolved in this order:

1. Current user instruction.
2. Exact repository code and tests under verification.
3. Repository `AGENTS.md`.
4. Approved specifications in this documentation chain.
5. Current repository documentation and validation records.
6. Historical project memory.

Historical evidence may explain a decision, but it cannot prove the successor source.

### 3.2 Fail closed

A missing prerequisite produces `BLOCKED` or `NOT RUN`, never an inferred `PASS`. Unavailable market data, unavailable chart types, closed-market timing, inaccessible alert channels, or an unverified source identity must be visible in the evidence record.

No value may be forward-filled, paired by a nearby timestamp, inferred from appearance, or borrowed from an older source to complete a gate.

### 3.3 Evidence is exact-source and exact-context

Every record must bind its result to:

- canonical file name;
- semantic version or release-candidate identifier;
- SHA-256;
- byte count and line count;
- generated-variant SHA-256 values when applicable;
- Git commit and dirty/clean state, or explicit `UNCOMMITTED`;
- TradingView symbol, timeframe, chart type, session, date, and exchange timezone;
- input-fixture identifier;
- TradingView script title/version shown on the chart;
- test timestamp and observer;
- result, limitations, and artifact links.

Evidence from a source with a different SHA-256 is not automatically transferable. If a final metadata change creates a new SHA-256, that final source receives at least a new local run, Pine compilation, add/update confirmation, and targeted visual smoke test.

### 3.4 Evidence status vocabulary

Only these statuses are permitted:

| Status | Meaning |
|---|---|
| `NOT RUN` | No attempt was made. |
| `PASS` | The stated acceptance criterion was directly observed for the exact source and context. |
| `FAIL` | The criterion was tested and did not pass. |
| `BLOCKED` | A named external condition prevented the test, such as a closed market or unavailable tick chart. |
| `NOT APPLICABLE` | The criterion legitimately does not apply to the scoped source or release. |
| `WAIVED` | The user explicitly accepted proceeding without the evidence. This is never equivalent to `PASS`. |

Free-form substitutes such as “looks good,” “probably,” “covered previously,” or “assumed” are prohibited as gate outcomes.

### 3.5 Evidence-class separation

| Class | What it can prove | What it cannot prove |
|---|---|---|
| Local static | Text contracts, formulas represented in fixtures, counts, structure, generated-source equality | Pine compilation or TradingView behavior |
| Pine compilation | Syntax/type acceptance by TradingView for the pasted source | Correct visuals, values, timing, or alerts |
| Deterministic TradingView | Exact values and state behavior in controlled chart/replay cases | Open-market feed timing or delivery |
| Visual QA | Legibility, hierarchy, density, clipping, theme behavior | Mathematical correctness by itself |
| Bar Replay | Historical transitions under replay semantics | Realtime behavior or server delivery |
| Live market | Realtime source alignment and visible state for the observed window | Future sessions or untested channels |
| Alert configuration | Condition availability and saved alert settings | A trigger or notification delivery |
| Alert event | Trigger and TradingView server/in-app event for the observed condition | Delivery to unobserved devices/channels |
| Cloud/publication | Saved or published TradingView state | Local Git state or alert replacement |
| Git | Repository commit/tag/remote state | TradingView cloud or runtime state |

## 4. Release identity and version strategy

### 4.1 Major-version decision

The proposed public successor is `2.0.0` because approved input names, ordering, grouping, presets, and customization degrees are intentionally not saved-settings compatible with 1.5.4.

The public indicator identity remains:

- title: `Implied Sigma Map`;
- short title: `Implied Sigma Map`;
- overlay behavior: unchanged;
- existing public TradingView script: update in place by default rather than create a separate public listing.

Changing the public title, short title, visibility, publication identity, or creating a second public script requires a separate decision.

### 4.2 Release-candidate identity

Implementation and broad validation use `2.0.0-rc.1` in both the source header and `INDICATOR_VERSION`. Additional candidates increment the suffix.

Promotion to `2.0.0` occurs only after the required release-candidate gates pass and the user approves promotion. Because promotion changes the exact source, the final 2.0.0 source must be rehashed and must pass:

1. synchronization;
2. the complete local suite;
3. Pine compilation;
4. add/update confirmation on an isolated chart; and
5. a targeted dark-theme and light-theme visual smoke test.

Broad RC evidence may be referenced as predecessor evidence, but it must remain labeled with its RC hash.

### 4.3 Release claims

Use only claims supported by the evidence ledger:

- `locally verified` only after G1 and G2 pass;
- `TradingView compiled` only after G3 passes;
- `UI verified` only after G4 through G6 pass;
- `live-market verified` only after G7 passes;
- `alert configured` only after the relevant G8 configuration case passes;
- `alert delivery verified` only for channels directly observed under G8;
- `privately staged` only after G9 passes;
- `publicly updated` only after G10 passes;
- `released in Git` only after G11 passes.

“Fully verified” requires every release-required gate to pass and every non-required gate to be accurately qualified.

## 5. Verification architecture

### 5.1 Adapted test pyramid

The project has no Pine line-coverage runtime. Coverage is therefore requirement-based:

1. **Static and deterministic contract layer:** fastest and broadest; run on every Pine change.
2. **TradingView integration layer:** exact-source compilation, Inputs, dashboard, chart, and replay.
3. **Live end-to-end layer:** narrow, time-dependent checks for CBOE timing and alerts.
4. **Publication and Git layer:** external-state confirmation after explicit authorization.

No higher layer replaces a lower layer.

### 5.2 Gate catalog

| Gate | Name | Primary purpose |
|---|---|---|
| G0 | Baseline capture | Preserve exact 1.5.4 identity and golden expectations before edits. |
| G1 | Source integrity and static contracts | Prove structure, topology, budgets, inputs, requests, alerts, and generated-source equality. |
| G2 | Deterministic behavioral equivalence | Prove frozen calculations, state gates, and alerts are unchanged. |
| G3 | Exact-source Pine compilation | Prove TradingView accepts the complete source. |
| G4 | Inputs and migration | Prove approved organization, dependencies, defaults, and explicit migration behavior. |
| G5 | Dashboard and chart visual QA | Prove information hierarchy, density, theme, labels, zones, and badge behavior. |
| G6 | Replay, reload, and lifecycle | Prove transitions and stale-object clearing outside live timing. |
| G7 | Live-market timing and data | Prove realtime CBOE alignment and operational states in an open market. |
| G8 | Alerts | Prove the frozen ten-condition surface, replacement workflow, representative triggering, and observed delivery. |
| G9 | Private TradingView staging | Prove a private cloud draft/update when separately authorized. |
| G10 | Public TradingView update | Prove the exact final source and release notes were published when separately authorized. |
| G11 | Git release | Prove scoped commit, tag/release, and remote state when separately authorized. |

### 5.3 Requirement traceability

Every numbered success criterion in the six approved modules and the compatibility contract must map to at least one of:

- a named automated test;
- a deterministic fixture;
- a TradingView scenario ID;
- a visual-review scenario ID;
- a documented manual inspection.

The implementation cannot be called ready while a normative criterion is unmapped. A criterion may map to more than one gate where different evidence classes are necessary.

## 6. Required verification artifacts

The implementation plan must create or update only the artifacts needed to make evidence durable:

```text
docs/
├── MIGRATION-1.5.4-TO-2.0.0.md
└── validation/
    ├── ui-overhaul-baseline-1.5.4.md
    ├── ui-overhaul-2.0.0.md
    └── assets/
        └── ui-overhaul/
tests/
├── fixtures/
│   ├── baseline-1.5.4/
│   │   ├── SPX_Implied_Sigma_Map.pine.fixture
│   │   └── SPX_Implied_Sigma_Map.pine.fixture.sha256
│   └── ui-overhaul-baseline.json
└── Run-Tests.ps1
```

Rules:

- `ui-overhaul-baseline-1.5.4.md` records G0 and links the frozen baseline artifact.
- `ui-overhaul-2.0.0.md` is the gate ledger, traceability matrix, observation log, and limitation record.
- `MIGRATION-1.5.4-TO-2.0.0.md` is the user-facing migration guide.
- `assets/ui-overhaul/` contains scenario-coded screenshots only; images are evidence, not calculation authority.
- `ui-overhaul-baseline.json` contains deterministic semantic fixtures and expected results.
- Existing historical validation records remain append-only historical evidence; do not rewrite them as successor proof.

### 6.1 Frozen source preservation

Before the first Pine edit, preserve the exact current canonical source as a clearly named, mechanically copied test fixture under:

```text
tests/fixtures/baseline-1.5.4/SPX_Implied_Sigma_Map.pine.fixture
```

The fixture:

- is read-only baseline evidence, not a maintenance source;
- must match the approved baseline SHA-256;
- must never be synchronized into generated variants;
- must never be pasted or published as the current release;
- must carry a companion `.sha256` file;
- must not be hand-edited after capture.

If the captured file does not match the compatibility-contract baseline hash, stop before implementation and reconcile the source.

## 7. G0 — Baseline capture

### 7.1 Required pre-edit record

Capture before changing `SPX_Implied_Sigma_Map.pine`:

- version header and `INDICATOR_VERSION`;
- SHA-256, byte count, and line count;
- source fingerprint values in the compatibility contract;
- current generated-variant hashes and equivalence status;
- current Git branch, HEAD, and working-tree status;
- full local test output;
- non-mutating synchronization-check output;
- last available TradingView evidence, explicitly labeled historical;
- known unavailable evidence, including any untested chart type or delivery channel.

### 7.2 Baseline commands

Run from the repository root:

```powershell
Get-FileHash -Algorithm SHA256 .\SPX_Implied_Sigma_Map.pine
(Get-Item .\SPX_Implied_Sigma_Map.pine).Length
(Get-Content .\SPX_Implied_Sigma_Map.pine).Count
git branch --show-current
git rev-parse HEAD
git status --short
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1 -Check
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
```

### 7.3 Stop conditions

Do not begin implementation if:

- the canonical hash differs from the approved baseline and the difference is unexplained;
- generated files drift from the canonical source;
- a baseline test fails;
- unrelated user changes overlap files that implementation must modify;
- the frozen fixture cannot be made byte-identical to the canonical source; or
- the baseline evidence record does not clearly separate historical TradingView evidence from newly observed local evidence.

## 8. G1 — Source integrity and static contracts

### 8.1 Existing suite

Preserve all existing contracts and extend them rather than replacing their coverage. The complete suite must continue to be dependency-free and fail loudly.

### 8.2 Successor static contracts

The suite must verify at minimum:

- UTF-8 text and `//@version=6`;
- stable indicator title and short title;
- approved RC/final version agreement between header and `INDICATOR_VERSION`;
- exactly two `request.security` calls;
- exactly two `barmerge.lookahead_off` uses and zero `lookahead_on` uses;
- exactly ten `alertcondition` calls with frozen titles, messages, direction, thresholds, order, and eligibility gates;
- exactly one `table.new`, with the approved 3-column by 60-row capacity;
- baseline resource class: 65 lines, 65 labels, 9 boxes;
- successor class under `CU-A01`: exactly 65 lines, 66 labels, 9 boxes;
- declared maxima: 70 lines, 70 labels, 12 boxes;
- the 66th label is used only by the status badge;
- no `extend.right`;
- persistent objects are allocated once and updated, not recreated unboundedly per bar;
- no added plot, linefill, polyline, table, request, or alert family;
- no dependency from calculations, validity, comparison, or alerts back into UI plan functions;
- no input display chain in the status line;
- no more than 106 input calls;
- exact group order and exact approved labels/options/defaults;
- parent-before-child `active` dependencies;
- every input explicitly uses the approved `display` behavior;
- exact display-preset masks and Custom visibility rules;
- exact dashboard row ceilings and mode-specific rows;
- exact chart lanes, label caps, same-tick suppression, zone mapping, and badge mode matrix;
- complete diagnostic-code catalog and aggregate-state precedence;
- canonical/generated executable equivalence after synchronization.

### 8.3 Baseline-aware resource assertion

Tests must identify the source class before asserting allocated labels. A test must not loosen the baseline to 66 or require 65 from the successor. The only permitted resource distinction is:

| Source class | Lines | Labels | Boxes |
|---|---:|---:|---:|
| 1.5.4 baseline fixture | 65 | 65 | 9 |
| 2.0.0 RC/final successor | 65 | 66 | 9 |

## 9. G2 — Deterministic behavioral equivalence

### 9.1 Numeric goldens

The exact compatibility cases remain mandatory:

| Fixture | Inputs | Expected pre-display result | Tolerance |
|---|---|---|---|
| `NUM-DIRECT-SYM` | Anchor 7745.06; Call 0.9491%; Put 0.9376% | Average 0.94335%; 1σ 73.06302351 points | IV ≤1e-7; points ≤1e-4 |
| `NUM-ANNUALIZED` | Call 15%; Put 17%; 252 trading days | Daily average `16 / sqrt(252)` percent | ≤1e-7 |
| `NUM-VIX1D` | Anchor 7674.10; VIX1D 10.00 | Daily decimal 0.0062994079; 1σ ≈48.3423 points | decimal ≤1e-7; points ≤1e-4 |
| `NUM-VIX` | Anchor 7674.10; VIX 15.13 | Daily decimal 0.0079194039; 1σ ≈60.7743 points | decimal ≤1e-7; points ≤1e-4 |

All supported magnitudes must be derived from the same frozen distance arrays and tested on both sides of the Anchor. Display rounding is a separate assertion.

### 9.2 Semantic comparison surface

For identical semantic inputs, compare baseline and successor values for:

- resolved Anchor and Anchor validity;
- Call, Put, and averaged daily IV;
- asymmetric upper/lower daily IV;
- every ATM sigma distance and price;
- selected VIX1D/VIX observation values and timestamps;
- every CBOE distance and price;
- chart/context/session support flags;
- ATM, VIX1D, and VIX component-validity flags;
- comparison eligibility and result;
- movement metrics;
- all ten alert booleans.

Expected presentation differences—group labels, inactive styling, dashboard text, visibility masks, line tokens, label density, zones, and badge—must be excluded from semantic equality and tested in their owning UI gates.

### 9.3 State and gating fixtures

Cover at minimum:

- supported intraday Current Session;
- supported exact `1D` Current Session;
- supported intraday Next Session before close;
- Next Session after confirmed RTH close;
- multi-day/weekly/monthly unsupported finalization;
- non-standard global rejection;
- missing and zero manual Anchor;
- missing Call, missing Put, and mismatched ATM snapshot attestations;
- expired or invalid expiration;
- no CBOE observation, stale observation, misaligned pair, and valid pair;
- one valid and one invalid optional CBOE component;
- benchmark contextual-only state;
- custom-source verification warning;
- valid, warning, blocked, and partial aggregate states;
- all ten alert conditions across true, false, and gated-off paths.

### 9.4 Comparison mechanism

Local fixtures prove deterministic contract implementations, not execution of Pine inside TradingView. A representative subset must therefore also be evaluated in TradingView with paired 1.5.4 and successor instances using equivalent semantic inputs.

Paired evidence records exact displayed values from Advanced mode; screenshots support transcription but do not replace the recorded numeric comparison.

## 10. G3 — Exact-source Pine compilation

### 10.1 Clean compilation procedure

Use an isolated TradingView chart/layout and a clean Pine Editor buffer:

1. Record the local canonical SHA-256, bytes, line count, first line, and final non-empty line.
2. Copy the complete canonical source into the editor.
3. Verify the editor begins and ends with the expected content; do not trust clipboard completion alone.
4. When practical, round-trip copy the editor content and compare normalized content to the canonical file.
5. Compile the exact source.
6. Record all diagnostics, including zero-error confirmation.
7. Add or update the indicator on the isolated chart.
8. Confirm the chart legend/version agrees with the source identity.

### 10.2 Failure isolation

An error from another indicator, strategy, browser extension, layout object, or stale editor tab is not evidence against this source. Isolate the subject script before attribution and record unrelated errors separately.

### 10.3 Pass criteria

G3 passes only when:

- the complete exact source compiles with no Pine error;
- no truncation or partial paste is detected;
- the compiled instance is the expected RC/final version; and
- the script is successfully added or updated on the chart.

## 11. G4 — Inputs and migration verification

### 11.1 Inputs-dialog matrix

Verify in TradingView:

- exact ten-group order;
- Quick Setup renders in at most ten rows;
- total input-call ceiling is no more than 106;
- inline pairs/groups align without ambiguous ownership;
- every label, option, default, limit, step, tooltip, and status-line display behavior matches the input specification;
- `active` dependencies dim/disable children under every parent state;
- inactive children retain their values when the parent turns off and back on;
- `input.time(0)` presents the expected unset behavior;
- `Confirm Same ATM Snapshot` and `Confirm Current Snapshot` remain distinct;
- alert selectors remain independently configurable;
- defaults produce the approved default experience without implying a valid manual snapshot.

### 11.2 Saved-setting principle

Do not assume TradingView will migrate settings by display label, declaration position, or type. The overhaul is a major-version migration and the user-facing procedure is manual and explicit.

The old instance remains on the duplicated validation layout until semantic equivalence and visual acceptance are complete. The successor is added as a separate instance whenever TradingView permits; overwriting the only working 1.5.4 instance before comparison is prohibited.

### 11.3 Migration test personas

Run at least these saved-setting profiles:

| ID | Profile | Required purpose |
|---|---|---|
| `MIG-01` | Default 1.5.4 | Detect changed defaults and unintended auto-mapping. |
| `MIG-02` | Current Session direct daily SPX, symmetric | Daily primary workflow. |
| `MIG-03` | Current Session annualized, asymmetric | Method/dependency conversion. |
| `MIG-04` | Next Session with VIX1D and VIX | Timing, CBOE, and dashboard migration. |
| `MIG-05` | Full labels/zones and custom legacy styling | Maximum-clutter and non-exact visual migration. |
| `MIG-06` | Ten alert selectors with mixed directions | Independent boolean preservation and alert recreation. |
| `MIG-07` | SPY or another supported linked context | Benchmark applicability and symbol context. |
| `MIG-08` | Unsupported/non-standard context | Fail-closed migration. |

For each profile, record old value, target value, whether TradingView auto-preserved it, whether manual entry was required, semantic outcome, and any intentionally unavailable visual equivalent.

## 12. User-facing 1.5.4-to-2.0.0 mapping

### 12.1 Calculation and timing settings

The migration guide must map every calculation-affecting input one-to-one by semantic meaning, including:

- Map Mode → Session Map;
- Anchor Mode → Anchor Source;
- Manual Anchor Price → Manual Anchor;
- IV Calculation Method → ATM IV Input Method;
- Direct Call/Put daily IV fields → Call/Put Daily IV (%);
- Annualized Call/Put IV fields → Call/Put Annualized IV (%);
- ATM strike, expiration, capture timing, both attestations, RTH session/timezone, trading-day basis, movement reference, and Next Session preview;
- VIX1D/VIX symbols, source timeframes, benchmark applicability, alignment/timing controls, and custom-source attestations.

No migration helper may guess a missing strike, expiration, capture time, attestation, Anchor, IV, or source unit.

### 12.2 Sigma visibility mapping

| 1.5.4 visible magnitudes | Recommended 2.0.0 selection | Exact? |
|---|---|---|
| 1σ, 2σ, 3σ | Core | Yes |
| 0.50σ, 1σ, 1.50σ, 2σ, 3σ | Execution | Yes |
| All ten supported magnitudes | Full | Yes |
| Any subset of 0.50σ, 1σ, 1.50σ, 2σ, 3σ | Custom Major | Yes within those five controls |
| Any other arbitrary intermediate subset | Full, a deliberate reduced major subset, or retain 1.5.4 | No automatic exact equivalent |

The guide must not silently choose a broader or narrower level set when no exact mapping exists.

### 12.3 Styling mapping

- Map an existing look to the closest Visual Style when its family tokens are equivalent enough for the user.
- Use Custom only for the approved family-level controls.
- State plainly that arbitrary per-magnitude colors, widths, styles, and transparency do not have an exact 2.0.0 equivalent.
- Preserve 1.5.4 as the legacy option when exact visual reproduction is operationally required.
- Never present a close visual match as saved-setting compatibility.

### 12.4 Zone mapping

| 1.5.4 contiguous enabled zones | 2.0.0 Sigma Zone Fill | Exact boundary coverage? |
|---|---|---|
| None | Off | Yes |
| Balance only | Balance | Yes |
| Balance through Decision 1 | Through 1σ | Yes |
| Balance through Decision 2 | Through 2σ | Yes |
| All five approved zones | Full Map | Yes |
| Non-contiguous or custom legacy combination | Off, closest contiguous preset, or retain 1.5.4 | No |

Legacy per-zone colors have no exact migration. The successor uses the approved style-derived roles and one transparency control.

### 12.5 Dashboard and labels

- Select Compact, Standard, Advanced, or Custom explicitly; the legacy table does not imply an automatic display-mode match.
- Compact is the recommended default.
- Map label content by meaning to Off, Sigma + Price, Sigma + Distance, or Sigma + Price + Distance as defined in the chart specification. Price Only is legacy-only and has no exact successor option.
- Map label density explicitly to Key Levels, All Enabled, or global Nearest Only.
- The legacy market-structure dashboard toggle maps only to Custom reference rows when the user wants those rows.
- Record that the new status badge and three-column dashboard are intentional additions, not preserved layout geometry.

### 12.6 Alert-selector inputs

The ten selector booleans map one-to-one by frozen alert title and direction. Trigger Mode maps to Bar Close or Intrabar by its existing meaning.

Saved TradingView alert objects are separate from indicator Inputs. TradingView documents that changing indicator parameters after alert creation does not update the alert's stored settings. Therefore every alert intended to use 2.0.0 must be recreated from the verified final instance; changing the chart instance alone is insufficient.

## 13. G5 — Dashboard and chart visual QA

### 13.1 Required viewports

| ID | Layout | Minimum observation |
|---|---|---|
| `VIS-01` | 2560×1440 single chart | Full operating workspace and right-side labels. |
| `VIS-02` | 1920×1080 single chart | Common desktop density. |
| `VIS-03` | 1920×1080 five-pane layout | Primary constrained target from the brief. |
| `VIS-04` | 1366×768 single chart | Small-monitor limitation check. |
| `VIS-05` | Two indicator instances | Position guidance and overlap limitation. |

Record actual browser zoom, chart pane size, price-scale placement, and whether **Scale price chart only** is enabled.

### 13.2 Theme matrix

At minimum, run each critical scenario in TradingView dark and light themes. Custom low-contrast family colors receive a dedicated limitation case, but must not change theme-safe label/status text.

### 13.3 Dashboard cases

Verify every mode and representative aggregate states:

- Compact: valid, warning, blocked, partial;
- Standard: valid, waiting, partial, CBOE warning;
- Advanced: valid, every diagnostic family, timing/provenance rows, exact row ceiling;
- Custom: each row-family toggle and an empty/minimal selection;
- top-right default, every supported position, and two-instance placement;
- no stale cells after mode reduction or component invalidation;
- exact three-column topology and approved alignment/formatting;
- no clipped status/action text in target viewports.

### 13.4 Chart cases

Verify:

- Minimal Institutional and Data-Rich use identical visible fields and truth;
- Anchor/1σ/2σ/3σ hierarchy is recognizable without hue alone;
- Core, Execution, Full, and Custom Major masks;
- ATM Chart Level Scope choices;
- nearest-ATM emphasis cap and exact token transformation;
- Off, Sigma + Price, Sigma + Distance, and Sigma + Price + Distance formats (Price Only is legacy-only);
- Key Levels, All Enabled, and global Nearest Only caps/tie-breaks;
- `ΔPx` suffix only where approved;
- ATM/VIX1D/VIX prefixes;
- all eight label lanes at their exact offsets;
- same-lane, same-tick suppression without moving a label off price;
- all zone-fill presets and exact box reuse;
- badge text, placement, state/mode visibility, and immediate clearing;
- partial component geometry retained only for valid components;
- invalid or waiting geometry removed without stale objects.

### 13.5 Visual pass definition

A visual case passes only when the named requirement is directly inspectable at the recorded viewport. Pine cannot inspect pixels, zoom, pane bounds, or third-party drawings, so no universal collision-free claim is allowed.

Screenshots use this naming pattern:

```text
<gate>-<scenario>-<theme>-<viewport>-<short-sha>.png
```

Human review is required for hierarchy, clipping, legibility, and color distinction. Pixel-perfect screenshot comparison is not required because chart data and TradingView chrome are dynamic.

## 14. G6 — Replay, reload, and lifecycle

### 14.1 Fixed replay scenarios

Use documented fixed market dates with available data and record the replay start/end timestamps. Cover:

- premarket accumulation;
- RTH open;
- intraday valid Current Session state;
- approach to RTH close;
- confirmed close and Next Session finalization;
- post-close state;
- transition from valid to warning/blocked;
- optional CBOE component becoming unavailable while ATM remains valid;
- comparison becoming ineligible;
- chart-context transition to an unsupported timeframe or chart type.

### 14.2 Lifecycle assertions

At every transition verify:

- calculations follow the frozen state model;
- dashboard rows update without stale text;
- invalid drawings are hidden immediately;
- persistent objects are reused within bounds;
- the badge and dashboard agree on aggregate state/action;
- changing a presentation-only input does not change semantic outputs;
- reloading the chart/layout reproduces the expected state from available historical data;
- Bar Replay evidence is labeled replay, never realtime.

### 14.3 Reload and browser refresh

Run a reload after the successor has passed the initial chart cases. Record whether Inputs, dashboard position, presets, and visual state persist. This observes TradingView layout behavior; it does not authorize overwriting the user's primary saved layout.

## 15. G7 — Live-market timing and data

### 15.1 Scheduling

Live validation requires an open market and suitable CBOE data. A closed market produces `BLOCKED`, not `PASS`. Schedule a fresh session for the final exact source when needed.

### 15.2 Required live cases

- One-minute SPX primary chart with supported standard bars.
- Current Session valid ATM workflow using a real, same-snapshot manual option pair supplied by the user.
- VIX1D and VIX enabled with exact timestamp-alignment evidence.
- Host-chart update wait and recovery where observable.
- Partial state when one optional component is intentionally made unavailable without contaminating ATM geometry.
- Next Session timing across the relevant close/finalization boundary.
- Source timeframe coverage for each supported configured CBOE timeframe selected for release validation.
- Final values independently transcribed and recomputed against the frozen formulas.

### 15.3 Live limitations

- A single observed session does not prove all future sessions.
- Manual ATM inputs remain user-supplied; TradingView does not independently validate the broker snapshot.
- A visible VIX/VIX1D plot does not prove exact pair alignment; timestamps must be recorded.
- If tick access is unavailable, record `BLOCKED` for tick-specific evidence and do not infer it from time charts.

## 16. G8 — Alert migration and delivery

### 16.1 Frozen surface

Confirm all ten public conditions retain exact title, message, threshold, direction, eligibility, and order. Chart visibility and display presets must not change alert booleans.

### 16.2 Inventory before mutation

Before any alert action, record existing alerts associated with 1.5.4:

- alert name and condition;
- chart symbol/timeframe;
- input snapshot where visible;
- trigger mode;
- notification channels;
- active/paused state;
- creation date/version when known.

Inventory is read-only. Creating, pausing, deleting, or replacing alerts requires explicit user authorization at that time.

### 16.3 Replacement sequence

When authorized:

1. Keep the 1.5.4 alert active during parallel verification unless duplicate execution would be unsafe.
2. Create the replacement from the exact verified 2.0.0 final indicator instance.
3. Re-enter and verify the semantic inputs and selector boolean.
4. Confirm the alert dialog names the expected condition and trigger mode.
5. Save the new alert and record its identifier/state.
6. Observe a representative server/in-app trigger where practical.
7. Verify each requested external delivery channel separately.
8. Retire the old alert only after explicit authorization and successful replacement evidence.

### 16.4 Alert test cases

- At least one upper and one lower frozen threshold.
- Bar Close and Intrabar configuration behavior.
- Selector enabled/disabled behavior.
- Invalid map suppresses the condition.
- Hidden chart level still preserves the correct alert boolean.
- Presentation preset changes do not alter the condition.
- Server/in-app event log, if triggered.
- Email, push, webhook, or physical-device receipt only when directly observed.

An alert showing `Active` proves configuration state only. It does not prove a trigger or notification delivery.

## 17. G9 — Private TradingView staging

Private staging is recommended before a public update, but is an external cloud mutation and requires separate authorization.

When authorized:

- use a private draft or private script copy tied to the exact final source;
- use a clean, representative chart without unrelated errors or visual clutter;
- verify title, description, chart, visibility, and source identity;
- inspect the source diff before updating;
- record the private URL/identifier and publication timestamp without exposing credentials;
- do not interpret a private draft as public publication.

Official TradingView publishing guidance and publishing rules govern the platform steps; this specification governs project evidence and authorization boundaries.

## 18. G10 — Public TradingView update

### 18.1 Authorization

Public update requires a separate, explicit user instruction after the final evidence packet is presented. Approval of this specification or a future implementation plan is not publication authorization.

### 18.2 Update-in-place procedure

Unless separately changed, update the existing public `Implied Sigma Map` script rather than create a second public listing.

Before the irreversible publish/update action:

- confirm the exact 2.0.0 SHA-256 and compiled version;
- confirm the target existing script identity and visibility;
- inspect the final source diff;
- prepare accurate release notes describing the UI migration and unchanged calculation/alert contracts;
- state known limitations and the migration-guide location;
- use a clean chart that meets TradingView publication rules;
- ask for final publication authorization.

After publication:

- open the public page;
- confirm version/release notes and chart;
- confirm source visibility and publication status;
- record the public URL and timestamp;
- do not claim alerts were migrated merely because the script was updated.

## 19. G11 — Git release

Git operations are independent of TradingView publication.

When explicitly authorized:

1. Review the complete diff and `git diff --check`.
2. Confirm only approved files are included.
3. Confirm no secrets, temporary browser data, or unrelated user changes are staged.
4. Run synchronization and the complete suite on the exact final source.
5. Commit with a scoped message.
6. Tag `v2.0.0` only if the user authorizes a tag.
7. Push the branch/tag only if the user authorizes push.
8. Verify the remote commit/tag rather than assuming command success.

Do not force-push. A local commit, remote push, Git tag, and hosted release are four separately reportable states.

## 20. Rollout sequence

### 20.1 Stage A — Baseline lock

- Complete G0.
- Stop on any baseline mismatch.
- Preserve the working 1.5.4 instance and its settings.

### 20.2 Stage B — RC implementation validation

- Implement as `2.0.0-rc.1` only after a separately approved implementation plan.
- Synchronize generated variants.
- Complete G1 and G2 on every material source change.
- Complete G3 through G6 on the stable RC.
- Fix failures in the canonical source and rerun affected lower gates.

### 20.3 Stage C — Live and alert readiness

- Complete G7 during an appropriate market window.
- Inventory alerts read-only.
- With explicit authorization, configure and test G8 replacements.
- Keep unresolved delivery channels accurately open.

### 20.4 Stage D — Final promotion

- Present the complete RC evidence packet.
- Obtain explicit approval to promote the source identity.
- Change RC metadata to `2.0.0`.
- Rerun final-source local tests, compilation, and visual smoke.
- Update migration, README, changelog, and evidence records for exact final identity.

### 20.5 Stage E — External release

- With separate authorization, privately stage under G9.
- With separate authorization, update the public script under G10.
- With separate authorization, commit/tag/push under G11.
- Report every external state separately.

## 21. Rollback and coexistence

### 21.1 Before public update

Rollback is simply removal of the successor from the duplicated validation layout while retaining the unchanged 1.5.4 instance, baseline fixture, and alerts.

### 21.2 After public update

If a release-blocking regression appears:

- stop creating or migrating additional alerts;
- preserve evidence of the failure;
- tell the user which evidence gate failed and which source hash is affected;
- prepare a corrected successor or an explicitly authorized public revert/update;
- do not silently delete the public version, alerts, layout, or Git history;
- keep 1.5.4 source and migration guidance available for users who require the legacy visual customization.

### 21.3 Data preservation

Never delete or overwrite the only copy of:

- a user's 1.5.4 Inputs configuration;
- an active 1.5.4 alert;
- the baseline source fixture;
- an evidence artifact;
- the primary TradingView layout;
- unrelated working-tree changes.

## 22. Release gate policy

| Milestone | Required passes | Permitted open gates | Claim |
|---|---|---|---|
| Implementation locally complete | G0, G1, G2 | G3–G11 | Locally verified only |
| RC compiles | G0–G3 | G4–G11 | TradingView compiled RC |
| RC UI accepted | G0–G6 | G7–G11 | UI verified RC |
| Live-validated RC | G0–G7 | G8–G11 | Live-market verified RC |
| Alert-ready final | G0–G7; G8 configuration cases | Delivery channels may remain explicitly open | Alert configuration verified |
| Private-stage ready | G0–G7; applicable G8 config; final-source rechecks | G8 unobserved delivery channels, G9–G11 | Release candidate ready for authorized staging |
| Publicly updated | Above plus G9 and G10 | G11; explicitly unobserved delivery channels | Public TradingView 2.0.0 updated |
| Git released | Above plus authorized G11 | Only explicitly recorded non-required evidence | TradingView and Git states both verified |

### 22.1 Waivers

A user may explicitly waive a gate when proceeding is an informed product decision, but:

- the ledger must retain `WAIVED`, not `PASS`;
- the missing evidence and risk must be stated before approval;
- a waiver does not authorize publication, alerts, or Git operations;
- frozen numerical compatibility, Pine compilation, and global fail-closed behavior are not candidates for silent waiver;
- any public-release recommendation must name every waiver.

## 23. Coverage targets

Because Pine line coverage is unavailable, acceptance uses these measurable targets:

- 100% of frozen compatibility contracts mapped to automated or deterministic tests.
- 100% of approved input inventory entries checked statically; every dependency family exercised in TradingView.
- 100% of diagnostic codes and aggregate-state precedence rows exercised deterministically.
- 100% of display-preset masks and Custom resolver branches exercised deterministically.
- 100% of dashboard modes and row ceilings exercised.
- 100% of chart label-density modes, zone presets, theme modes, and badge states exercised.
- 100% of ten alert conditions checked statically and deterministically.
- 100% of numbered success criteria mapped in the traceability matrix.
- All required viewport/theme combinations completed or explicitly marked `FAIL`, `BLOCKED`, or `WAIVED`.
- No unresolved failing test at release recommendation.

Raw source-line coverage percentages must not be invented.

## 24. Code style for verification helpers

Verification additions use small, explicit PowerShell functions; stable fixture IDs; invariant-culture numeric parsing; terminating assertions; and actionable failure messages. They do not silently catch failures.

```powershell
function Assert-EqualContract {
    param(
        [Parameter(Mandatory)] [string] $CaseId,
        [Parameter(Mandatory)] $Actual,
        [Parameter(Mandatory)] $Expected
    )

    if ($Actual -ne $Expected) {
        throw "[$CaseId] Expected '$Expected'; received '$Actual'."
    }
}
```

Fixture records use stable keys and explicit units. Avoid parsing screenshots, localized TradingView text, or dynamic browser chrome in local tests.

## 25. Commands

### 25.1 After every canonical-source change

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1 -Check
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
git diff --check
git status --short
```

### 25.2 Exact-source identity

```powershell
Get-FileHash -Algorithm SHA256 .\SPX_Implied_Sigma_Map.pine
Get-FileHash -Algorithm SHA256 .\Implied_Sigma_Map_Commented.pine
Get-FileHash -Algorithm SHA256 .\Implied_Sigma_Map_Compact.pine
(Get-Item .\SPX_Implied_Sigma_Map.pine).Length
(Get-Content .\SPX_Implied_Sigma_Map.pine).Count
```

### 25.3 Contract inspection

```powershell
rg -n "request\.security|lookahead_|alertcondition|table\.new|line\.new|label\.new|box\.new|extend\.right" .\SPX_Implied_Sigma_Map.pine
rg -n "INDICATOR_VERSION|indicator\(" .\SPX_Implied_Sigma_Map.pine
```

Command output is local evidence only unless the command explicitly queries an authorized external state.

## 26. Project structure ownership

| Artifact | Ownership |
|---|---|
| `SPX_Implied_Sigma_Map.pine` | Only maintenance source for implementation. |
| Generated Pine variants | Regenerated mechanically after canonical changes; never edited directly. |
| `tests/Run-Tests.ps1` | Local static/deterministic contract runner. |
| `tests/fixtures/` | Immutable baseline and machine-readable golden inputs/expectations. |
| `docs/validation/ui-overhaul-baseline-1.5.4.md` | Pre-change identity and baseline evidence. |
| `docs/validation/ui-overhaul-2.0.0.md` | Successor evidence ledger and traceability. |
| `docs/MIGRATION-1.5.4-TO-2.0.0.md` | User-facing manual migration and coexistence guide. |
| `README.md` | Current user workflow and evidence boundary. |
| `CHANGELOG.md` | RC/final change summary and migration notice. |

No production code may depend on validation Markdown, screenshots, historical memory, browser automation, or machine-specific paths.

## 27. TradingView platform constraints

The migration and release procedure relies on these current TradingView behaviors and policies:

- indicator input changes cause the script to re-execute;
- alerts retain the settings captured when the alert was created, so later indicator-parameter changes do not update them;
- layouts hold charts, indicators, and related saved state, so validation uses a duplicate layout rather than the only working layout;
- publishing/updating is an external cloud action with platform rules and durable release notes.

Before execution, recheck current official TradingView documentation because platform behavior can change:

- [Pine inputs](https://www.tradingview.com/pine-script-docs/concepts/inputs/)
- [Getting started with technical alerts](https://www.tradingview.com/support/solutions/43000763315-getting-started-with-technical-alerts/)
- [How to set up alerts](https://www.tradingview.com/support/solutions/43000595315-how-to-set-up-alerts/)
- [TradingView layouts: a quick guide](https://www.tradingview.com/support/solutions/43000746975-tradingview-layouts-a-quick-guide/)
- [Layouts, charts, drawings, and indicators](https://www.tradingview.com/support/solutions/43000692404-layouts-charts-drawings-indicators-and-their-interaction/)
- [Publishing scripts](https://www.tradingview.com/pine-script-docs/writing/publishing/)
- [Script publishing rules](https://www.tradingview.com/support/solutions/43000590599-script-publishing-rules/)

## 28. Risks and mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Saved inputs map unpredictably after declarations move | Wrong live map despite plausible UI | Treat migration as manual, compare semantic inputs, retain old instance. |
| Old alerts keep old settings | User believes new Inputs govern legacy alerts | Inventory and recreate from exact final instance; validate separately. |
| Baseline disappears after canonical edits | Compatibility cannot be reproduced | Freeze exact fixture and hash before first edit. |
| RC evidence is attributed to final metadata source | Exact-source claim becomes false | Rehash and rerun final local/compile/smoke gates. |
| Dynamic charts make screenshots differ | Brittle or misleading pixel comparisons | Scenario checklist plus human visual review. |
| Closed market blocks timing proof | Premature live claim | Mark G7 `BLOCKED`; schedule a suitable session. |
| Unrelated chart script emits an error | False defect attribution | Use isolated chart/editor and document external errors separately. |
| Duplicate instances or alerts both trigger | Operational confusion | Name versions clearly; authorize coexistence; retire old only after replacement. |
| Major UI simplification removes exact legacy style | User cannot reproduce a specialized layout | Explicit mapping table and supported legacy 1.5.4 path. |
| Publication overwrites durable external state | Hard-to-reverse user impact | Private stage, exact diff, evidence packet, final explicit authorization. |
| Git and TradingView states diverge | Release cannot be traced | Record both independently with exact source hash. |
| Tick or delivery channel unavailable | Incomplete evidence hidden as success | `BLOCKED`/`NOT RUN`; scope claims precisely. |

## 29. Boundaries

### Always

- Capture G0 before the first Pine change.
- Bind every result to exact source and context.
- Preserve frozen calculations, requests, alerts, validity, timing, and fail-closed behavior.
- Keep the 1.5.4 baseline instance and settings until successor acceptance.
- Keep historical, local, compile, visual, replay, live, alert, cloud, and Git evidence separate.
- Rerun lower gates after any change that can invalidate them.
- Synchronize generated variants after canonical changes.
- State blocked and unobserved evidence plainly.
- Recreate 2.0.0 alerts from the final verified instance when separately authorized.
- Use the migration guide for every saved configuration.
- Preserve unrelated user changes.

### Ask first

- Begin an implementation plan after this specification is approved.
- Change the proposed 2.0.0/RC identity strategy.
- Create or overwrite a TradingView script, layout, or private publication.
- Create, pause, replace, or delete an alert.
- Promote RC metadata to final 2.0.0.
- Update the existing public TradingView script or create another publication.
- Commit, tag, create a hosted release, or push.
- Waive a required evidence gate.
- Change the baseline fixture after capture.
- Change any approved spec behavior because a test is inconvenient.

### Never

- Claim evidence from one SHA-256 proves another source without an explicit scoped rationale.
- Mark a blocked, waived, historical, owner-reported, or unobserved result as `PASS`.
- Use screenshots as sole proof of numeric or alert equivalence.
- Infer live-market behavior from Bar Replay.
- Infer alert delivery from `Active` status.
- Assume saved Inputs or alerts migrate automatically.
- Delete the only working 1.5.4 instance, layout, or alert before successor validation.
- Forward-fill or approximate unavailable market observations.
- Edit generated Pine variants directly.
- Publish, commit, tag, or push merely because implementation tests pass.
- Force-push or hide unrelated working-tree changes.

## 30. Success criteria

1. An immutable 1.5.4 baseline fixture and manifest are captured before the first Pine edit.
2. Every evidence record identifies exact version, SHA-256, byte count, line count, Git state, context, fixture, timestamp, and outcome.
3. Only the six approved evidence statuses are used.
4. Local, compile, deterministic, visual, replay, live, alert, cloud, and Git evidence remain separate.
5. The successor uses `2.0.0-rc.n` for broad validation and `2.0.0` only after explicit promotion approval.
6. Final metadata promotion triggers fresh local, compile, add/update, and theme-smoke evidence.
7. All existing tests continue to pass and successor static coverage includes every approved UI contract.
8. Baseline and successor resource tests distinguish 65/65/9 from the approved 65/66/9 topology.
9. All four numeric golden cases pass within approved tolerances.
10. Every frozen semantic output and ten alert booleans are equivalent for identical semantic inputs.
11. Every numbered criterion in the approved specifications maps to test or observation evidence.
12. The exact successor source compiles and adds/updates without truncation or Pine errors.
13. The Inputs dialog matches the complete approved inventory, order, dependencies, defaults, and limits.
14. All eight migration personas are recorded without guessed values.
15. Every legacy sigma/zone/style configuration is labeled exact, approximate-by-choice, or legacy-only.
16. Dashboard and chart QA covers every mode, required state, required viewport, and dark/light theme.
17. Visual evidence makes no universal pixel-collision claim.
18. Replay covers premarket, RTH, close, Next Session, invalidation, partial-state, and stale-clearing transitions.
19. Live-market results are recorded only from an open-market observation of the exact source.
20. Existing alerts are inventoried before mutation and replacements are created only with explicit authorization.
21. Every alert created for 2.0.0 uses the exact final instance and recorded inputs.
22. Alert configuration, trigger, in-app/server event, and external-channel delivery are reported independently.
23. The primary user layout and 1.5.4 configuration remain recoverable through acceptance.
24. Private staging, public publication, Git commit, tag, release, and push each require explicit authorization and separate evidence.
25. The migration guide, evidence ledger, README, and changelog identify the exact final version and known limitations.
26. No unresolved test failure is hidden by a waiver or broad success statement.
27. The rollback path preserves user data and does not silently delete external state.
28. The final handoff states precisely which gates passed, failed, were blocked, were waived, or were not run.

## 31. Approval-sensitive decisions

Approval accepts:

- 2.0.0 as the major public successor identity;
- `2.0.0-rc.n` as the broad-validation identity;
- stable public title and short title;
- update-in-place as the default eventual public publication path;
- a mechanically frozen 1.5.4 source fixture before implementation;
- the G0–G11 evidence taxonomy and exact status vocabulary;
- requirement coverage instead of invented Pine line-coverage percentages;
- a manual saved-input migration with parallel 1.5.4/successor comparison;
- explicit exact/non-exact mappings for levels, styles, zones, dashboard, and labels;
- recreation rather than assumed migration of TradingView alert objects;
- duplicated-layout validation and preservation of the primary layout;
- RC-to-final revalidation after the final metadata change;
- private staging as recommended but separately authorized;
- separate authorizations for alerts, cloud changes, publication, commit, tag/release, and push;
- the release gate and rollback policy in this specification.

## 32. Open questions

No unresolved question blocks approval.

The following remain execution-time choices and are intentionally not pre-authorized:

- which market date/window will be used for final G7 live validation;
- which alert conditions and delivery channels the user wants recreated and observed;
- whether to use private staging before the public update;
- whether to update the existing public script after evidence review;
- whether to commit, tag, create a hosted release, or push.

If current TradingView behavior or publishing rules differ when execution begins, stop and amend the affected procedure rather than silently bypassing it.

## 33. Approval gate

Approve this specification only if the exact-source evidence model, 2.0.0 version strategy, baseline preservation, test coverage, TradingView matrix, manual input/layout migration, alert replacement workflow, release gates, external authorization boundaries, and rollback policy are acceptable.

Approval completes the specification phase and authorizes preparation of `tasks/plan.md` only.

Approval does not authorize executing the plan, editing Pine, changing TradingView state, recreating alerts, promoting a release candidate, publishing, committing, tagging, releasing, or pushing.
