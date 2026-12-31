# Implementation Plan: SPX Implied Sigma Map UI/UX Overhaul 2.0.0

**Status:** Approved — 4 Sep 2026\
**Prepared:** 4 Sep 2026\
**Baseline:** 1.5.4\
**Implementation identity:** `2.0.0-rc.1`, incrementing the RC suffix only when necessary\
**Proposed final identity:** 2.0.0\
**Task-list target:** This file. No separate `tasks/todo.md` is created because the approved documentation gate authorized `tasks/plan.md` only.

**Approval record:** The user approved this plan on 4 Sep 2026. Tasks 1–12 and non-public TradingView verification Tasks 13–17 are authorized subject to their fail-closed checkpoints. Tasks 18–22 retain their explicit later authorization gates.

Plan approval authorizes the scoped execution stated above. It does not authorize final-version promotion, alert mutation, TradingView cloud staging, public publication, commit, tag, hosted release, or push.

## 1. Outcome

Deliver the approved P0/P1 UI/UX overhaul as a new major-version experience while preserving the 1.5.4 calculation engine, fixed-anchor behavior, temporal alignment, component-level fail-closed semantics, two-request topology, ten-alert public surface, and bounded object model.

The completed release should provide:

- the approved ten-group Inputs experience with at most 106 input calls;
- warning-only manual snapshot age and Call/Put divergence diagnostics;
- deterministic READY, WAITING, REVIEW, PARTIAL, and INVALID status presentation;
- Compact, Standard, Advanced, and Custom dashboard detail;
- one bounded 3 × 60 dashboard table;
- Minimal Institutional and Data-Rich chart presentation;
- exact shared level presets, ATM chart scopes, label-density rules, zones, themes, and badge behavior;
- exactly 65 lines, 66 labels, and 9 boxes under `CU-A01`;
- a manual 1.5.4-to-2.0.0 migration guide and reversible rollout;
- evidence reported separately for G0 through G11.

## 2. Normative sources

Implementation is governed by these approved documents, in order of dependency:

1. [`SPEC-compatibility-contract.md`](../SPEC-compatibility-contract.md), including `CU-A01`.
2. [`SPEC-input-experience.md`](../SPEC-input-experience.md), including `DP-A01`.
3. [`SPEC-validation-status.md`](../SPEC-validation-status.md).
4. [`SPEC-display-presets.md`](../SPEC-display-presets.md).
5. [`SPEC-dashboard-ui.md`](../SPEC-dashboard-ui.md).
6. [`SPEC-chart-ui.md`](../SPEC-chart-ui.md).
7. [`SPEC-verification-migration.md`](../SPEC-verification-migration.md).

If this plan conflicts with a specification, the specification wins. If a specification conflicts with current repository code or tests about existing 1.5.4 behavior, stop and reconcile the conflict before modifying Pine.

## 3. Current baseline

| Item | Current evidence |
|---|---|
| Canonical source | `SPX_Implied_Sigma_Map.pine` |
| Version | 1.5.4 |
| Lines | 1,883 |
| Bytes | 119,150 |
| SHA-256 | `53AC9A0B241E19EFD70554269CB467B547F30B09DC787823DB9A221EF141C4A8` |
| Local suite | 23 passed, 0 failed |
| Generated variants | Synchronized |
| Branch | `codex/public-release` |
| Current HEAD | `2a83605fab79579164a306bb69704af54152ad01` |
| Working tree | Dirty; all pre-existing changes must be preserved |

The working-tree source—not Git HEAD—is the behavioral baseline. Task 1 freezes it before any Pine edit.

## 4. Scope boundaries

### Included

- Approved P0/P1 input, validation, display, dashboard, chart, migration, and verification work.
- Focused extensions to the dependency-free PowerShell contract suite.
- Deterministic regeneration of the two Pine variants.
- Exact-source TradingView compile, Inputs, visual, replay, reload, and live checks after local implementation.
- Documentation and evidence required by the approved G0–G11 model.

### Excluded without a new approval

- Any mathematical, Anchor, CBOE request, temporal, comparison, or alert-semantic change.
- Any P2/P3 experiment.
- A third data request, second table, unbounded drawings, or object counts beyond 65/66/9.
- Editing generated variants directly.
- TradingView cloud save, private staging, alert creation/retirement, public update, or Git release before their named gates.
- New production dependencies or machine-specific runtime requirements.

## 5. Architecture decisions

### 5.1 One-way dependency flow

```text
approved Inputs
      ↓
existing calculations and frozen truth flags
      ↓
component availability + diagnostic facts
      ↓
aggregate state + primary diagnostic/action
      ↓
display masks + style tokens
      ↓
dashboard row plan          chart render plan
      ↓                            ↓
one 3 × 60 table       65 lines / 66 labels / 9 boxes
```

No presentation output may feed calculations, validity, comparison acceptability, or alerts.

### 5.2 Deep-module seams

- Inputs own values and activation only; they do not mutate other inputs.
- Validation owns component availability, diagnostic facts, severity, suppression, aggregate state, and primary action.
- Display presets own resolved field, magnitude, chart-scope, density, zone, theme, and style tokens.
- Dashboard owns its bounded row plan and table lifecycle.
- Chart owns its bounded line, label, zone, and badge plan and last-bar mutations.
- Tests target the observable resolver/plan contracts instead of duplicating renderer internals.

### 5.3 Source ownership

- Hand-edit only `SPX_Implied_Sigma_Map.pine`.
- Regenerate `Implied_Sigma_Map_Commented.pine` and `Implied_Sigma_Map_Compact.pine` after every canonical change.
- Change `scripts/Sync-PineVariants.ps1` only if generation itself is proven defective and separately justified.
- Preserve strict UTF-8 and Pine v6.

### 5.4 Evidence discipline

- Every checkpoint records the exact source SHA-256.
- Local, compilation, visual, replay, live, alert, cloud, publication, and Git evidence remain distinct.
- A failed browser case returns to the owning local task; the corrected hash repeats all invalidated lower gates.
- RC evidence remains labeled RC after final-version metadata changes.

