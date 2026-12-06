# MCP SDK and transport choice (TASK-7)

## 1. Purpose and scope

Task: TASK-7. Scope: compare Python MCP SDK options and MCP transports for an MCP server that runs on Windows 11 next to SketchUp, is launched by Claude Code or Codex CLI, and talks to a Ruby extension over a non-MCP local socket.

**Date of research:** 2026-12-06. All URLs were accessed on 2026-12-06 unless noted. Numbered references like `[7]` point to the Sources list in section 10.

**Method.** Pages were read through a summarizing web fetch, not as raw HTML. The orchestrator then re-checked the Claude Code snippets, Codex snippets and the SDK migration guide against the raw sources (`code.claude.com/docs/en/mcp.md`, the Codex page HTML, `docs/migration.md`) on 2026-12-06; all quoted snippets matched verbatim, and one misattributed quote was corrected (section 3). Quotes below are as returned by that fetch. Where a summary was incomplete, the entry says so. Package versions come from `pip index versions` (run locally, nothing installed) and from the PyPI pages. Nothing was installed and no code was run.

**Legend.** `FACT (source)` = stated in a fetched official source. `ASSUMPTION` = not verified in any source, or inferred. `OPEN` = needs verification (see section 8).

---

## 2. Upstream baseline (per upstream audit)

The upstream repo (`../sketchup-mcp`) is not available in this workspace. The facts below are taken from `docs/research/upstream-audit.md` and are cited as "per upstream audit".

- SDK: `from mcp.server.fastmcp import FastMCP, Context` (per upstream audit, `src/sketchup_mcp/server.py:1`). Server object built at `server.py:252-256`. Tools use `@mcp.tool()` (`server.py:259-260`).
- Entry point: `def main(): mcp.run()` (`server.py:579-580`). The transport is not passed explicitly. Stdio is assumed because the README uses `uvx` client configs (`README.md:49-56`), but this is an assumption (per upstream audit, section 2, item 5).
- Dependency: `mcp[cli]>=1.3.0` (`pyproject.toml:16-18`), `requires-python >=3.10` (`pyproject.toml:6`). `requirements.txt:1-3` adds `websockets` and `aiohttp`, which are not imported (per upstream audit, section 7).
- Ruby bridge: the Python server talks to the Ruby extension over TCP `127.0.0.1:9876` with newline-delimited JSON (`server.py:222`, `main.rb:44`). This is **not** an MCP transport. It is context only and is excluded from the comparison below.

**Finding that affects this decision.** The `>=1.3.0` specifier has no upper bound. The official SDK now publishes a 2.x line, and the v1-to-v2 migration guide states that importing `mcp.server.fastmcp` raises `ModuleNotFoundError` in v2 [8]. A fresh install of the upstream dependency today would resolve to 2.x (`pip index versions mcp` lists 2.3.0 as the newest version, section 4). Under that resolution the upstream import at `server.py:1` would fail. Whether the upstream project was ever installed against 2.x was not checked.

---

## 3. MCP spec summary

Spec revision: the `latest` pages on modelcontextprotocol.io currently document revision **2026-07-28** [1][2][3][4]. Earlier revisions named in the pages are 2025-11-25, 2025-03-26, 2024-11-05 [3].

**Transports** [1]

- FACT [1]: The spec defines two standard transports: stdio and Streamable HTTP. Custom transports are allowed.
- FACT [2] (stdio):
  - The client launches the server as a subprocess. The server reads JSON-RPC from `stdin` and writes to `stdout`.
  - Messages are newline-delimited and **MUST NOT** contain embedded newlines.
  - The server **MAY** write UTF-8 to `stderr` for logging. The client **SHOULD NOT** treat `stderr` output as an error signal.
  - The server **MUST NOT** write anything to `stdout` that is not a valid MCP message.
  - Shutdown: the client closes the server's stdin, waits, then force-terminates. On Windows the spec says clients can use `TerminateProcess` or Job Objects [2].
