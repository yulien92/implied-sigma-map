# UI Overhaul Baseline — 1.5.4

**Status:** G0 PASS\
**Captured:** 4 Sep 2026\
**Purpose:** Immutable pre-overhaul identity and deterministic compatibility reference

## Exact source identity

| Artifact | Lines | Bytes | SHA-256 |
|---|---:|---:|---|
| `SPX_Implied_Sigma_Map.pine` | 1,883 | 119,150 | `53AC9A0B241E19EFD70554269CB467B547F30B09DC787823DB9A221EF141C4A8` |
| `Implied_Sigma_Map_Commented.pine` | 1,883 | 119,150 | `53AC9A0B241E19EFD70554269CB467B547F30B09DC787823DB9A221EF141C4A8` |
| `Implied_Sigma_Map_Compact.pine` | 1,548 | 109,267 | `7F74193D59CF289C5F19DF8E1E2F6D068DE4349B04224C58DC5A6B608273DB46` |
| `tests/fixtures/baseline-1.5.4/SPX_Implied_Sigma_Map.pine.fixture` | 1,883 | 119,150 | `53AC9A0B241E19EFD70554269CB467B547F30B09DC787823DB9A221EF141C4A8` |

The fixture is a mechanically copied, byte-identical test artifact. It is not a maintenance source, generated publication variant, or file to paste into TradingView.

## Repository state at capture

- Branch: `codex/public-release`
- HEAD: `2a83605fab79579164a306bb69704af54152ad01`
- Canonical version header: `1.5.4`
- Dashboard version constant: `1.5.4`
- Pine language version: v6
- Working tree: dirty and intentionally preserved; the current working-tree Pine source is authoritative.
- Canonical maintenance source: `SPX_Implied_Sigma_Map.pine`

## Frozen topology

| Contract | Baseline value |
|---|---:|
| Input calls | 131 |
| `request.security` calls | 2 |
| `lookahead_off` uses | 2 |
| `lookahead_on` uses | 0 |
| Public alert conditions | 10 |
| Persistent tables | 1 |
| Dashboard capacity | 2 columns × 60 rows |
| Allocated lines | 65 |
| Allocated labels | 65 |
| Allocated boxes | 9 |
| Declared maxima | 70 lines / 70 labels / 12 boxes |

The approved successor changes only the presentation contracts explicitly recorded in the specifications. Under `CU-A01`, its target allocation is 65 lines / 66 labels / 9 boxes; this does not alter the baseline above.

## Deterministic fixtures

Machine-readable cases live in `tests/fixtures/ui-overhaul-baseline.json` and include:

- direct symmetric ATM: 7745.06 Anchor, 0.9491% Call, 0.9376% Put;
- annualized ATM: 15% Call, 17% Put, 252 trading days;
- VIX1D: 7674.10 Anchor, 10.00 index value, 252-day conversion;
- VIX: 7674.10 Anchor, 15.13 index value, 365-day conversion;
- all ten public alert titles/messages/selectors/events in stable order;
- request, lookahead, object, table, input, and declared-limit topology.

Numeric tolerances remain at or below `1e-7` for IV/decimal conversions and `1e-4` points for sigma calculations.

## Newly observed local evidence

| Gate | Result | Observation |
|---|---|---|
| Strict UTF-8 / Pine v6 | PASS | Included in the dependency-free suite. |
| Variant synchronization | PASS | `scripts/Sync-PineVariants.ps1 -Check` reported synchronized. |
| Local regression/static suite | PASS | 23 passed, 0 failed. |
| Fixture byte identity | PASS | Canonical and frozen fixture share SHA-256 and byte count. |

These results are local evidence only.

## Historical TradingView evidence

`docs/validation/tradingview-2026-08-23.md` contains earlier exact-source compilation, chart, replay, live numeric, and server-side/in-platform alert observations for the 1.5.4 lineage. They remain historical evidence and are not reclassified as newly observed in this capture.

## Open evidence at capture

- Tick-chart runtime remained unavailable under the observed TradingView plan.
- Separate physical-device receipt of the recorded alert event was not independently observed.
- No new TradingView compilation or runtime check was performed for G0.
- TradingView cloud save/publication was not performed.
- Git commit, tag, release, and push were not performed.

## Stop condition

If the frozen fixture, its companion hash, or this manifest no longer agrees with the exact captured identity, implementation must stop and reconcile the baseline rather than updating the fixture to match a successor.
