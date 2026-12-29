# Repository Agent Instructions

## Source of Truth

Platform and session instructions govern agent actions. Within those boundaries,
current explicit user instructions define this task's scope and authorization.
This AGENTS.md supplies repository workflow rules; skill suggestions do not
override them or expand the task's authorization.

The current specification and accepted contract documents define intended behavior.
Current source and tests establish what is implemented and verified; a discrepancy
is evidence to investigate, not permission to treat an existing bug as the contract.
Current repository documentation and accepted decisions explain the contract;
Obsidian and other historical memory supply rationale and must be checked for drift.

Surface material conflicts. Pause only dependent work requiring an unresolved
contract decision, and continue independent authorized work. Preserve explicit
phase, semantic-change, and publication approval gates. Existing authorization
does not need to be requested again.

## Pine Source Workflow

- `SPX_Implied_Sigma_Map.pine` is the canonical maintenance source.
- `Implied_Sigma_Map_Commented.pine` and `Implied_Sigma_Map_Compact.pine` are generated variants. Do not edit them directly.
- After changing the canonical source, regenerate variants with `scripts\Sync-PineVariants.ps1` and perform the source verification described below on the final snapshot.
- Preserve fail-closed behavior for unsupported chart contexts, invalid inputs, unavailable or misaligned CBOE data, and unverified timing.
- Keep local static checks, TradingView compilation, chart/replay validation, cloud publication, and live-alert delivery as separate evidence gates. Never report one as proof of another.

## Persistent Project Memory

A portable, repository-local memory summary is maintained in [`MEMORY.md`](MEMORY.md)
so any AI agent (with or without external memory tools) can read the current
snapshot identity, accepted amendments, engineering lessons, and open gates.

In environments with Obsidian Codex Memory MCP, historical project knowledge is
also maintained under:

`Projects/SPX Implied Sigma Map/`

Before substantial work involving existing architecture, previously solved problems, important implementation constraints, or major design changes:

1. Read [`MEMORY.md`](MEMORY.md) first.
2. If `obsidian_semantic` is available, search it using hybrid retrieval for additional historical rationale.
3. Retrieve only the most relevant project results first.
4. Treat historical notes as context, not as current implementation authority.
5. If `MEMORY.md` or Obsidian conflicts with current code, tests, or specifications (`SPEC-*.md`), follow the repository source/specs and flag the memory entry for reconciliation.

The application and its validation scripts must not depend on Obsidian, MCP, embeddings, or machine-specific vault paths.

If Obsidian retrieval is unavailable, continue authorized work using [`MEMORY.md`](MEMORY.md)
and current repository evidence. Ask only if missing historical context materially
blocks the decision; do not invent an accepted decision.

## Persistent Memory Update Policy

Update Obsidian project memory only when durable knowledge changes.

Write to `DECISIONS.md` when:

- an important architectural decision is accepted;
- a previous decision is superseded;
- a meaningful alternative is rejected.

Write to `LESSONS.md` when:

- a reusable engineering lesson is discovered;
- a significant bug reveals an important implementation constraint.

Update `CURRENT_STATE.md` when:

- the project phase changes;
- a major capability is completed;
- the current focus changes materially;
- significant known issues or evidence gates change.

Keep `OPEN_QUESTIONS.md` for unresolved architectural or release questions, not routine TODO items. Do not persist temporary debugging output, minor implementation details, speculative claims, secrets, credentials, generated code dumps, or transient command output.

## Validation

For canonical-source, generated-variant, export, or static-test changes, run:

1. `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Sync-PineVariants.ps1 -Check`
2. `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1`

Run these checks once on the final affected snapshot; repeat after relevant
changes or failures. Documentation-only edits need relevant link/content and diff
checks unless an explicit phase/release contract requires more. Preserve all
explicit acceptance gates and distinguish unavailable checks from passing ones.
Review the task diff and preserve unrelated user changes. Report TradingView and
publication evidence only when observed for the exact source under discussion.

## Imported skills

Use only skills whose task and environment match the request. TypeScript/Node
setup skills do not justify adding a JavaScript toolchain to this Pine repository.
Writing and teaching workshops are optional workflows, not engineering startup
steps. Reuse the project's existing documentation and decision locations rather
than scaffolding another glossary, tracker, or memory system for a routine task.
