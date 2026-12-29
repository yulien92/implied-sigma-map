# CLAUDE.md

Read and follow [AGENTS.md](AGENTS.md) for all repository workflow, source-of-truth, Pine editing, validation, and evidence-gate rules.

For portable project state, accepted decisions (`CU-A01`, `DP-A01`, `CC-A02`–`CC-A05`), engineering lessons, and open gates without requiring Obsidian MCP, read [MEMORY.md](MEMORY.md).

## Essential Commands (Windows PowerShell)

```powershell
# Regenerate Commented and Compact variants after editing SPX_Implied_Sigma_Map.pine
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1

# Verify variant synchronization (non-mutating)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1 -Check

# Run the full local regression and static-contract suite
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
```

## Non-Negotiable Rules

- Edit only `SPX_Implied_Sigma_Map.pine` — never hand-edit `Implied_Sigma_Map_Commented.pine` or `Implied_Sigma_Map_Compact.pine`.
- Never claim local static checks prove TradingView Pine compilation, visual rendering, replay, live timing, or alert delivery.
- Do not promote `2.0.0-rc.x` to final `2.0.0`, publish to TradingView, mutate live alerts, or push to `main` without explicit user approval.