- FACT [3] (Streamable HTTP, rev 2026-07-28):
  - One HTTP endpoint (the "MCP endpoint") that accepts POST. Each JSON-RPC message is its own POST.
  - The server answers with `application/json` or a request-scoped `text/event-stream`.
  - Servers **MUST** validate the `Origin` header (DNS-rebinding protection). Locally, servers **SHOULD** bind to `127.0.0.1`, not `0.0.0.0`. Servers **SHOULD** implement authentication.
  - The 2026-07-28 revision removes the GET stream endpoint and protocol-level sessions (`Mcp-Session-Id`). Earlier revisions (2025-03-26 to 2025-11-25) had both [3].
- FACT [3] (deprecated transport): the HTTP+SSE transport from revision 2024-11-05 "has been deprecated since protocol version `2025-03-26`". New implementations **SHOULD NOT** adopt it [3].

**Tools** [4]

- FACT [4]: Tool definitions have `name`, optional `title`, `description`, `icons`, `inputSchema`, optional `outputSchema`, optional `annotations`.
- FACT [4]: `inputSchema` is a JSON Schema object (must not be `null`). Default dialect is 2020-12. For no-argument tools the spec recommends `{ "type": "object", "additionalProperties": false }`.
- FACT [4]: `outputSchema` is optional. If present, servers **MUST** return conforming structured results and clients **SHOULD** validate them.
- FACT [4]: Structured results go in `structuredContent`. For backwards compatibility, a tool returning structured content **SHOULD** also return the serialized JSON in a `TextContent` block.
- FACT [4]: Tool execution errors are reported with `isError: true` in the result. Protocol errors (unknown tool, malformed request) are JSON-RPC errors [4].
- FACT [4]: "For trust & safety and security, there **SHOULD** always be a human in the loop with the ability to deny tool invocations." Relevant here because `eval_ruby`-style tools exist upstream (per upstream audit, section 11).
- FACT [4]: Tool names should be 1-128 characters from `A-Z a-z 0-9 _ - .`, unique within a server.

**Compatibility with clients (Claude Code)**

- FACT [15] ("MCP client runtimes" section): Claude Code has two MCP client runtimes. The v1 runtime is built on MCP TypeScript SDK 1.x; the v2 runtime is on MCP TypeScript SDK 2.0, "which adds MCP protocol revision 2026-07-28". On v2, Claude Code "asks HTTP, stdio, and claude.ai connector servers whether they support the newer revision and uses it with those that do"; it "connects to every other server as v1 does". The runtime can be forced with `MCP_SDK_GENERATION=v1|v2`, and negotiation with `MCP_PROTOCOL_NEGOTIATION=auto|legacy`; with it unset, Claude Code "can skip asking a stdio server for 7 days".
- Correction (orchestrator review): an earlier draft cited "the earlier protocol revisions, 2025-11-25 and older ... Requires Claude Code v2.1.287 or later" as general revision support. In the source that sentence is about which elicitation modes Claude Code declares, not about protocol support.

---

## 4. Options

Versions were checked on **2026-12-06** with `pip index versions` (local, no install) and the PyPI pages [10][11].

| Option | Package | Latest on 2026-12-06 | Notes |
|---|---|---|---|
| A. Official Python SDK, high-level API | `mcp` on PyPI [10][5] | 2.3.0 (PyPI release page dated 2026-10-02 [10]). Latest 1.x: 1.30.0 (`pip index`). | Two lines. v2 uses `from mcp.server import MCPServer`; v1 used `from mcp.server.fastmcp import FastMCP` [5][7][8]. |
| A'. Official Python SDK, low-level API | `mcp.server.Server` (v2 and v1) | same package | Lower-level request handlers, no decorator-generated schemas. Not evaluated in depth. |
| B. Standalone FastMCP | `fastmcp` on PyPI [11][12] | 4.2.7 (PyPI, dated 2026-12-04 [11]). Latest 2.x: 2.14.7 (`pip index`). | Separate project (Apache-2.0 [11][12]). Its own major versions (2.x, 3.x, 4.x) are documented [12][14]. |

