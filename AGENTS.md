# AGENTS.md

Canonical instruction file for AI agents working in this repository.
`CLAUDE.md` imports this file and adds the Backlog.md guideline block.

## Project purpose

Architectural MCP is an MCP server that lets AI agents drive SketchUp and LayOut
to produce architectural documentation.

- Python MCP server (planned under `src/`).
- Ruby SketchUp extension (directory to be decided by an ADR).
- Derived from the upstream project `../sketchup-mcp`, which is a read-only reference.

## Repository layout

- `AGENTS.md`, `CLAUDE.md`: agent instructions. `CLAUDE.md` is a pointer plus the Backlog.md block.
- `backlog/`: task data managed by the `backlog` CLI. It has its own nested git repository.
- `docs/` (planned): `docs/research/` for research notes, `docs/development.md` for the developer guide.
- `.devcontainer/` (planned): Docker devcontainer definition.
- `src/` (planned): Python MCP server source.
- `extension/`: SketchUp extension (`.rbz` root): loader `architectural_mcp.rb` and the
  `architectural_mcp/` folder. See `docs/development.md`.

Items marked "planned" may not exist yet. Check before assuming they do.

## Backlog.md workflow

Backlog.md workflow: see the guideline block in CLAUDE.md.

Additional rule: do not mark a task Done without evidence for each acceptance criterion.

## Execution environment

- All code execution happens inside the Docker devcontainer. Do not install project tooling on the host.
- SketchUp and LayOut cannot run inside the container. Runtime experiments with them
  require a human operator on Windows 11.

## Windows validation packs

- Development happens on macOS inside the devcontainer. SketchUp and LayOut run on a separate
  Windows 11 PC operated by a non-developer, assisted by a Claude Code agent on that PC.
- A validation pack (`docs/research/validation-pack-N.md`) is written only when something needs
  Windows. It is the one exception to the English-only rule: write it in Brazilian Portuguese.
- Split every step by actor: what the Windows agent runs in the terminal and records, and what
  the operator does by hand in SketchUp or LayOut. The operator never has to interpret technical
  output; the agent collects it.
- Each pack starts with a brief for the Windows agent: its role, what it may run, and what it
  must not do (no backlog commands, no edits to the repository, never print the bridge token).

## Upstream is read-only

- Never modify `../sketchup-mcp`. Read it only as reference.
- Do not write to the parent workspace `arqui-urb/`. Keep all changes inside this repository.

## Language

- English only in code, docs, tasks, commit messages, and any other file in this repository.

## Commits

- Use Conventional Commits.
- Keep commits atomic: one logical change per commit.
- Never add `Co-Authored-By` trailers or any AI co-author or attribution line.

## Safety principles

- No destructive SketchUp or LayOut operation without explicit user confirmation.
- No arbitrary Ruby evaluation unless the user explicitly opts in.
- Prefer operations on copies of the model, or operations that are undoable.
- Never commit secrets, credentials, or tokens to the repository.
- Never create, modify, or delete files outside this repository.
