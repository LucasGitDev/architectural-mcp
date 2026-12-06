# ADR 0002: MVP scope, safety policy, licensing and distribution

- Status: Accepted (decided by the project owner on 2026-12-06)
- Date: 2026-12-06
- Inputs: ADR 0001, `docs/research/mcp-sdk-choice.md` (TASK-7),
  `docs/research/layout-api-survey.md` (TASK-6)

Runtime facts that need SketchUp or LayOut are still unverified. They are tested in TASK-8,
and decisions that depend on those results go to ADR 0003. Nothing here assumes a TASK-8
result.

## Context

ADR 0001 chose a clean-room implementation. It did not settle the following:

- what the MVP delivers;
- which platforms and clients the MVP supports;
- the safety policy for destructive operations and for arbitrary Ruby;
- this project's license;
- how the MVP is distributed.

The project owner decided these in a structured review on 2026-12-06. This ADR records the
decisions.

Relevant facts:

- The LayOut Ruby API creates, opens, edits, saves and exports `.layout` files from SketchUp's
  Ruby. It does not drive the LayOut application window. Examples: `Layout::Document#save`,
  `#export` (LayOut 2020.1, `:page_range` from 2024.0), and `Layout::SketchUpModel` with
  `current_scene=`, `view=`, `scale=` (TASK-6 survey, sections 3.1 and 3.10).
- Some useful LayOut features are recent: `render_mode_override` and `output_entities`
  (2023.1), and `export` with `:page_range` (2024.0).
- Claude Code and Codex CLI both register local MCP servers over stdio (TASK-7, section 6).
  Both also let users pre-approve tools, so a client-side permission prompt is not guaranteed.
- `Document#save(path)` writes to the path given. Its behaviour when LayOut has the file open
  is unknown (TASK-8).

## Decisions

### 1. MVP deliverable

From an existing SketchUp model, the agent generates a **new** LayOut document and exports
it to PDF. The document contains:

- pages from a user-supplied template;
- viewports of the model's **existing scenes**, at a set scale;
- texts and a title block.

Out of MVP scope, planned for later:

- updating an existing LayOut document when the model changes (M5);
- creating plan, section and elevation scenes automatically (M3 increment, if feasible).

### 2. Platforms and clients

- Supported: SketchUp and LayOut **2025** on **Windows 11** only. The architecture must not
  hard-code this. Version and OS specifics are isolated so that support can grow later
  (M6).
- Officially supported MCP clients: **Claude Code** and **Codex CLI**, over stdio. Other MCP
  clients may work but are not tested or guaranteed.

### 3. Templates and conventions

- The user supplies the LayOut template, which includes the title block and the office
  conventions.
- The project ships one minimal metric A3 example template.
- Code does not encode any drawing standard (ABNT, ISO or other).

### 4. Safety policy

- **SketchUp edits:** every tool that changes the model runs inside one named operation
  (`start_operation`/`commit_operation`), so a single undo reverts it. Tools that delete
  entities require an explicit `confirm: true` argument.
- **SketchUp files:** the server never saves the `.skp` file. Saving is the user's action.
- **LayOut files:** tools write a new `.layout` file by default. Writing over an existing
  file requires an explicit `overwrite: true` argument.
- **Arbitrary Ruby (`eval_ruby`):**
  - Disabled by default. A user enables it only through local configuration.
  - When enabled, every call needs two confirmations: the MCP client's permission prompt and a
    modal `UI.messagebox` in SketchUp that shows the code. The modal cannot be disabled while
    `eval_ruby` is enabled.
  - Risks, documented for users: Ruby `eval` inside SketchUp has the process's full access,
    including files, shell and network. Client-side approval can be bypassed by allowlists or
    permission-bypass modes, which is why the SketchUp modal is mandatory. The modal blocks
    SketchUp until someone answers, so unattended use of `eval_ruby` is not supported.

### 5. Licensing

- This project is licensed under **MIT**.
- The upstream author is asked for a license only if a concrete need to reuse upstream code
  appears (see ADR 0001).

### 6. Distribution and naming

- MVP:
  - the SketchUp extension is installed manually as a `.rbz` through the Extension Manager;
  - the MCP server runs from a git clone with `uv run`.
- PyPI and Extension Warehouse publication are deferred to M6.
- Names:
  - display name `Architectural MCP`;
  - Python package `architectural_mcp`;
  - distribution and MCP server name `architectural-mcp`. On 2026-12-06 the name was free on
    PyPI (HTTP 404 from the PyPI JSON API).

### 7. Planning order

- M2 (core architecture) is planned now. Every M2 decision that depends on TASK-8 is marked
  OPEN.
- The Ruby side of the bridge is not implemented before the TASK-8 experiments run.
- TASK-8 starts with a reproducible Ruby script that generates the test fixture. The fixture is
  a simple model with walls, a door, a window and plan, section and elevation scenes.
- The experiment runbook is `docs/research/task-8-runtime-runbook.md`.
- Results go to the result document named by TASK-8 and to the task notes. Decisions that
  depend on the results go to ADR 0003.

### 7a. Amendment (2026-12-06): batched Windows validation

The project owner runs Windows 11 checks only when a large validation pack is ready, so that
each session on Windows is worth it. This replaces the ordering rule in section 7:

- Implementation, including the Ruby side of the bridge, proceeds from the official SketchUp
  and LayOut Ruby API docs. It does not wait for TASK-8.
- Every behaviour that only a run in SketchUp or LayOut can confirm is marked **UNVERIFIED**
  in code comments and docs, and is added to the pending validation pack. The pack includes
  the TASK-8 experiments.
- The upstream repository is not consulted again for verification (ADR 0001).
- Windows install, uninstall and reset steps must leave no files from a previous test version
  behind, because the owner reinstalls between iterations.
- ADR 0003 records the decisions that change after the pack is run.

## Consequences

- The M3 and M4 tool sets follow the MVP deliverable: scene listing and selection on the
  SketchUp side; document creation, viewports, text and PDF export on the LayOut side.
- The tool argument schemas must include `confirm` and `overwrite` where section 4 requires
  them. Tests must cover the refusal paths.
- The SketchUp extension needs a configuration mechanism for enabling `eval_ruby`. Where that
  configuration lives is decided in M2.
- A `LICENSE` file (MIT) is added to the repository root.
- A Windows 11 machine with SketchUp 2025 stays a hard requirement for runtime validation, and
  only the project owner has one today.