## 6. Dependency graph and execution order

```text
T01 baseline lock
  ↓
T02 contract harness + evidence ledger
  ↓
T03 Inputs + RC identity
  ↓
T04 snapshot diagnostics
  ↓
T05 aggregate status resolver
  ↓
T06 display masks and style tokens
  ├───────────────┐
  ↓               ↓
T07 Compact       T09 chart geometry/zones
dashboard         ↓
  ↓             T10 labels/badge
T08 expanded       │
dashboard          │
  └───────┬────────┘
          ↓
T11 migration docs
          ↓
T12 integrated local acceptance (G0–G2)
          ↓
T13 compile + Inputs QA (G3–G4)
          ↓
T14 visual QA (G5)
          ↓
T15 replay/reload (G6)
          ↓
T16 live-market validation (G7)
          ↓
T17 alert readiness/inventory
          ↓ explicit promotion approval
T18 final 2.0.0 promotion + exact-source rechecks
          ↓
T19 final-alert replacement (G8, separately authorized)
          ↓
T20 private staging (G9, separately authorized)
          ↓
T21 public update (G10, separately authorized)
          ↓
T22 Git release (G11, separately authorized)
```

Tasks sharing the canonical Pine source are sequential. Documentation or screenshot organization may be prepared independently only after its source hash is frozen; this plan assumes no multi-agent execution.

## 7. Execution protocol

### 7.1 Test-first rule

For every behavior-changing local task:

1. Add or tighten focused assertions for the approved contract.
2. Confirm the assertion detects the missing or incorrect behavior when practical.
3. Implement only the scoped behavior in the canonical Pine source.
4. Regenerate variants and finish with the full local suite passing.

Never weaken a frozen assertion merely to make the successor pass.

### 7.2 Standard local verification

