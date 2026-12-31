# RC criterion-level acceptance map

Source under review: `SRC-RC5-T15`, version `2.0.0-rc.5`, canonical SHA-256
`DF8EA9121D50B2D104E7BE1E7978BB33C9288D53A50FFD6AD91CAA04180B6AE1`.

This is a coverage map, not a pass report. A local assertion does not execute Pine.
All runtime scenarios below are **BLOCKED** in this session because no browser or
Computer Use execution tool is exposed. Gate outcomes belong in the
[evidence ledger](ui-overhaul-2.0.0.md). Publication is excluded from the current request.

## Local assertion index

Each expression below selects named `Invoke-ContractTest` cases from
[Run-Tests.ps1](../../tests/Run-Tests.ps1),
[Test-ChartLabels.ps1](../../tests/Test-ChartLabels.ps1),
[Test-ReviewRegressions.ps1](../../tests/Test-ReviewRegressions.ps1), or
[Test-IntegratedAcceptance.ps1](../../tests/Test-IntegratedAcceptance.ps1).
Expressions are checked by the suite; they are not Pine line-coverage claims.

| Evidence ID | Test-name expression |
|---|---|
| A-BASE | `^Frozen 1.5.4 fixture and manifest` |
| A-INPUT | `^RC (identity\|inputs\|calculation inputs)` |
| A-WARN | `^(Manual IV\|Call Put divergence)` |
| A-STATE | `^(Component and aggregate\|Primary diagnostic\|Diagnostic catalog\|Review regression initial)` |
| A-PRESET | `^(Dashboard rendered modes\|Magnitude ATM scope)` |
| A-STYLE | `^(Theme palettes\|Dashboard semantic status palettes)` |
| A-DASH | `^(Compact dashboard\|Standard dashboard\|Advanced dashboard\|Custom dashboard\|Expanded \|Dashboard lifecycle\|Review regression (comparison\|Custom))` |
| A-CHART | `^(Task (9\|10) \|Review regression badge)` |
| A-EQUIV | `^(Integrated frozen\|Integrated all ten alert\|Daily-IV formulas\|VIX maps\|Cross-source alignment\|Comparison confidence)` |
| A-NUM | `^Golden fixture units and calculations` |
| A-TOPO | `^(Source-aware topology\|Request and alert topology\|Persistent object budgets\|Frozen alert titles\|Review regression retired)` |
| A-DOC | `^(Integrated migration\|Integrated current documentation\|UI-overhaul evidence ledger\|Release lineage\|Integrated criterion)` |

## Named runtime and procedural scenarios

All observations must record exact source hash, version, bytes/lines, Git state,
symbol/timeframe, sessions/timezone, timestamps, inputs, actual outcome and artifacts.
The specification remains the full procedure; the recipes below locate and name
its independent acceptance work.

