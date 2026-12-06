# ADR 0001: How to reuse the upstream sketchup-mcp project

- Status: Accepted (approved by the project owner on 2026-12-06)
- Date: 2026-12-06
- Task: TASK-9
- Inputs: `docs/research/upstream-audit.md` (TASK-5), `docs/research/mcp-sdk-choice.md` (TASK-7),
  `docs/research/layout-api-survey.md` (TASK-6)

All upstream `file:line` references below come from the upstream audit (TASK-5). The upstream
repository (`../sketchup-mcp`) is not mounted in the current devcontainer, so they were not
re-checked against the source for this ADR. The project owner accepted the audit as a historical
reference: no upstream code is reused, so the references justify the decision and are not a
basis for code.

## Context

Architectural MCP must let AI agents drive SketchUp **and LayOut** to produce architectural
documentation. The upstream project `sketchup-mcp` (github.com/mhyrr/sketchup-mcp) is the
starting point. It is a Python MCP server (`src/sketchup_mcp/server.py`) that talks over a
loopback TCP socket to a Ruby extension inside SketchUp (`su_mcp/su_mcp/main.rb`).

Facts from the audit and the SDK spike that drive this decision:

1. **License is unclear.** No `LICENSE`, `COPYING` or `NOTICE` file and no license text exist.
   MIT appears only as metadata (`README.md:104-106`, `pyproject.toml:7`,
   `su_mcp/extension.json:4-6`). No copyright holder is named: `pyproject.toml:8-10` has
   placeholder authors, the extension says `creator: "MCP Team"` (`su_mcp/su_mcp.rb:10`).
   Until the author grants a license with text, copying the code is a legal risk
   (audit section 10, ASSUMPTION 14).
2. **The Python side breaks on a fresh install.** Upstream imports
   `from mcp.server.fastmcp import FastMCP` (`src/sketchup_mcp/server.py:1`) and depends on
   `mcp[cli]>=1.3.0` with no upper bound (`pyproject.toml:16-18`). The current `mcp` release is
   2.3.0, and the v2 migration guide says that import raises `ModuleNotFoundError`
   (mcp-sdk-choice.md section 2).
3. **Safety conflicts with this project's rules.** `eval_ruby` passes client code to plain
   `eval` (`su_mcp/su_mcp/main.rb:1831`, `:1835`) over a socket with no authentication
   (`main.rb:44-59`). AGENTS.md forbids arbitrary Ruby evaluation unless the user opts in.
4. **Bridge robustness issues.**
   - A blocking `client.gets` with no timeout runs inside the UI timer (`main.rb:49`, `:59`).
   - Python re-sends non-idempotent requests on timeout (`server.py:149`, `:169-182`).
   - Python keeps a persistent socket, but Ruby closes it after one reply
     (`server.py:27-36`, `main.rb:112`).
   - Results are lost for `get_selection` and `export_scene` (`main.rb:256`, `:259`, `:589`,
     `:685-689`).
   - Request IDs are parsed with a numeric-only regex (`main.rb:70`).
5. **Tool scope does not match.** The tools are primitive shapes, transforms, materials, export
   and woodworking joinery (`create_mortise_tenon`, `create_dovetail`, `create_finger_joint`;
   audit section 5). Chamfer and fillet are not real geometry operations
   (`main.rb:1012`, `:1032-1033`, `:1147-1180`). Nothing covers LayOut, which is half of this
   project's purpose.
6. **Packaging drift.**
   - Six different version strings exist (audit section 11).
   - Two competing extension loaders register the same name (`su_mcp.rb:6-13`,
     `su_mcp/su_mcp.rb:6-12`).
   - The repository has no automated tests (audit section 8).
7. **What is worth keeping is a design, not code.**
   - The architecture is MCP over stdio to a Python server, then a loopback TCP bridge with
     newline-delimited JSON to a Ruby extension that polls with `UI.start_timer`
     (`main.rb:44`, `:49`; `server.py:146`, `:222`).
   - This shape is simple and fits the stdio recommendation from TASK-7.
   - Its runtime assumptions (timer thread, socket behaviour on Windows) are unverified and are
     scheduled for TASK-8.

