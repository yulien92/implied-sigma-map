# Capability Map: SPX Implied Sigma Map UI/UX Overhaul

**Status:** Approved — 4 Sep 2026\
**Scope:** Approved P0/P1 UI/UX work only. No Pine implementation is authorized by this document.

**Approval record:** The user approved the seven-module decomposition, dependency direction, build order, scope, boundaries, and working assumptions on 4 Sep 2026. Detailed module behavior still requires approval through the specification sequence below.

## Objective

Redesign the indicator's setup, validation feedback, dashboard, and chart presentation while preserving the calculation engine and its fail-closed behavior. The result should be compact, decision-oriented, usable in a dense multi-chart workspace, and independently verifiable in TradingView.

## Working assumptions

1. Version 1.5.4 calculation formulas, anchor behavior, CBOE request topology, annualization conventions, and per-map fail-closed rules are frozen.
2. Existing validation and component-gating semantics remain unchanged unless a later approved module specification explicitly authorizes a behavioral change.
3. New TradingView-facing labels and microcopy remain in English.
4. The redesigned defaults target a new major-version experience. Migration effects on saved inputs, chart instances, and alerts must be documented before release.
5. Existing persistent drawing and table budgets remain capped; the redesign adds no data requests and no unbounded object allocation.
6. Each module below requires its own approved specification before implementation begins.

## Capability modules

| Module ID | Responsibility | Depends on | Explicitly excludes |
|---|---|---|---|
| `compatibility-contract` | Freeze the exact behavioral baseline: formulas, anchors, request topology, validity rules, object budgets, and source fingerprints used to detect unintended drift. | — | UI design and implementation |
| `input-experience` | Define input grouping, naming, inline layout, conditional activation, status-line visibility, daily setup flow, snapshot timestamp, and configurable warning thresholds. | `compatibility-contract` | Calculation changes and dashboard rendering |
| `validation-status` | Define Valid, Info, Warning, Blocking, and Partial presentation; snapshot freshness and Call/Put divergence diagnostics; action-oriented microcopy; and preservation of component-level gating. | `compatibility-contract`, `input-experience` | New market-data inference or silent fallback behavior |
| `display-presets` | Define Compact, Standard, Advanced, and Custom presets; their exact visibility matrix; style tokens; and deterministic row/level rules. | `input-experience`, `validation-status` | Table or chart object implementation |
| `dashboard-ui` | Define and implement the single persistent three-column dashboard, row budgets, invalid/partial layouts, hierarchy, spacing, and dark/light-theme behavior. | `display-presets`, `validation-status` | Chart-line and chart-label rendering |
| `chart-ui` | Define and implement the Minimal Institutional chart layer: line hierarchy, labels, status badge, contrast, nearest-pair treatment, and bounded object reuse. | `display-presets`, `validation-status` | Dashboard table rendering and new data requests |
| `verification-migration` | Prove compatibility and presentation through static checks, golden baselines, TradingView compilation, dark/light visual QA, five-pane workspace QA, replay checks, and migration/release documentation. | All preceding modules | Treating one evidence gate as proof of another |

## Dependency direction and build order

```text
compatibility-contract
        ↓
input-experience
        ↓
validation-status
        ↓
display-presets
        ↓
dashboard-ui ──┐
chart-ui ──────┴──→ verification-migration
```

`dashboard-ui` and `chart-ui` may proceed independently after their upstream specifications are approved. `verification-migration` is last because it evaluates the exact integrated source, while still recording compilation, chart/replay, publication, and live-alert evidence as separate gates.

## System boundaries

- The numerical calculation layer is outside this redesign's implementation scope.
- `SPX_Implied_Sigma_Map.pine` remains the only hand-edited Pine source.
- Generated commented and compact variants remain outputs of the existing synchronization workflow.
- P2/P3 ideas are excluded unless separately proposed and approved after P0/P1 acceptance.
- Publication, alert creation, and live delivery are not implicitly authorized by approval of this map.

## Proposed specification sequence

After this capability map is approved, specifications will be written and reviewed in this order:

1. `SPEC-compatibility-contract.md`
2. `SPEC-input-experience.md`
3. `SPEC-validation-status.md`
4. `SPEC-display-presets.md`
5. `SPEC-dashboard-ui.md`
6. `SPEC-chart-ui.md`
7. `SPEC-verification-migration.md`

No implementation plan, task decomposition, or Pine edit begins until the relevant specifications are approved.

## Phase 0 approval gate

Approval of this map confirms only:

- the seven module IDs and responsibilities;
- the dependency direction and build order;
- the P0/P1 scope and stated system boundaries; and
- the working assumptions that future specifications must preserve or explicitly supersede.

Approval does not approve detailed UX behavior, source changes, publication, or release.