**Option A (official SDK).** Maintained by the MCP project, MIT licence [5][10]. Its README lists stdio, Streamable HTTP and SSE as supported transports [5][9]. It is the SDK upstream already uses, in its v1 form [7].

**Option B (standalone FastMCP).** Adds a higher-level framework on top of the protocol. It derives schemas from type hints and Pydantic [13] and defaults to stdio [14]. Its docs say they "reflect FastMCP's `main` branch, so it may describe features that have not reached a stable release" [17].

---

## 5. Comparison table

Source markers refer to section 10. "Not checked" means the cell was not researched.

| Criterion | A. Official `mcp` SDK (v2 `MCPServer`) | A (v1 `FastMCP`, upstream's form) | B. Standalone `fastmcp` 4.x | Notes |
|---|---|---|---|---|
| Transport support | stdio, Streamable HTTP, SSE [5][9] | stdio, Streamable HTTP per `mcp.run(transport="streamable-http")` example [7] | stdio default, `transport="http"` [14] | Spec transports are stdio and Streamable HTTP [1]. SSE is deprecated [3]. |
| Default transport of `run()` | Not stated in fetched pages [5][9] | Not stated in fetched pages [7] (`ASSUMPTION` stdio, per upstream audit) | stdio [14] | `OPEN`, see section 8. |
| Schema derivation | Not checked in detail for v2 (`ASSUMPTION` same model as v1: type hints to JSON Schema) | Not checked in detail for v1 | From type hints and signature; Pydantic types supported [13] | Protocol requirement is a JSON Schema `inputSchema` [4]. |
| Validation of inputs | Not checked for v2 | Not checked for v1 | Pydantic coercion by default; strict mode is opt-in [13] | Spec: servers **MUST** validate all tool inputs [4]. |
| Structured output (`outputSchema`) | Spec defines it [4]; SDK support not checked | Not checked | Return annotations generate output schemas; primitives need an output schema for structured content [13] | Spec: `outputSchema` optional [4]. |
| Windows 11 considerations | Spec: stdio stop behaviour on Windows [2]; no SDK-specific Windows note found | Same | "Not stated" on the pages read [14] | See section 7. |
| Claude Code registration (stdio) | `claude mcp add ... -- <command>` and `.mcp.json` with `type: "stdio"` (section 6) [15] | same | same | Protocol-level, not SDK-specific. |
| Codex registration (stdio) | `[mcp_servers.<name>]` with `command`, `args`, `env` (section 6) [16] | same | same | Protocol-level, not SDK-specific. |
| Codex streamable HTTP | Supported per Codex docs: `url`, `bearer_token_env_var` [16] | same | same | Relevant only if HTTP is chosen. |
| Claude Code streamable HTTP | Supported: `claude mcp add --transport http` [15] | same | same | HTTP is "the recommended option for connecting to remote MCP servers" [15]. |
| Maintenance / ownership | Official MCP project, MIT [5][10] | Same; v1.x is maintenance-only, "continues to receive critical bug fixes and security patches" [7] | Third-party project (Apache-2.0) [11][12] | |
| Migration risk | v1-to-v2 is breaking: `mcp.server.fastmcp` raises `ModuleNotFoundError`; `FastMCP` renamed `MCPServer` [8] | n/a | Own major-version churn: 2.x to 4.x [11][12] | Upstream's `>=1.3.0` specifier would pull v2 [10][8]. |
| License | MIT [5][10] | MIT [5] | Apache-2.0 [11][12] | |
| Latest version (2026-12-06) | 2.3.0 [10] (PyPI, dated 2026-10-02); latest 1.x 1.30.0 [7][pip] | 1.30.0 (1.x line) | 4.2.7 [11] | Version numbers are as checked on the date above. |
| Python requirement | PyPI metadata `>=3.10` [10]; SDK README says "Python 3.11+" [5][9] | Same | `>=3.11` [11] | Sources conflict for the SDK; `OPEN`. |

---

## 6. Client registration

### 6.1 Claude Code

**CLI form** (verbatim from the official page) [15]:

```bash
# Basic syntax
claude mcp add [options] <name> -- <command> [args...]

# Real example: Add Airtable server
claude mcp add --env AIRTABLE_API_KEY=YOUR_KEY --transport stdio airtable \
  -- npx -y airtable-mcp-server
```

The page explains that "the `--` (double dash) separates Claude's own options, such as `--transport`, `--env`, and `--scope`, from the command and arguments that run the server" [15]. Scope is set with `-s` or `--scope` [15]. Local is the default scope; project scope is stored in `.mcp.json` at the project root [15].

**JSON form** (verbatim from the official page [15], the `add-json` command):

```bash
# Example: Adding a stdio server with JSON configuration
claude mcp add-json local-weather '{"type":"stdio","command":"/path/to/weather-cli","args":["--api-key","abc123"],"env":{"CACHE_DIR":"/tmp"}}'
```

**Project-scope `.mcp.json`:** the official page does not show a project-scope `.mcp.json` example for a stdio server. Its only project-scope example is HTTP (`"type": "http"`, `"url": "https://example.com/mcp"`) [15]. The closest stdio entry it shows is a plugin-scope `.mcp.json` with `command`, `args`, `env` and no `type` [15]. The `type: "stdio"` shape is confirmed by the `add-json` example above. The project-scope `.mcp.json` stdio form below is therefore **derived** from those two official examples, not copied from a page that shows it:

```json
{
  "mcpServers": {
    "<name>": {
      "type": "stdio",
      "command": "<command>",
      "args": ["<arg>"],
      "env": {}
    }
  }
}
```

**Streamable HTTP form** (verbatim from the official page [15]):

```bash
# Basic syntax
claude mcp add --transport http <name> <url>

# Real example: Connect to Notion
claude mcp add --transport http notion https://mcp.notion.com/mcp
```

Source URL: https://code.claude.com/docs/en/mcp [15].

**Windows notes (Claude Code)** [15]:

- Verbatim: "On macOS and Linux: Claude Code sends `SIGINT`, then `SIGTERM` if the process is still running 100 milliseconds later, then `SIGKILL` after a further 400 milliseconds." and "On Windows: Claude Code closes the server's stdin, then ends the server's process tree if the process is still running 300 milliseconds later."
- The page says: "Before v2.1.296, Claude Code on Windows ended the server's process tree at once, without closing stdin first or waiting."
- No `cmd /c` wrapper example exists on the page. Verified by the orchestrator with a text search of the full raw page (`https://code.claude.com/docs/en/mcp.md`, 191k characters) on 2026-12-06.

### 6.2 Codex CLI

**config.toml form** (verbatim from the official page [16]; the page says the default location is `~/.codex/config.toml`):

```toml
[mcp_servers.context7]
command = "npx"
args = ["-y", "@upstash/context7-mcp"]
env_vars = ["LOCAL_TOKEN"]

[mcp_servers.context7.env]
MY_ENV_VAR = "MY_ENV_VALUE"
```

The page documents `command` (required), `args` (optional), `env` (optional), `env_vars` (optional, variables to allow and forward) and `cwd` (optional, working directory) for stdio servers [16]. Project-scoped settings can go in `.codex/config.toml` for trusted projects [16].

**CLI form** (verbatim from the official page [16]):

```bash
codex mcp add <server-name> --env VAR1=VALUE1 --env VAR2=VALUE2 -- <stdio server-command>

# Example
codex mcp add context7 -- npx -y @upstash/context7-mcp
```

**Streamable HTTP** is supported. Documented settings: `url` (required) and `bearer_token_env_var` (optional) [16].

Source URL: https://learn.chatgpt.com/docs/extend/mcp?surface=cli [16]. The request was made to `https://developers.openai.com/codex/mcp`, which redirected (308) to that URL. The page's navigation links to `/codex/extend/mcp`, which was **not** fetched. Canonical URL: `OPEN`.

### 6.3 Draft example for this server (NOT an official snippet)

The entry point and module name for this server are not decided. The values below are placeholders. They follow the two official shapes above (section 6.1 `claude mcp add` and section 6.2 `config.toml`). They are **examples only**, not verified against a running server.

```bash
# EXAMPLE, derived from the official claude mcp add form [15]
claude mcp add --transport stdio architectural-mcp -- uv run --directory "C:\path\to\architectural-mcp" <entry-point>
```

```toml
# EXAMPLE, derived from the official config.toml form [16]
[mcp_servers.architectural-mcp]
command = "uv"
args = ["run", "--directory", 'C:\path\to\architectural-mcp', "<entry-point>"]
```

Alternative: Codex documents a `cwd` key for stdio servers [16], so `cwd = 'C:\path\to\architectural-mcp'` with `args = ["run", "<entry-point>"]` avoids the `uv --directory` flag.

The TOML value uses a literal string (single quotes) so that Windows backslashes need no escaping. Whether Codex accepts `--directory` in this position on Windows is `ASSUMPTION` (section 8).

---

## 7. Windows 11 considerations

Each item is marked FACT (with source) or ASSUMPTION.

1. **stdout must carry only JSON-RPC; logs go to stderr.** FACT [2]: "The server **MUST NOT** write anything to its `stdout` that is not a valid MCP message," and it **MAY** write to `stderr`. Upstream configures `logging.basicConfig` at import time (per upstream audit, `server.py:11-12`), and the default handler writes to stderr, so logging is compatible. Any `print()` in tool code would corrupt the stream. ASSUMPTION that the upstream default handler writes to stderr; `OPEN` to check.
2. **Newline framing.** FACT [2]: messages are newline-delimited and **MUST NOT** contain embedded newlines. JSON serialization must not pretty-print. ASSUMPTION that the SDK already complies.
3. **Windows text-mode newlines.** ASSUMPTION: Python on Windows writes `\n` as `\r\n` on text-mode streams. The MCP framing is `\n`. The SDK is expected to write binary-safe streams. `OPEN`, to verify in TASK-8.
4. **Process termination.** FACT [15]: Claude Code closes stdin, then ends the process tree on Windows after 300 ms. FACT [2]: the server **SHOULD** exit promptly when stdin is closed. Consequence: the server must not hold cleanup work that blocks stdin EOF. ASSUMPTION that the SDK exits on EOF; `OPEN`.
5. **Process tree.** FACT [15]: Claude Code ends the whole process tree on Windows. Launching through `uv run` therefore means the Python child is killed with its wrapper. ASSUMPTION that this is harmless for this server.
6. **Command resolution on Windows.** ASSUMPTION: a GUI-launched client may not see the same `PATH` as an interactive shell. `uv` and `python` must be resolvable from the client's environment. The official Claude Code page advises using the full path when the command is not on PATH, for the Desktop config [15]. `OPEN`.
7. **Quoting and paths.** FACT [16]: TOML literal strings (single quotes) avoid escaping. JSON requires `\\` for backslashes. ASSUMPTION that the `claude mcp add` invocation in PowerShell and in `cmd.exe` quotes paths differently; not checked.
8. **Firewall.** The Python server to Ruby bridge is `127.0.0.1:9876` (per upstream audit). It is loopback-only and does not cross the network. FACT [3] says local servers SHOULD bind to `127.0.0.1`. ASSUMPTION that Windows Defender Firewall does not prompt for loopback listeners; `OPEN` (the SketchUp side is the listener, the Python side is the client).
9. **Streamable HTTP on Windows** (only if chosen). FACT [3] requires `Origin` validation and localhost binding. ASSUMPTION that a localhost HTTP server would trigger a Windows Firewall prompt on first bind; `OPEN`.
10. **Codex on Windows.** Not checked. The Codex MCP page [16] does not mention Windows in the fetched text. `OPEN`.
11. **uv on Windows.** Not checked. The upstream README uses `brew install uv` and `uvx` (per upstream audit, `README.md:27`, `:49-56`), which is macOS-oriented. ASSUMPTION that `uv` has a Windows installer; not verified against `docs.astral.sh`.

---

## 8. Facts vs assumptions: open questions

**ASSUMPTIONS (not verified by any fetched source)**

1. The v1 `FastMCP.run()` default transport is stdio. The v1 README did not state it [7]. Upstream code relies on it (per upstream audit, section 12 item 5).
2. The v2 `MCPServer` schema derivation and input validation behave like v1 `FastMCP` (type hints to JSON Schema). Not checked.
3. The MCP SDK already writes only protocol messages to stdout (section 7 item 1).
4. Windows text-mode newline behaviour does not affect the SDK (section 7 item 3).
5. Uninstrumented: whether Claude Code and Codex on Windows both start a `uv run` command correctly from their GUI or CLI environment (section 7 item 6).
6. Whether a loopback-only Python client needs firewall approval on Windows (section 7 item 8).

**OPEN (verify in TASK-8 or later)**

1. **Protocol revision compatibility.** Upstream uses the v1 SDK. The current spec is 2026-07-28 [1][4]. Claude Code's v2 runtime negotiates 2026-07-28 with stdio servers that support it and otherwise connects as v1 does [15]. Whether a Python v2 SDK server negotiates correctly with Claude Code and with Codex has not been tested; Codex revision support was not found in the fetched page [16].
2. **SDK Python floor.** PyPI metadata says `>=3.10` [10]; the SDK README says "Python 3.11+" [5][9]. The project's `.python-version` is `3.10` (per upstream audit, `.python-version:1`). The project's own floor must be decided.
3. **`pip install mcp` behaviour.** The SDK README says `pip install mcp` now installs 2.x [7]. Confirm the resolved version in the devcontainer with a constraint, not an install.
4. **Codex canonical URL.** Fetched via redirect to `learn.chatgpt.com`. The nav link `developers.openai.com/codex/extend/mcp` was not fetched.
5. **Claude Code `cmd /c` guidance.** Not present on the page [15] (full-text search). Windows launch of `uv` must be tested in TASK-8.
6. **Codex Windows support** and stdio launch semantics on Windows (section 7 item 10).
7. **`fastmcp` 4.x vs 2.x** for option B: the task asked for 2.x. The current latest is 4.2.7 [11]. The 2.x line (latest 2.14.7, `pip index`) was not reviewed in its own docs.
8. **Whether the upstream stale dependency pin matters.** `update_and_restart.sh` pins `sketchup-mcp==0.1.15` (per upstream audit). That is not an MCP SDK pin.

---

## 9. Recommendation (not a decision)

**Recommendation (not a decision):** Use the official `mcp` Python SDK, pinned to the 2.x line (`mcp>=2,<3`) with its `MCPServer` high-level API, and serve over **stdio** only. Do not use Streamable HTTP for the first version. Keep the v1 `FastMCP` import out of new code, and pin `mcp>=1.30,<2` only as a documented fallback if TASK-8 finds that Claude Code or Codex fails against a v2 server.

**Rationale**

- Stdio is the transport both clients launch for local servers, and the spec defines it for subprocess servers [2]. Claude Code's stdio support is documented [15]. Codex's stdio config is documented [16]. Streamable HTTP would add a listening socket, `Origin` checks and localhost binding [3] with no benefit for a server the client starts itself.
- The official SDK tracks the spec and is MIT-licensed [5][10]. Standalone FastMCP (option B) is a separate project with frequent major versions (2.x, 3.x, 4.x) [11][12]. Adopting it would add a second dependency with its own upgrade cycle, for little gain over the SDK.
- The current stable line is 2.x [7][8]. Upstream's v1 import would break under `>=1.3.0` [8]. Starting new code on v2 avoids a migration later. The porting cost from upstream is small because the change is a class rename and an import path [8].
- The 2.x Python floor is unclear (3.10 vs 3.11, section 8 item 2). Decide the project's Python version before pinning.

**Risks of this recommendation**

- v2 is newer. Compatibility with Claude Code and Codex on revision 2026-07-28 is unverified (section 8 item 1).
- The ADR (TASK-9) must make the final decision, including whether to reuse upstream code at all (the license is unclear, per upstream audit, section 10).

**Decision owner:** the reuse ADR (TASK-9). This section is a recommendation for that ADR, not a decision.

---

## 10. Sources

Access date for all entries: 2026-12-06.

1. https://modelcontextprotocol.io/specification/latest/basic/transports (returns revision 2026-07-28 overview; fetched successfully)
2. https://modelcontextprotocol.io/specification/2026-07-28/basic/transports/stdio.md (fetched successfully)
3. https://modelcontextprotocol.io/specification/2026-07-28/basic/transports/streamable-http.md (fetched successfully)
4. https://modelcontextprotocol.io/specification/latest/server/tools (fetched successfully; tool definitions, outputSchema, structuredContent, errors)
5. https://github.com/modelcontextprotocol/python-sdk (fetched successfully; shows `MCPServer`, Python 3.11+, MIT)
6. https://raw.githubusercontent.com/modelcontextprotocol/python-sdk/main/README.md (fetched successfully; v2 README, install `uv add "mcp[cli]"`)
7. https://raw.githubusercontent.com/modelcontextprotocol/python-sdk/v1.x/README.md (fetched successfully; v1.x maintenance status, `from mcp.server.fastmcp import FastMCP`, `uv add "mcp[cli]<2"`, "pip install mcp now installs 2.x")
8. https://raw.githubusercontent.com/modelcontextprotocol/python-sdk/main/docs/migration.md (fetched successfully; v1-to-v2 migration, `ModuleNotFoundError`, `MCPServer` rename)
9. https://py.sdk.modelcontextprotocol.io/ (fetched successfully after a 301 from `https://modelcontextprotocol.github.io/python-sdk/`; install and Python 3.11+ statement)
10. https://pypi.org/project/mcp/ (fetched successfully; version 2.3.0, dated 2026-10-02, requires Python `>=3.10`, MIT)
11. https://pypi.org/project/fastmcp/ (fetched successfully; version 4.2.7, dated 2026-12-04, `>=3.11`, Apache-2.0)
12. https://gofastmcp.com/ (fetched successfully; "FastMCP 4 is GA", `uv add fastmcp`, Apache 2.0)
13. https://gofastmcp.com/servers/tools (fetched successfully; schema from type hints, Pydantic, output schemas, strict validation)
14. https://gofastmcp.com/deployment/running-server (fetched successfully; default transport stdio, `transport="http"`)
15. https://code.claude.com/docs/en/mcp (fetched successfully in part: first 100k characters by summary, plus a second read at offset 100000; `claude mcp add`, `add-json`, scopes, Windows stop behaviour, Claude Code supported revisions)
16. https://learn.chatgpt.com/docs/extend/mcp?surface=cli (fetched successfully via 308 redirect from `https://developers.openai.com/codex/mcp`; `config.toml`, `codex mcp add`, streamable HTTP settings)
17. https://gofastmcp.com/getting-started/welcome (fetched successfully; no version or Python floor; "reflect FastMCP's `main` branch")

**Local commands (no install):** `pip index versions mcp` and `pip index versions fastmcp`, run 2026-12-06.

**Not fetched or not reached:**

- `https://developers.openai.com/codex/extend/mcp` (linked in the redirected page's navigation; not fetched).
- `https://github.com/openai/codex` (not fetched).
- `https://docs.astral.sh/uv/` (not fetched; the `uv` Windows claim in section 7 item 11 is an assumption for this reason).
- The `cmd /c` guidance on the Claude Code page: not present (full-text search of the raw page, see section 6.1).