## Options

### A. Reuse server and extension as-is (fork)

Fork upstream and add LayOut tools on top.

- Pro: the fastest path to a working SketchUp demo.
- Con: it ships code under an unclear license (fact 1).
- Con: it needs an immediate SDK migration (fact 2).
- Con: it inherits `eval_ruby` without authentication (fact 3) and the bridge bugs (fact 4).
- Con: it carries woodworking tools that are out of scope (fact 5) and the packaging drift
  (fact 6).
- Con: "as-is" is not achievable, because the Python import already fails on a fresh install.

### B. Refactor a shared core out of upstream code

Extract the connection layer and dispatch from upstream into a shared core, then build SketchUp
and LayOut modules on it.

- Pro: keeps the parts of upstream that work.
- Con: the result is still a derived work of upstream code, so the license risk (fact 1) remains.
- Con: the parts worth keeping are exactly the ones that need rewriting: the blocking read, the
  retry logic, socket reuse, ID parsing and result shaping (fact 4). The refactor would touch
  most of the reused code anyway.

### C. Separate modules over a shared comms layer, written fresh (clean-room)

Write new code with:

- a shared comms layer (Python client and Ruby server for the loopback bridge);
- separate SketchUp and LayOut tool modules on top of it;
- the official `mcp` SDK, as recommended in TASK-7.

Upstream is used only as a **design reference**: architecture, protocol shape and lessons
learned. No code is copied.

- Pro: no license dependency on upstream.
- Pro: SDK v2 from day one.
- Pro: safety rules (no `eval` by default, authenticated bridge, timeouts, no blind retries)
  are built in, not retrofitted.
- Pro: LayOut becomes a first-class module.
- Con: more initial work.
- Con: the few upstream pieces that work (for example primitive creation, `main.rb:294-488`)
  must be rewritten. Most of them are outside this project's scope anyway.

## Decision

**Option C**: a clean-room implementation with separate SketchUp and LayOut modules over a
shared comms layer. Upstream stays a read-only design reference.

Rationale: option A is blocked by the license and the broken SDK import. Option B keeps the
license risk and rewrites most of what it keeps. Option C costs more up front, but it is the only
option that has no legal dependency on upstream. It is also the only one that complies with the
AGENTS.md safety principles by construction.

## Consequences

- **No upstream code is copied** into this repository. Design ideas may be reused, and each one
  is attributed in docs as "design reference: sketchup-mcp". The upstream author is asked for a
  license only if a concrete need to reuse upstream code appears; any such reuse needs a new ADR.
- **The MCP layer** uses the official `mcp` Python SDK, line 2.x, over stdio
  (mcp-sdk-choice.md section 9). The v1 fallback stays available if TASK-8 finds client
  incompatibilities.
- **The bridge design carries over** loopback TCP and newline-delimited JSON, but fixes the
  audited issues:
  - an authentication token;
  - read timeouts, with no blocking read on the UI thread;
  - correlation IDs of any JSON type;
  - no automatic retry of non-idempotent commands;
  - structured results instead of `"Success"`.

  The exact design belongs to M2. Whether `UI.start_timer` polling is viable must be confirmed
  in TASK-8.
- **Arbitrary Ruby evaluation** is not part of the default tool set. If it is ever added, it is
  opt-in and requires explicit user configuration (AGENTS.md safety principles).
- **Scope:** M2 (TASK-10) plans the comms layer and the module boundaries. M3 (TASK-11) covers
  SketchUp tools and M4 (TASK-12) covers LayOut tools, as separate modules.
- **The location of the Ruby extension directory** stays open. It is decided in the M2 plan,
  not here.
- **Risk:** the clean-room benefit depends on discipline. Contributors must not paste upstream
  code. CONTRIBUTING.md should state this when M2 starts.