Run after every canonical Pine task:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1 -Check
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
git diff --check
git status --short
Get-FileHash -Algorithm SHA256 .\SPX_Implied_Sigma_Map.pine
```

### 7.3 Definition of Done for each local increment

- Its task-specific acceptance criteria pass.
- Focused and full local tests pass.
- Generated variants are synchronized from the canonical source.
- No frozen semantic contract or unrelated user change is altered.
- The diff is scoped, readable, strict UTF-8, and free of debug/dead code.
- Relevant documentation/evidence identifies the exact source or explicitly remains pending.
- Runtime evidence is never claimed when only local checks were run.

### 7.4 Failure routing

- Formula, validity, request, alert, or topology failure: stop immediately and return to the owning local task.
- Pine compile failure: return to the smallest owning task, fix, then rerun G1–G3.
- Inputs or presentation mismatch: return to T03–T10 as applicable, then rerun invalidated gates.
- Live-data unavailability: record `BLOCKED`; do not change logic to manufacture a pass.
- Publication or Git mismatch: preserve evidence and stop; do not force or overwrite external state.

## 8. Task index

| Task | Deliverable | Gate | Depends on |
|---:|---|---|---|
| 1 | Freeze exact 1.5.4 baseline | G0 | None |
| 2 | Build source-aware contract harness and ledger | G1/G2 foundation | 1 |
| 3 | Deliver RC identity and approved Inputs surface | G1 | 2 |
| 4 | Deliver warning-only snapshot diagnostics | G1/G2 | 3 |
| 5 | Deliver aggregate/component status pipeline | G1/G2 | 4 |
| 6 | Deliver display masks and style-token resolvers | G1/G2 | 5 |
| 7 | Deliver Compact dashboard end to end | G1/G2 | 5, 6 |
| 8 | Deliver Standard, Advanced, and Custom dashboard | G1/G2 | 7 |
| 9 | Deliver chart geometry and zones | G1/G2 | 6 |
| 10 | Deliver chart labels and status badge | G1/G2 | 5, 6, 9 |
| 11 | Write migration and current user documentation | Documentation | 8, 10 |
| 12 | Close integrated local RC acceptance | G0–G2 | 8, 10, 11 |
| 13 | Compile exact RC and validate Inputs | G3–G4 | 12 |
| 14 | Validate dashboard/chart presentation | G5 | 13 |
| 15 | Validate replay, reload, and lifecycle | G6 | 14 |
| 16 | Validate live-market behavior | G7 | 15, market availability |
| 17 | Establish alert readiness and inventory | G8 preparation | 13, 16 |
| 18 | Promote to final 2.0.0 and recheck | Final-source checks | 17, G0–G7 pass/waiver, explicit approval |
| 19 | Replace and validate final alerts | G8 | 18, explicit approval |
| 20 | Stage privately | G9 | 18, explicit approval |
| 21 | Update public TradingView script | G10 | 19/waiver, 20/waiver, explicit approval |
| 22 | Create Git release state | G11 | 21 or explicit alternate order, explicit approval |

## 9. Phase A — Baseline and test foundation

## Task 1: Freeze the exact 1.5.4 baseline

**Description:** Capture the authoritative dirty-working-tree 1.5.4 source before the first Pine edit, including a byte-identical fixture, companion hash, deterministic golden data, and a baseline evidence manifest. Historical TradingView evidence remains labeled historical.

**Acceptance criteria:**

- [x] The frozen fixture is byte-identical to the canonical source and matches SHA-256 `53AC9A0B241E19EFD70554269CB467B547F30B09DC787823DB9A221EF141C4A8`.
- [x] The manifest records version, lines, bytes, branch, HEAD, dirty state, variant hashes, 23/23 result, sync result, and open runtime evidence.
- [x] Golden data includes the four approved numeric cases plus frozen request, alert, and 65/65/9 baseline topology expectations.

**Verification:**

- [x] Compare fixture and canonical bytes and hashes.
- [x] Run `Sync-PineVariants.ps1 -Check` and `Run-Tests.ps1` without modifying Pine.
- [x] Review `git status --short` and confirm no pre-existing user change was overwritten.

**Dependencies:** None.

**Files likely touched:**

- `tests/fixtures/baseline-1.5.4/SPX_Implied_Sigma_Map.pine.fixture`
- `tests/fixtures/baseline-1.5.4/SPX_Implied_Sigma_Map.pine.fixture.sha256`
- `tests/fixtures/ui-overhaul-baseline.json`
- `docs/validation/ui-overhaul-baseline-1.5.4.md`

**Estimated scope:** Medium — four evidence/fixture files.

## Task 2: Build the source-aware contract harness and evidence ledger

**Description:** Extend the dependency-free PowerShell suite so baseline and successor sources are evaluated against the correct resource class, fixture data is parsed with explicit units, and the successor evidence ledger has stable G0–G11 and requirement-traceability sections.

**Acceptance criteria:**

- [x] Baseline checks retain 65/65/9 while RC/final checks require exactly 65/66/9 without loosening declared maxima.
- [x] The harness covers frozen numeric, request, lookahead, alert, ownership, UTF-8, and semantic-equivalence contracts using actionable failures.
- [x] The ledger records only `NOT RUN`, `PASS`, `FAIL`, `BLOCKED`, `NOT APPLICABLE`, or `WAIVED`, each tied to exact-source identity.

**Verification:**

- [x] Parse the JSON fixture successfully under strict PowerShell mode.
- [x] Run the full baseline suite and retain all existing passes.
- [x] Review the ledger structure against G0–G11 and every specification module.

**Dependencies:** Task 1.

**Files likely touched:**

- `tests/Run-Tests.ps1`
- `tests/fixtures/ui-overhaul-baseline.json`
- `docs/validation/ui-overhaul-2.0.0.md`

**Estimated scope:** Medium — test harness and evidence schema.

### Checkpoint A: Baseline lock

- [x] G0 is `PASS` for the exact 1.5.4 working-tree source.
- [x] The existing Pine files remain unchanged.
- [x] The suite and synchronization check pass.
- [x] Any source/hash mismatch stops the plan before Task 3.

## 10. Phase B — Inputs, truth, and presentation resolvers

## Task 3: Deliver RC identity and the approved Inputs surface

**Description:** Change the canonical source identity to `2.0.0-rc.1` and replace the legacy 131-input presentation with the exact ten-group, at-most-106-input inventory. Preserve every calculation-bearing value and map it explicitly to the renamed/reorganized controls.

**Acceptance criteria:**

- [x] Group order, labels, options, defaults, steps, limits, inline IDs, tooltips, `active` dependencies, and `display.none` behavior match `SPEC-input-experience.md` and `DP-A01` exactly.
- [x] Both IV methods, both attestations, all CBOE timing controls, ten independent alert selectors, and every frozen calculation input remain semantically available.
- [x] Calculation values, request topology, alert behavior, and declared object maxima remain unchanged while local contracts and synchronization pass.

**Verification:**

- [x] Run focused input inventory/order/dependency assertions and the full suite.
- [x] Count input calls and rendered-row contract; confirm no more than 106 calls.
- [x] Regenerate/check both variants and inspect the canonical diff for calculation drift.

**Dependencies:** Task 2 and Checkpoint A.

**Files likely touched:**

- `SPX_Implied_Sigma_Map.pine`
- `tests/Run-Tests.ps1`
- `Implied_Sigma_Map_Commented.pine` — generated
- `Implied_Sigma_Map_Compact.pine` — generated

**Estimated scope:** Medium — one canonical input refactor plus contracts.

## Task 4: Deliver warning-only manual snapshot diagnostics

**Description:** Implement the approved IV Capture Time and Call/Put divergence facts with precise boundary behavior, historical/replay qualification, centralized diagnostic codes, and no effect on map validity, comparisons, geometry, or alerts.

**Acceptance criteria:**

- [x] Unset, exact-age, stale, one-minute-ahead, future, and bar-relative capture cases resolve to the approved facts and copy.
- [x] Call=Put, 2%/3%=40%, exact-threshold, above-threshold, annualized, and invalid-leg cases resolve exactly.
- [x] Static dependency checks prove these warnings cannot feed `mapIsValid`, `comparisonAcceptable`, `alertEventAllowed`, or calculated levels.

**Verification:**

- [x] Run deterministic boundary fixtures and intentional suppression cases.
- [x] Run the complete suite and synchronization workflow.
- [x] Review the dependency diff for warning-only isolation.

**Dependencies:** Task 3.

**Files likely touched:**

- `SPX_Implied_Sigma_Map.pine`
- `tests/Run-Tests.ps1`
- `Implied_Sigma_Map_Commented.pine` — generated
- `Implied_Sigma_Map_Compact.pine` — generated

**Estimated scope:** Medium — bounded diagnostic calculations and tests.

## Task 5: Deliver the component and aggregate status pipeline

**Description:** Implement the complete diagnostic catalog, component availability, severity/action lookup, cascade suppression, primary-diagnostic priority, and READY/WAITING/REVIEW/PARTIAL/INVALID aggregate resolver as a one-way presentation layer over frozen truth flags.

**Acceptance criteria:**

- [x] Every diagnostic has one stable code, scope, severity, action class, message, effect, and approved suppression behavior.
- [x] The complete aggregate/visibility truth table passes, including independent component retention under PARTIAL and strict WAITING precedence.
- [x] Existing map, comparison, and alert booleans remain authoritative and cannot depend on status strings, warning visibility, dashboard mode, or color.

**Verification:**

- [x] Run exhaustive aggregate, component, precedence, and suppression fixtures.
- [x] Run frozen semantic comparisons and the full local suite.
- [x] Search dependencies from aggregate/status identifiers back into calculation and alert assignments.

**Dependencies:** Task 4.

**Files likely touched:**

- `SPX_Implied_Sigma_Map.pine`
- `tests/Run-Tests.ps1`
- `Implied_Sigma_Map_Commented.pine` — generated
- `Implied_Sigma_Map_Compact.pine` — generated

**Estimated scope:** Medium — central bounded status resolver.

### Checkpoint B1: Inputs and status foundation

- [x] Tasks 3–5 meet their acceptance criteria and the complete local suite passes.
- [x] Exact request/lookahead/alert contracts and frozen calculations remain unchanged.
- [x] Warning-only diagnostics and aggregate strings have no upstream dependency path.
- [x] Any Pine grammar or type uncertainty is identified before adding presentation resolvers.

## Task 6: Deliver display masks, selection resolvers, and style tokens

**Description:** Implement the orthogonal Dashboard Detail, Sigma Level Preset, ATM Chart Level Scope, Label Density, Sigma Zone Fill, Visual Style, Theme Contrast, and Custom resolvers once, for reuse by both renderers.

**Acceptance criteria:**

- [x] Compact/Standard/Advanced/Custom field masks and Core/Execution/Full/Custom Major magnitude masks match the approved matrices, including `DP-A01`.
- [x] Nearest/within-distance selection, zone mapping, semantic roles, dark/light palettes, and Custom pattern/weight tokens pass exact deterministic fixtures and range caps.
- [x] Orthogonality tests prove presentation choices never change calculated prices, validity, comparison, requests, or alerts.

**Verification:**

- [x] Run mask, tie-break, threshold-boundary, style-token, and Custom-resolver fixtures.
- [x] Run the full suite and synchronization workflow.
- [x] Inspect that renderers consume resolved masks rather than duplicating raw-input branches.

**Dependencies:** Task 5.

**Files likely touched:**

- `SPX_Implied_Sigma_Map.pine`
- `tests/Run-Tests.ps1`
- `Implied_Sigma_Map_Commented.pine` — generated
- `Implied_Sigma_Map_Compact.pine` — generated

**Estimated scope:** Medium — shared presentation foundation.

### Checkpoint B2: Core architecture

- [x] Tasks 3–6 meet their acceptance criteria and the complete local suite passes.
- [x] Exact request/lookahead/alert contracts and frozen calculations remain unchanged.
- [x] Inputs are no more than 106 and presentation dependencies remain one-way.
- [x] If the approved execution turn includes non-public TradingView validation, run a preliminary Pine compile and Inputs smoke test; label it preliminary, not G3/G4 final evidence.

## 11. Phase C — Dashboard and chart vertical slices

## Task 7: Deliver the Compact dashboard end to end

**Description:** Replace the legacy dashboard renderer with the approved single-module 3 × 60 lifecycle and deliver Compact mode for every aggregate state, including bounded row planning, full stale-cell clearing, delete-on-disable behavior, exact formatting, and theme-safe semantic roles.

**Acceptance criteria:**

- [x] Exactly one table is created lazily as 3 × 60, rendered only on the last bar, fully cleared before repaint, and deleted with its handle reset when disabled.
- [x] Compact READY, WAITING, REVIEW, PARTIAL, and INVALID plans match exact slots, row ceiling, status/action copy, and component visibility.
- [x] Deterministic row-plan tests cover formatting, alignment, truncation/wrapping, no stale rows, and overflow fail-closed behavior.

**Verification:**

- [x] Run Compact row-plan/state/lifecycle fixtures.
- [x] Run topology assertions, full suite, synchronization, and diff check.
- [x] Confirm no calculation occurs inside table-cell painting and no second table exists.

**Dependencies:** Tasks 5 and 6.

**Files likely touched:**

- `SPX_Implied_Sigma_Map.pine`
- `tests/Run-Tests.ps1`
- `Implied_Sigma_Map_Commented.pine` — generated
- `Implied_Sigma_Map_Compact.pine` — generated

**Estimated scope:** Medium — first complete dashboard slice.

## Task 8: Deliver Standard, Advanced, and Custom dashboards

**Description:** Extend the proven dashboard module to the remaining display modes, exact section order, paired rows, sigma rows, diagnostic de-duplication, mode ceilings, all nine positions, and Custom category ownership without changing Compact behavior.

**Acceptance criteria:**

- [x] Standard, Advanced, and Custom produce the exact approved fields, packing, ordering, headings, row ceilings, and overflow behavior for every selected-map combination.
- [x] Warning Detail and Custom toggles filter display only; aggregate truth, primary diagnostic, calculations, and alerts remain unchanged.
- [x] Dark/light tokens, positions, sizes, long-text handling, and state reductions leave no clipped contract text or stale cells in deterministic plans.

**Verification:**

- [x] Run every dashboard field-mask and row-plan fixture, including empty/minimal Custom and all-map Advanced.
- [x] Run full local verification and confirm Compact regression fixtures still pass.
- [x] Inspect table lifecycle and row-cursor bounds across all modes.

**Dependencies:** Task 7.

**Files likely touched:**

- `SPX_Implied_Sigma_Map.pine`
- `tests/Run-Tests.ps1`
- `Implied_Sigma_Map_Commented.pine` — generated
- `Implied_Sigma_Map_Compact.pine` — generated

**Estimated scope:** Medium — expansion of one established renderer.

### Checkpoint C1: Dashboard module

- [x] Compact, Standard, Advanced, and Custom row-plan fixtures pass.
- [x] The renderer owns one bounded 3 × 60 table and no caller owns physical row numbers.
- [x] Mode changes and dashboard disablement leave no stale table state.
- [x] Chart work starts only after dashboard regressions are clean.

## Task 9: Deliver chart geometry, line hierarchy, and zones

**Description:** Implement the chart line/zone plan and last-bar mutation boundary using the approved masks, exact 65-line and 9-box inventories, finite session geometry, semantic style hierarchy, ATM scope/nearest emphasis, reference behavior, and fail-closed component clearing.

**Acceptance criteria:**

- [x] Line plans match family masks, ATM scope, nearest-emphasis +1/−12 caps, reference rules, finite extents, and all operational states without changing level prices.
- [x] Zone presets map exactly to existing nine boxes, never force boundary lines, remain borderless/bounded, and clear immediately when ATM is unavailable.
- [x] Persistent topology remains one-time allocated at 65 lines and 9 boxes with no `extend.right`, per-bar allocation, or stale active geometry.

**Verification:**

- [x] Run line-plan, ranking/tie-break, style, zone-slot, and lifecycle fixtures.
- [x] Run topology/resource assertions and the full synchronization/test workflow.
- [x] Inspect that the render plan consumes frozen geometry and never feeds upstream truth.

**Dependencies:** Task 6.

**Files likely touched:**

- `SPX_Implied_Sigma_Map.pine`
- `tests/Run-Tests.ps1`
- `Implied_Sigma_Map_Commented.pine` — generated
- `Implied_Sigma_Map_Compact.pine` — generated

**Estimated scope:** Medium — complete bounded geometry slice.

## Task 10: Deliver level labels and the on-chart status badge

**Progress (2026-09-09):** Local label/badge acceptance was recorded for SRC-RC1-T10. The user subsequently approved four review corrections and removal of disconnected presentation code; SRC-RC1-REVIEW1 passed 73 local tests and the user reported successful TradingView compilation. The evidence ledger records the report and unchanged local hashes separately from the full exact-source G3 procedure. Visual, replay, live and Profiler acceptance remain open.

**Description:** Implement the exact label content/density pipeline, global Nearest Only selection, right-side lanes, same-tick duplicate suppression, optional `ΔPx`, theme-safe text, and the single `CU-A01` status label with approved state/mode content and placement.

**Acceptance criteria:**

- [x] Off, Sigma + Price, Sigma + Distance, Sigma + Price + Distance, Key Levels, All Enabled, and global Nearest Only produce exact prefixes, precision, caps, tooltips, tie-breaks, and `ΔPx` behavior.
- [x] Eight lanes stay within `bar_index + 57`; same-lane/same-tick suppression never moves a label off price and makes no pixel-collision claim.
- [x] The 66th and only additional label is the persistent status badge; its visibility, text, foreground/background, adaptive placement, and immediate clearing match the state matrix.

**Verification:**

- [x] Run label candidate, global nearest, lane, duplicate, tooltip, distance, and badge fixtures.
- [x] Assert exact successor topology 65 lines/66 labels/9 boxes and declared 70/70/12 maxima.
- [x] Run the full synchronization/test workflow and inspect all label mutation paths.

**Dependencies:** Tasks 5, 6, and 9.

**Files likely touched:**

- `SPX_Implied_Sigma_Map.pine`
- `tests/Run-Tests.ps1`
- `Implied_Sigma_Map_Commented.pine` — generated
- `Implied_Sigma_Map_Compact.pine` — generated

**Estimated scope:** Medium — complete bounded label/status slice.

### Checkpoint C2: Integrated presentation

- [x] Tasks 7–10 pass all focused and full local contracts.
- [x] Integrated topology is exactly one 3 × 60 table, 65 lines, 66 labels, and 9 boxes.
- [x] The exact two requests and ten alerts remain unchanged.
- [x] A source hash is recorded for the integrated RC before documentation and browser evidence begin.

## 12. Phase D — Migration documentation and local RC acceptance

## Task 11: Write migration and current user documentation

**Progress (2026-09-09):** Documentation complete: migration guide, README and changelog; 50 semantic input identifiers, all eight personas and local links checked. Persona execution remains a separate G4 requirement.

**Description:** Produce the manual 1.5.4-to-2.0.0 migration guide and update current documentation for the new input workflow, intentional non-equivalences, layout coexistence, alert recreation requirement, rollback path, and RC status without claiming unobserved gates.

**Acceptance criteria:**

- [x] The guide maps every calculation/timing input and classifies sigma, style, zone, dashboard, label, layout, and alert migrations as exact, explicit-choice, or legacy-only.
- [x] README and changelog describe the RC behavior, `Scale price chart only`, manual provenance, evidence boundaries, and 1.5.4 coexistence accurately.
- [x] No documentation says settings, layouts, alerts, cloud state, publication, or Git state migrated automatically.

**Verification:**

- [x] Cross-check the guide against the exact approved input inventory and eight migration personas.
- [x] Run documentation contracts and local-link checks.
- [x] Review wording for current-vs-historical and RC-vs-final evidence accuracy.

**Dependencies:** Tasks 8 and 10.

**Files likely touched:**

- `docs/MIGRATION-1.5.4-TO-2.0.0.md`
- `README.md`
- `CHANGELOG.md`

**Estimated scope:** Medium — three user/release documents.

## Task 12: Close integrated local RC acceptance

**Progress (2026-09-09):** Local preparation and criterion mapping complete; G1 PASS. G2 remains BLOCKED by the paired TradingView comparison required by specification section 9.4. Checked items below refer to local source/deterministic evidence, not Pine execution. Task 12 and Checkpoint D remain open; no waiver or final promotion.

**Description:** Complete G1/G2 coverage and the criterion-level traceability matrix for the exact integrated RC, review the full diff, and prove that presentation changes are isolated from every frozen semantic result.

**Acceptance criteria:**

- [x] Every numbered criterion in all approved specifications maps to an automated assertion or named future TradingView scenario.
- [x] All frozen numeric, state, request, lookahead, alert, topology, UTF-8, ownership, input, status, preset, dashboard, and chart contracts pass for the exact RC.
- [x] The reviewed diff contains no unintended formula, Anchor, temporal, comparison, alert, dependency, or unrelated-user-change drift.

**Verification:**

- [x] Run sync-check, full suite, `git diff --check`, status, hashes, and focused contract searches. Regeneration was unnecessary because Pine was unchanged and variants already matched.
- [x] Compare baseline and successor semantic fixture outputs within approved tolerances.
- [x] Record G0, G1, and G2 outcomes and exact source identity in the ledger.

**Dependencies:** Tasks 8, 10, and 11.

**Files likely touched:**

- `tests/Run-Tests.ps1`
- `docs/validation/ui-overhaul-2.0.0.md`

**Estimated scope:** Medium — integrated audit and evidence closure.

### Checkpoint D: Local RC acceptance

- [ ] G0, G1, and G2 are `PASS` for the exact integrated RC.
- [x] No local failure or unmapped normative criterion remains.
- [x] The evidence packet distinguishes local checks, user-reported compilation and open exact-source/runtime gates, with missing observation context identified.
- [ ] Proceed to the existing TradingView session only under an approved execution turn; do not save or publish to cloud.

## 13. Phase E — TradingView integration evidence

## Task 13: Compile the exact RC and validate the Inputs experience

**Progress (2026-09-09):** The user reports that the corrected indicator compiles without problems in TradingView (REPORT-COMPILE-REVIEW1-001). Local source hashes remain unchanged. The combined exact-source/add-update criterion below and the G4 Inputs/migration matrix remain open because their detailed observations have not been recorded.

**Description:** Paste the complete exact RC into a clean Pine Editor context, verify against truncation, compile/add it on an isolated or duplicated chart, and execute the G4 Inputs and eight-persona migration matrix without overwriting the only 1.5.4 configuration.

**Acceptance criteria:**

- [ ] The round-tripped source identity is verified as far as the platform permits, compiles without Pine errors, and adds/updates as the expected RC.
- [ ] Group order, rows, inline layout, active controls, tooltips, defaults, value persistence, and status-line behavior match the specification at normal and narrow dialog widths.
- [ ] All eight migration personas retain the old instance and record old value, target value, auto-preservation, manual action, semantic outcome, and non-exact visual choices.

**Verification:**

- [ ] Record G3 and G4 separately with chart symbol, timeframe, layout, timestamp, source hash, and artifacts.
- [ ] Inspect the first/final editor content and any diagnostics; isolate unrelated indicator errors.
- [ ] Recompute representative displayed values rather than judging them from line placement.

**Dependencies:** Task 12 and approved non-public TradingView execution.

**Files likely touched:**

- `docs/validation/ui-overhaul-2.0.0.md`
- `docs/validation/assets/ui-overhaul/`

**Estimated scope:** Medium — exact-source compile and structured Inputs QA.

## Task 14: Validate dashboard and chart presentation

**Description:** Execute G5 across all approved modes, states, themes, viewports, map combinations, positions, two-instance guidance, label modes, scopes, presets, zones, and low-contrast limitation cases using scenario-coded evidence.

**Acceptance criteria:**

- [ ] Dashboard cases cover all modes and aggregate states with exact content, ceilings, formatting, stale clearing, positions, and no unsupported overlap claim.
- [ ] Chart cases cover both visual styles, all masks/scopes/densities/zones, hierarchy, prefixes, lanes, duplicate suppression, `ΔPx`, partial clearing, and badge behavior.
- [ ] Dark/light review passes at 2560×1440, 1920×1080, five-pane 1920×1080, 1366×768, and two-instance targets, or each exception is accurately classified.

**Verification:**

- [ ] Record each `VIS-*` scenario and screenshot using the gate/scenario/theme/viewport/short-hash naming rule.
- [ ] Perform human legibility, clipping, hierarchy, and color review; do not use pixel appearance as numeric proof.
- [ ] Record G5 separately from compilation, replay, and live behavior.

**Dependencies:** Task 13.

**Files likely touched:**

- `docs/validation/ui-overhaul-2.0.0.md`
- `docs/validation/assets/ui-overhaul/`

**Estimated scope:** Medium — broad but bounded visual matrix.

## Task 15: Validate replay, reload, and lifecycle behavior

**Description:** Execute G6 on fixed historical dates through premarket, RTH, close, Next Session finalization, invalidation, PARTIAL transitions, unsupported context, dashboard mode reduction, and chart reload without presenting replay as realtime proof.

**Acceptance criteria:**

- [ ] Fixed scenarios cover all required temporal transitions and preserve frozen calculations/state precedence.
- [ ] Dashboard cells and component drawings clear immediately when modes shrink or components become invalid/waiting; persistent objects remain bounded and reused.
- [ ] Reload reproduces expected available historical state and preserves approved local Inputs/layout behavior without overwriting the primary user layout.

**Verification:**

- [ ] Record replay timestamps, session/timezone, settings, exact RC hash, and outcomes.
- [ ] Compare dashboard and badge aggregate/action text at every transition.
- [ ] Mark G6 independently; leave live and alert-delivery gates open.

**Dependencies:** Task 14.

**Files likely touched:**

- `docs/validation/ui-overhaul-2.0.0.md`
- `docs/validation/assets/ui-overhaul/`

**Estimated scope:** Medium — fixed lifecycle matrix.

### Checkpoint E: RC UI acceptance

- [ ] G0–G6 are `PASS` for one exact RC hash.
- [ ] Any viewport/platform limitation is explicit and does not contradict an approved criterion.
- [ ] No cloud save, publication, alert mutation, or Git action has occurred.
- [ ] If a correction is required, return to its owning task and invalidate/repeat affected evidence.

## 14. Phase F — Live readiness and final promotion

## Task 16: Validate live-market timing and numerical behavior

**Description:** During a suitable open-market window, execute G7 on the exact accepted RC using a supported SPX time chart, real same-snapshot manual ATM inputs supplied or confirmed by the user, VIX1D/VIX timestamp evidence, and the required Current/Next Session cases.

**Acceptance criteria:**

- [ ] Live observations prove only the recorded symbol, timeframe, source resolution, session, timestamp, and RC hash; unavailable cases remain `BLOCKED`.
- [ ] Selected CBOE observations/timestamps, host-update waits, component availability, and PARTIAL recovery obey the frozen temporal contract.
- [ ] Independently recomputed ATM, VIX1D, and VIX values match displayed outputs within approved tolerances and source-quality caveats.

**Verification:**

- [ ] Record G7 with exact source/context, raw displayed inputs, timestamps, calculations, and limitations.
- [ ] Exercise each supported configured CBOE source timeframe chosen for release validation.
- [ ] Keep tick-specific evidence `BLOCKED` if the available plan still lacks tick bars.

**Dependencies:** Task 15 and suitable market/data availability.

**Files likely touched:**

- `docs/validation/ui-overhaul-2.0.0.md`
- `docs/validation/assets/ui-overhaul/`

**Estimated scope:** Medium — market-window-dependent evidence.

## Task 17: Establish alert readiness and inventory existing alerts

**Description:** Verify the RC exposes the exact ten frozen conditions and inventory existing 1.5.4 alerts read-only. Prepare a one-to-one final-alert replacement matrix without creating, pausing, deleting, or replacing any alert.

**Acceptance criteria:**

- [ ] All ten titles, messages, directions, thresholds, ordering, selectors, trigger modes, eligibility gates, and hidden-level independence match 1.5.4.
- [ ] Existing alerts are recorded with condition, chart context, visible input snapshot, trigger mode, channels, state, and known version/date.
- [ ] The replacement matrix identifies each final 2.0.0 alert and requested channel while clearly leaving creation/delivery `NOT RUN`.

**Verification:**

- [ ] Compare Pine and TradingView condition lists to the frozen alert fixture.
- [ ] Inspect existing alert configuration without mutation.
- [ ] Record alert readiness separately from trigger and delivery evidence.

**Dependencies:** Tasks 13 and 16.

**Files likely touched:**

- `docs/validation/ui-overhaul-2.0.0.md`

**Estimated scope:** Small — read-only alert/evidence preparation.

### Checkpoint F: Promotion decision

- [ ] Present the exact RC evidence ledger, failures, blocks, waivers, and migration guide.
- [ ] Confirm G0–G7 and alert-readiness status without overstating G8 delivery.
- [ ] Obtain explicit user approval before changing RC metadata to final 2.0.0.
- [ ] Alert creation, private staging, public update, and Git operations remain separately unauthorized.

## Task 18: Promote the accepted RC to final 2.0.0 and recheck exact source

**Description:** After explicit promotion approval, change only the approved release identity from the accepted RC to 2.0.0, regenerate variants, update version-sensitive tests/changelog evidence, and rerun the required exact-final-source local, compile, add/update, and dark/light smoke checks.

**Acceptance criteria:**

- [ ] Header, `INDICATOR_VERSION`, dashboard, tests, and changelog agree on 2.0.0 while all non-metadata Pine behavior remains equivalent to the accepted RC.
- [ ] The final source passes synchronization, complete local suite, Pine compilation, add/update confirmation, and targeted dark/light visual smoke.
- [ ] RC evidence remains labeled with the RC hash and final rechecks are recorded under the new 2.0.0 hash.

**Verification:**

- [ ] Diff final vs accepted RC and confirm only approved version/documentation changes.
- [ ] Run the standard local workflow and record all final hashes.
- [ ] Compile/add the exact final source and record targeted theme smoke evidence.

**Dependencies:** Task 17, G0–G7 passes or an explicit recorded waiver for any unavailable release gate, and explicit promotion approval at Checkpoint F.

**Files likely touched:**

- `SPX_Implied_Sigma_Map.pine`
- `tests/Run-Tests.ps1`
- `Implied_Sigma_Map_Commented.pine` — generated
- `Implied_Sigma_Map_Compact.pine` — generated
- `CHANGELOG.md`

**Estimated scope:** Small — metadata promotion plus mandatory revalidation.

### Checkpoint G: Exact final source

- [ ] The final 2.0.0 hash is recorded and all required final-source rechecks pass.
- [ ] RC evidence remains attributed only to the RC hash.
- [ ] Alerts, cloud staging, public publication, and Git remain unchanged.
- [ ] Obtain each external authorization separately before its task begins.

## 15. Phase G — Separately authorized external release gates

## Task 19: Replace and validate alerts from the exact final instance

**Description:** Only after explicit alert authorization, create selected replacement alerts from the exact verified final 2.0.0 instance, observe representative upper/lower behavior, record each delivery channel independently, and retire old alerts only after a second explicit destructive-state confirmation.

**Acceptance criteria:**

- [ ] Every new alert is created from the final hash/version with recorded semantic Inputs, condition, trigger mode, and notification channels.
- [ ] Configuration, server/in-app trigger, and each external delivery channel receive separate statuses; `Active` alone is never delivery proof.
- [ ] No 1.5.4 alert is paused/deleted until its replacement passes the authorized scope and the user explicitly authorizes retirement.

**Verification:**

- [ ] Execute at least one upper and one lower representative condition plus invalid/hidden-level independence cases.
- [ ] Inspect TradingView event logs and only the channels directly observed.
- [ ] Record G8 against the exact final source and preserve unresolved channels as open.

**Dependencies:** Task 18 and explicit alert authorization.

**Files likely touched:**

- `docs/validation/ui-overhaul-2.0.0.md`

**Estimated scope:** Medium — external configuration and event evidence.

## Task 20: Stage the exact final source privately

**Description:** Only after explicit cloud authorization, create or update a private TradingView draft/copy using the exact final source and a clean representative chart, then verify source identity, description, chart, visibility, and release text without claiming public publication.

**Acceptance criteria:**

- [ ] The private target, visibility, exact final hash/version, chart, description, and release text are confirmed before and after staging.
- [ ] The final diff and known limitations are reviewed before the cloud mutation.
- [ ] G9 records the private identifier/URL and timestamp while public state remains unchanged.

**Verification:**

- [ ] Open the private result and confirm identity/content.
- [ ] Compare staged content with the exact local final source as far as TradingView permits.
- [ ] Record G9 independently from G10 and G11.

**Dependencies:** Task 18 and explicit private-staging authorization.

**Files likely touched:**

- `docs/validation/ui-overhaul-2.0.0.md`

**Estimated scope:** Small — one authorized private staging operation.

### Checkpoint H: Authorized alert and staging state

- [ ] G8 and G9 accurately distinguish passes from unobserved channels or waivers.
- [ ] No old alert was retired without the required confirmation.
- [ ] Private staging is not described as public publication.
- [ ] Present the final pre-publication evidence before requesting G10 authorization.

## Task 21: Update the existing public TradingView script

**Description:** Only after final publication authorization, update the existing public `Implied Sigma Map` listing in place with the exact verified 2.0.0 source, accurate release notes, clean chart, migration notice, and known limitations.

**Acceptance criteria:**

- [ ] The target public script identity, visibility, final hash/version, source diff, release notes, and chart are confirmed before the irreversible update.
- [ ] The public page shows the intended 2.0.0 update, release notes, chart, and source visibility after publication.
- [ ] G10 records URL/timestamp and does not imply alert migration or Git publication.

**Verification:**

- [ ] Inspect the public page after update and compare its visible identity/release notes.
- [ ] Record exact publication evidence and any platform limitation.
- [ ] Confirm no second public listing was created unintentionally.

**Dependencies:** Task 18, applicable Task 19 status or explicit waiver, Task 20 or explicit staging waiver, and final publication authorization.

**Files likely touched:**

- `docs/validation/ui-overhaul-2.0.0.md`

**Estimated scope:** Small — one authorized public update and verification.

## Task 22: Create the authorized Git release state

**Description:** After explicit Git authorization, review and stage only approved files, rerun final local verification, commit the scoped release, and create/push a tag or hosted release only to the exact extent authorized. Verify remote state without force-push.

**Acceptance criteria:**

- [ ] Staging excludes secrets, temporary browser artifacts, unrelated changes, and unapproved files; final tests/sync/diff checks pass immediately before commit.
- [ ] Commit, tag `v2.0.0`, hosted release, branch push, and tag push occur only when individually authorized and are recorded separately.
- [ ] Remote commit/tag state is verified and G11 is not used as proof of TradingView state.

**Verification:**

- [ ] Review staged diff and exact final hash before commit.
- [ ] Verify local commit/tag and authorized remote refs after each operation.
- [ ] Record G11 plus any intentionally unperformed Git states.

**Dependencies:** Task 21 unless the user explicitly approves a different Git/publication order, plus explicit Git authorization.

**Files likely touched:**

- `docs/validation/ui-overhaul-2.0.0.md`

**Estimated scope:** Small — scoped release-state operations.

### Checkpoint I: Final handoff

- [ ] Every gate G0–G11 is labeled `PASS`, `FAIL`, `BLOCKED`, `NOT RUN`, `NOT APPLICABLE`, or `WAIVED` for an exact source/context.
- [ ] Migration, rollback, alert, cloud, publication, and Git states are explicit.
- [ ] No unresolved failure is hidden by a broad “done” or “fully verified” claim.
- [ ] The user receives exact local paths, TradingView identifiers/URLs when authorized, source hashes, and remaining limitations.

## 16. Specification-to-task traceability

| Specification | Primary implementation tasks | Verification tasks |
|---|---|---|
| Compatibility contract | 1, 2; preserved by 3–10 | 12, 13, 16, 17, 18 |
| Input experience | 3 | 12, 13, 11 |
| Validation status | 4, 5 | 7, 8, 10, 12–16 |
| Display presets | 6 | 7–10, 12, 14 |
| Dashboard UI | 7, 8 | 12, 14, 15 |
| Chart UI | 9, 10 | 12, 14, 15 |
| Verification and migration | 1, 2, 11–22 | G0–G11 ledger |

Task 12 must expand this module-level table into criterion-level traceability before local RC acceptance.

## 17. Risks and mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Large Pine monolith couples otherwise separate modules | High | Keep plan seams explicit; finish one bounded vertical slice and full tests at a time. |
| Input reordering breaks saved settings | High | Major version, manual migration, parallel old/new instances, eight personas. |
| Presentation identifiers leak into calculation gates | High | Static dependency assertions plus semantic equivalence fixtures. |
| Diagnostic cascade changes truth | High | Preserve raw flags; suppression affects display list only. |
| Dashboard row overflow or stale cells | Medium | Fixed cursor bounds, deterministic row plans, full 3×60 clear. |
| Label density creates clutter | Medium | Exact global caps, lanes, same-tick suppression, viewport QA. |
| `CU-A01` expands beyond the badge | High | Source-class topology test and badge-exclusive assertion. |
| Clipboard truncates TradingView source | High | Clean editor, first/final-line checks, round-trip verification. |
| Closed market blocks G7 | Medium | Record `BLOCKED`; schedule another market window without changing code. |
| Old alerts keep 1.5.4 snapshots | High | Inventory, final-instance recreation, independent delivery evidence. |
| Dirty working tree loses user work | High | Freeze baseline, inspect each diff, never reset/checkout/overwrite broadly. |
| RC evidence is misattributed to final | High | New final hash plus required local/compile/add/theme smoke. |

## 18. Open execution choices

No unresolved design question blocks plan approval. These decisions remain deliberately deferred to their evidence gates:

- the exact open-market window and broker-provided ATM snapshot for G7;
- which alerts and delivery channels to recreate under G8;
- whether to waive unavailable tick-chart runtime evidence;
- whether private staging is required before public update;
- whether and when to promote RC metadata to final;
- whether and when to publish, commit, tag, release, or push.

## 19. Plan approval gate

Approve this plan only if the dependency order, task slices, acceptance criteria, verification commands, checkpoint policy, 2.0.0 RC/final workflow, migration strategy, and external authorization boundaries are acceptable.

Approval authorizes execution of local implementation Tasks 1–12 and non-public TradingView verification Tasks 13–17 in the available session, subject to fail-closed checkpoints and required market/user data. It does not authorize:

- promotion to final 2.0.0;
- creation, pause, replacement, or deletion of alerts;
- TradingView cloud save or private staging;
- public TradingView publication/update;
- Git commit, tag, hosted release, or push.

Those actions require the later explicit approvals stated in Tasks 18–22.