| Evidence ID | Gate | Procedure and required observation |
|---|---|---|
| R-COMPILE | G3 | Exact-source clean Pine buffer, first/final content and round-trip checks, compile/add and diagnostics; [section 10](../../SPEC-verification-migration.md#10-g3--exact-source-pine-compilation). Do not save to cloud. |
| R-INPUT | G4 | Normal and narrow Inputs dialogs: ten groups, <=10 Quick Setup rows, <=106 calls, >=30% rendered-row reduction versus 1.5.4 at identical viewport; all defaults/tooltips/active dependencies, both IV modes, all parent off/on value-retention cases and clean status line. |
| R-MIG | G4 | Execute MIG-01 through MIG-08 with paired preserved 1.5.4/RC instances; record each old/new semantic value, auto-preservation observation and explicit visual choice using the [migration guide](../MIGRATION-1.5.4-TO-2.0.0.md). |
| R-DASH | G5 | All four modes x READY/REVIEW/WAITING/PARTIAL/INVALID; six Custom categories separately and in union; row ceilings 9/24/60, all bundles, formatting, sizes, positions, and dashboard off/on clearing. Repeat dark/light VIS-01 through VIS-05. |
| R-CHART | G5 | Every style, magnitude mask, ATM scope, density, four content modes, eight lanes, offsets 1/8/50, map/reference combination, nine zone slots, delta and all badge modes. Inspect exact-price labels, hierarchy, clipping, same-tick priority and low-contrast Custom limitation in dark/light VIS-01 through VIS-05. |
| R-ACCESS | G5 | Measure actual foreground/background label and badge contrast >=4.5:1 and approved dashboard pairs >=7.79:1; inspect text/symbol redundancy, clipping and hierarchy. Record chart theme/colors/zoom; no universal collision claim. |
| R-REPLAY | G6 | Fixed available dates spanning premarket, open, intraday, close, Next Session finalization, warning/invalid/PARTIAL transitions and unsupported chart contexts; inspect live object clearing/reuse, mode shrink, reload consistency and badge/dashboard agreement. Replay is not live freshness proof. |
| R-LIVE | G7 | Open-market same-snapshot broker IV supplied or confirmed by user; Current/Next Session, configured CBOE source resolutions, selected values/timestamps, waits, independent map failures/recovery and numerical recomputation. Record unavailable data rather than guessing it. |
| R-PAIR | G2/G4/G6/G7 | Paired 1.5.4/RC semantic-input cases from sections 9.1-9.3: all four goldens, both ATM shapes and every signed magnitude, Anchor/source values/times, flags, comparisons, movement and ten alert booleans. Include 1D/intraday, unsupported higher/non-standard charts, missing/zero inputs, expiry/attestations and CBOE unavailable/stale/misaligned/valid cases. |
| R-INVENTORY | G8 | Read-only inventory of existing alerts: actual condition, symbol/timeframe, settings snapshot if visible, mode, channels, state and version/date. Compare all ten condition titles/messages against the frozen manifest; create a one-to-one proposed replacement table without mutation. |
| P-ALERT | G8 | NOT RUN: requires verified final source and specific selected alerts/channels. Record configuration, trigger, server/in-app event and each channel separately; no old-alert retirement without separate confirmation. |
| P-RELEASE | G9/G10/G11 | NOT RUN: publishing is excluded. Private/cloud/Git mutations are not implied by local completion; preserve separate target/action authorization and exact-source evidence. |
| P-PROMOTE | Final recheck | NOT RUN: final metadata follows accepted RC evidence and explicit promotion decision; regenerate and repeat local, compile/add and dark/light smoke under a new final hash. |
| P-REVIEW | Evidence | Review exact-source attribution, all gate outcomes, unresolved failures, current-versus-historical documentation, preserved layout/1.5.4 configuration and rollback. No silent waiver or deleted external state. |

## Criterion mapping

Ranges are inclusive and deliberately stay within one specification. Every one of
the 137 criteria has exactly one row owner. Multiple evidence IDs mean all are
required where applicable; listing a future scenario does not mark it completed.

| Criteria | Evidence IDs |
|---|---|
| IE-01..IE-03 | A-INPUT, R-INPUT |
| IE-04 | R-INPUT |
| IE-05..IE-13 | A-INPUT, R-INPUT |
| IE-14 | A-TOPO, R-INVENTORY |
| IE-15..IE-16 | A-INPUT, A-WARN, R-INPUT, R-LIVE |
| IE-17..IE-18 | A-INPUT, R-INPUT |
| IE-19 | R-INPUT, R-MIG |
| IE-20 | A-DOC, P-REVIEW |
| VS-01..VS-07 | A-STATE, R-DASH, R-REPLAY |
| VS-08..VS-11 | A-EQUIV, A-STATE, R-PAIR, R-LIVE |
| VS-12..VS-16 | A-WARN, R-REPLAY, R-LIVE |
| VS-17 | A-CHART, R-REPLAY |
| VS-18 | A-DASH, R-DASH |
| VS-19 | A-CHART, R-CHART |
| VS-20 | A-STYLE, R-ACCESS |
| VS-21 | A-TOPO, R-COMPILE |
| VS-22 | A-DOC, P-REVIEW |
| DP-01..DP-06 | A-PRESET, A-DASH, R-DASH |
| DP-07..DP-09 | A-PRESET, R-CHART |
| DP-10 | A-INPUT, R-INPUT |
| DP-11..DP-14 | A-PRESET, A-EQUIV, R-PAIR, R-CHART |
| DP-15..DP-16 | A-CHART, R-CHART |
| DP-17..DP-18 | A-STYLE, R-CHART |
| DP-19 | A-STYLE, R-ACCESS |
| DP-20 | A-PRESET, R-DASH, R-PAIR |
| DP-21 | A-STATE, A-DASH, R-REPLAY |
| DP-22 | A-TOPO, R-COMPILE |
| DP-23 | A-DOC, P-REVIEW |
| DU-01..DU-02 | A-DASH, A-TOPO, R-DASH |
| DU-03..DU-10 | A-DASH, A-PRESET, R-DASH |
| DU-11 | A-STYLE, R-ACCESS |
| DU-12 | R-DASH |
| DU-13 | A-DASH, R-REPLAY |
| DU-14 | A-EQUIV, R-PAIR |
| DU-15 | A-DOC, P-REVIEW |
| CU-01..CU-02 | A-STYLE, R-CHART |
| CU-03 | R-CHART, R-ACCESS |
| CU-04..CU-18 | A-CHART, R-CHART, R-REPLAY |
| CU-19..CU-20 | A-STYLE, A-CHART, R-ACCESS |
| CU-21..CU-23 | A-TOPO, R-COMPILE |
| CU-24 | A-DOC, P-REVIEW |
| CC-001 | A-BASE, A-DOC, P-REVIEW |
| CC-002 | A-NUM, R-PAIR |
| CC-003 | A-EQUIV, A-STATE, R-PAIR, R-REPLAY, R-LIVE |
| CC-004 | A-TOPO, R-COMPILE |
| CC-005 | A-EQUIV, R-PAIR |
| VM-01 | A-BASE |
| VM-02..VM-04 | A-DOC, P-REVIEW |
| VM-05..VM-06 | A-DOC, P-PROMOTE |
| VM-07 | A-INPUT, A-WARN, A-STATE, A-PRESET, A-STYLE, A-DASH, A-CHART, A-TOPO |
| VM-08 | A-TOPO |
| VM-09 | A-NUM |
| VM-10 | A-EQUIV, R-PAIR |
| VM-11 | A-DOC |
| VM-12 | R-COMPILE |
| VM-13 | A-INPUT, R-INPUT |
| VM-14..VM-15 | A-DOC, R-MIG |
| VM-16..VM-17 | R-DASH, R-CHART, R-ACCESS |
| VM-18 | R-REPLAY |
| VM-19 | R-LIVE |
| VM-20 | R-INVENTORY, P-ALERT |
| VM-21..VM-22 | P-ALERT |
| VM-23 | R-MIG, P-REVIEW |
| VM-24 | P-RELEASE |
| VM-25 | A-DOC, P-PROMOTE, P-REVIEW |
| VM-26..VM-28 | A-DOC, P-REVIEW |

Criterion numbering follows the Success criteria sections of the six UI/migration
specifications and CC-001 through CC-005 in the compatibility contract. Future
renumbering must update this map and its completeness test in the same change.
