# Project Memory — SPX Implied Sigma Map

Portable, repository-local project memory for AI agents and human contributors.
This file mirrors the durable project state without requiring Obsidian, MCP, embeddings, or machine-specific vault paths.

> **Authority rule:** Specifications (`SPEC-*.md`), `SPX_Implied_Sigma_Map.pine`, and `tests/` are the current source of truth. This file summarizes durable context, accepted decisions, engineering lessons, and open gates; verify against code/tests whenever there is any drift.

---

## 1. Current State

- **Last updated:** 2026-12-29
- **Active branch:** `optimize_pinescript_indicator` (unpublished release-candidate worktree; `origin/main` remains on the baseline release lineage)
- **Current canonical version:** `2.0.0-rc.5` (record ID `SRC-RC5-T14`)
- **Language convention:** TradingView-facing Pine labels, tooltips, specs, docs, and tests are in **English**.

### Exact Source Snapshot (`SRC-RC5-T14`)

| File | Bytes | Lines | SHA-256 |
|---|---:|---:|---|
| `SPX_Implied_Sigma_Map.pine` (canonical) | 297,214 | 3,941 | `A4CE952CD5C3ACA77D663511DE8791C4DC491E68CB7390B5B72F3599CB7B3DBE` |
| `Implied_Sigma_Map_Commented.pine` (generated) | 297,214 | 3,941 | `A4CE952CD5C3ACA77D663511DE8791C4DC491E68CB7B3DBE` |
| `Implied_Sigma_Map_Compact.pine` (generated) | 285,883 | 3,455 | `2895CB26EB2CAB5741B83711E64815FB4AC9F62627D50AE443E88078A9DA83AC` |

### Budgets & Surface (`2.0.0-rc.5`)

- **Input calls:** `110` (`86` semantic rendered rows; `01 · Quick Setup` = `10` rows; ≥34% reduction vs `1.5.4`'s 131 calls)
- **Diagnostic catalog:** `34` stable `DIAG_*` codes
- **Requests:** `2` `request.security()` calls (`lookahead = barmerge.lookahead_off`, conditionally gated under `CC-A04`)
- **Alerts:** `10` frozen `alertcondition()` definitions
- **Persistent drawings:** `1` table (`3 × 60`), `65` lines / `70` max, `66` labels / `70` max (includes 1 status badge under `CU-A01`), `9` boxes / `12` max
- **Zero** `extend.right` usages; **zero** untyped `na` declarations

### Evidence Gate Status

| Gate | Status | Notes |
|---|---|---|
| `G0` Baseline capture (`SRC-B154`) | `PASS` | Frozen `1.5.4` fixture and manifest immutable |
| `G1` Local integrity & static contracts (`SRC-RC5-T14`) | `PASS` | `74 passed, 0 failed`; variants synchronized; `0` duplicate top-level decls |
| `G2` Deterministic behavioral equivalence (`SRC-RC5-T14`) | `BLOCKED` | Local goldens/fixtures pass; paired TradingView `R-PAIR` pending |
| `G3` Exact-source Pine compilation (`SRC-RC5-T14`) | `BLOCKED` | Not yet compiled in TradingView Pine Editor |
| `G4`–`G8` Inputs, Visual QA, Replay, Live, Alerts | `BLOCKED` | Pending TradingView runtime verification |
| `G9`–`G11` Cloud staging, Public update, Git release | `NOT RUN` | Require explicit promotion/publication approval |

---

## 2. Accepted Decisions & Amendments

| ID | Version | Summary | Primary Reference |
|---|---|---|---|
| `CU-A01` | `2.0.0-rc.1` | Allocated 66th persistent label exclusively for the single adaptive on-chart status badge (still within `max_labels_count = 70`). | [SPEC-compatibility-contract.md](SPEC-compatibility-contract.md) |
| `DP-A01` | `2.0.0-rc.1` | Shared `Sigma Level Preset` and `Custom Major` toggles remain editable whenever any ATM, VIX1D, or VIX map is enabled. | [SPEC-input-experience.md](SPEC-input-experience.md) |
| `CC-A02` | `2.0.0-rc.2` | Normalized cross-horizon relative-volatility comparisons (`ATM / VIX` ratio & spread, `VIX1D / VIX` ratio) onto a homogeneous `sqrt(252)` business-day basis while preserving `sqrt(365)` for VIX price levels and movement context. Eliminated the `sqrt(365/252) ≈ 1.2035×` false `VOL PREMIUM` bias. | [SPEC-compatibility-contract.md](SPEC-compatibility-contract.md) |
| `CC-A03` | `2.0.0-rc.3` | Added symmetric `ATM Straddle Mid (pts)` (`1σ = Straddle × sqrt(π/2)`) inline with `ATM IV Input Method`, and `Expiration Preset` (`Custom`, `0DTE`, `1DTE` weekday-skipping) inline with `Option Expiration`. Kept Quick Setup at 10 rows. | [SPEC-input-experience.md](SPEC-input-experience.md) |
| `CC-A04` | `2.0.0-rc.4` | Behavior-preserving engine optimizations: conditionally gated both `request.security()` calls on active consumers (`needVixRequest`, `needVix1dRequest`) under Pine v6 dynamic requests; cached `configuredFinalTimestamp` daily inside `f_cboe_source_payload` and `automaticRthEndTimestamp` per `automaticSessionDateKey`; moved constant parses to one-time `var` init; gated `f_format_date_key` on `barstate.islast`. | [SPEC-compatibility-contract.md](SPEC-compatibility-contract.md) |
| `CC-A05` | `2.0.0-rc.5` | Added optional `Sigma Projection Model` (`Linear` default matching `1.5.4` bit-for-bit, or `Log-Normal (exp)` via `Anchor × exp(±σ × m)` with log-return `currentSigmaPosition = ln(close / Anchor) / σ`) plus two non-blocking diagnostics: `ANCHOR_CAPTURE_DRIFT` (`WARNING`, default `0.75%`) and `INTRADAY_RTH_ALIGNMENT` (`INFO`, `0DTE` remaining RTH `√(t/T)`). | [SPEC-validation-status.md](SPEC-validation-status.md) |

### Release Lineage (Local Worktree)

- `1.5.4` (`SRC-B154`): Frozen baseline fixture (`131` inputs, `1,883` lines).
- `2.0.0-rc.1`: 10-group UI/UX overhaul, Compact/Standard/Advanced/Custom 3×60 dashboard, 8-lane label placement, status badge, runtime/dirty-check optimizations.
- `2.0.0-rc.2`: `CC-A02` homogeneous 252-day VIX comparison basis + dead-code cleanup.
- `2.0.0-rc.3`: `CC-A03` `ATM Straddle Mid (pts)` + `0DTE`/`1DTE` weekday expiration presets (`108` inputs, `84` rows).
- `2.0.0-rc.4`: `CC-A04` conditional CBOE `request.security()` gating + daily/RTH/var caching.
- `2.0.0-rc.5`: `CC-A05` `Linear`/`Log-Normal (exp)` projection + `ANCHOR_CAPTURE_DRIFT` + `INTRADAY_RTH_ALIGNMENT` (`110` inputs, `86` rows, `34` catalog codes).

---

## 3. Reusable Engineering Lessons

1. **Pine v6 conditional `request.security()`:** `dynamic_requests` is enabled by default in `indicator(...)`. Tuple reassignment `[a, b] := func()` is **not** valid in Pine v6; bind `[reqA, reqB] = request.security(...)` locally inside `if` and assign `a := reqA`, `b := reqB` individually.
2. **Mixed CRLF/LF line endings:** Legacy `1.5.4` sections in `SPX_Implied_Sigma_Map.pine` use CRLF while newer `2.0.0` blocks use LF. Keep targeted edits within uniform line-ending spans, and always re-run `scripts\Sync-PineVariants.ps1`.
3. **Strict static test contracts:** `tests/Test-IntegratedAcceptance.ps1` normalizes approved amendment blocks against `tests/fixtures/baseline-1.5.4/SPX_Implied_Sigma_Map.pine.fixture` and asserts exact equality. When adding an approved contract amendment, update both the specification (`SPEC-*.md`) and the explicit allowlist/normalization block in `Test-IntegratedAcceptance.ps1`.
4. **Regexes in `tests/Run-Tests.ps1`:**
   - `^bool cboeFinalTimeAligned =` expects no `var` prefix.
   - `Get-ExecutablePine` strips leading indentation, so indentation-sensitive regexes must match `$canonical` directly.
   - `tests/fixtures/ui-overhaul-baseline.json` caps `successor.inputCalls` (currently `110`).
5. **Typed `na` & zero-duplicate discipline:** Every `na` variable declaration must be explicitly typed (e.g., `float x = na`). Always check for duplicate top-level declarations before finishing.
6. **Evidence separation:** Never report local PowerShell contract tests as proof of TradingView Pine compilation, chart rendering, replay, live timing, or alert delivery.
7. **Git worktree in sandboxed tools:** On Windows, a git worktree's `.git` file points outside the worktree directory; sandboxed git commands fail until run outside the sandbox. Local PowerShell sync and test scripts do not require git.

---

## 4. Open Questions & Next Steps

1. **TradingView exact-source compilation (`G3`):** Paste `SPX_Implied_Sigma_Map.pine` (`SRC-RC5-T14`, `3,941` lines) into a clean Pine Editor buffer, verify zero compiler errors/warnings, and profile runtime with Pine Profiler.
2. **Visual & behavioral QA (`G2`, `G4`–`G7`):** Validate dark/light themes, `ATM Straddle Mid (pts)`, `0DTE`/`1DTE` weekday presets, `Linear` vs `Log-Normal (exp)` levels, `ANCHOR_CAPTURE_DRIFT`, `INTRADAY_RTH_ALIGNMENT`, and conditional CBOE requests (ATM-only vs VIX/VIX1D enabled).
3. **Alert inventory (`G8`):** Perform read-only inventory of any existing live TradingView alerts before proposing replacement; do not mutate live alerts without explicit user confirmation.
4. **Promotion & merge gate (`G9`–`G11`):** Keep `2.0.0-rc.5` unpublished on a feature/RC branch until TradingView runtime evidence is recorded and the user explicitly authorizes merging to `main`, promoting to `2.0.0`, or publishing.
5. **Obsidian reconciliation:** When an agent has access to `obsidian_semantic` (`Projects/SPX Implied Sigma Map/`), reconcile `CURRENT_STATE.md`, `DECISIONS.md`, and `LESSONS.md` with this file and `docs/validation/ui-overhaul-2.0.0.md`.
