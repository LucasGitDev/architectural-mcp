# Upstream audit: sketchup-mcp (TASK-5)

Read-only audit of `../sketchup-mcp` (upstream repo `origin = https://github.com/mhyrr/sketchup-mcp.git`). Nothing was executed from the upstream tree. Paths are relative to the upstream root unless stated. Anything not directly verified in a file is labelled `ASSUMPTION`.

## 1. Overview and repo layout

SketchUp MCP: a Python MCP server (`src/sketchup_mcp/`) that talks over a local TCP socket to a Ruby extension running inside SketchUp (`su_mcp/`). The README describes it as "SketchupMCP connects Sketchup to Claude AI through the Model Context Protocol (MCP)" (`README.md:3`).

Top-level layout (from `ls -la` and `git ls-files`, 24 tracked files):

- `src/sketchup_mcp/` - Python package: `server.py` (582 lines, all tools and the TCP client), `__init__.py`, `__main__.py`.
- `su_mcp/` - Ruby extension package: `su_mcp/main.rb` (1859 lines, TCP server plus all SketchUp commands), `su_mcp.rb` (loader, 16 lines), `extension.json` (manifest), `package.rb` (script that builds the `.rbz`).
- `su_mcp.rb` (repo root) - a second, older-looking loader that registers the extension with path `'su_mcp/main'` (`su_mcp.rb:8`, version `0.1.0` at `su_mcp.rb:10`).
- `plan.md` - a roadmap, not an implementation spec. It lists a "Comprehensive Woodworking API Plan" (`plan.md:1-2`) with phases; Phase 1 is marked done with check marks (`plan.md:102-106`: "Basic shapes", "Basic transformations", "Basic materials", "Export functionality"). Phase 2-5 are unchecked future work (`plan.md:107-123`).
- `.local-index/` - contains one tracked prebuilt wheel, `sketchup_mcp-0.1.0-py3-none-any.whl` (3.4K). `unzip -l` (listing only, no extraction) shows 7 entries: `sketchup_mcp/{__init__,__main__,server}.py` and `sketchup_mcp-0.1.0.dist-info/*`. Its `server.py` is 5801 bytes. It is a stale 0.1.0 artifact; it is tracked in git (`git ls-files .local-index`) even though `.gitignore` does not list it.
- `examples/` - five Python scripts plus `examples/README.md`. Scripts: `simple_ruby_eval.py`, `simple_test.py`, `ruby_tester.py`, `behavior_tester.py`, `arts_and_crafts_cabinet.py` (313 lines). They all call `client.eval_ruby(code=...)` via `from mcp.client import Client` (`examples/simple_ruby_eval.py:11`, `examples/README.md:46`). `examples/README.md:11-13` states requirements of SketchUp extension 1.6.0+ and `sketchup-mcp` 0.1.17+. The `mcp.client.Client` API used here is not present anywhere in the repo, so it is unverified (see section 12).
- Config and misc: `pyproject.toml`, `requirements.txt`, `.python-version`, `sketchup.json`, `update_and_restart.sh`, `test_eval_ruby.py`, `.gitignore`, `README.md`.

## 2. Python MCP server structure (`src/`)

- Entry points: `pyproject.toml:24-28` defines `sketchup-mcp = "sketchup_mcp.server:main"` and the MCP entry point `sketchup = "sketchup_mcp.server:mcp"`. `src/sketchup_mcp/__main__.py:1-4` runs `main()` for `python -m sketchup_mcp`.
- `src/sketchup_mcp/__init__.py:3` sets `__version__ = "0.1.17"` and `:6` re-exports `mcp`.
- SDK: `from mcp.server.fastmcp import FastMCP, Context` (`src/sketchup_mcp/server.py:1`). The server object is `mcp = FastMCP("SketchupMCP", instructions=..., lifespan=server_lifespan)` (`server.py:252-256`).
- Tool registration: each tool is a plain function decorated with `@mcp.tool()` (for example `server.py:259-260`, `create_component`). Type hints and docstrings are used as the schema and description by FastMCP (standard SDK behaviour, `ASSUMPTION`).
- Lifecycle: `server_lifespan` (`server.py:231-249`) tries `get_sketchup_connection()` on startup and only logs a warning on failure, then yields `{}`; on shutdown it disconnects the global socket.
- Global connection: `_sketchup_connection` singleton (`server.py:196`), created in `get_sketchup_connection()` (`server.py:198-229`) with `SketchupConnection(host="localhost", port=9876)` (`server.py:222`).
- `SketchupConnection` dataclass (`server.py:19-23`) holds `host`, `port`, `sock`; methods `connect` (`:25`), `disconnect` (`:48`), `receive_full_response` (`:58`), `send_command` (`:104`).
- Entry point run: `def main(): mcp.run()` (`server.py:579-580`). Transport is whatever FastMCP's `run()` defaults to; `ASSUMPTION` it is stdio, which is what `uvx` client configs expect (`README.md:49-56`).
- Logging is configured at import time: `logging.basicConfig(level=logging.INFO, ...)` (`server.py:11-12`).
- Imports `asyncio` (`server.py:4`) and uses `asynccontextmanager` (`server.py:7`, `:231`).

## 3. Ruby extension (`su_mcp/`, `su_mcp.rb`)

Loader files:

- `su_mcp.rb:6-13` registers `SketchupExtension.new('Sketchup MCP', 'su_mcp/main')` with `ex.version = '0.1.0'` (`su_mcp.rb:10`) and `Sketchup.register_extension(ex, true)`.
- `su_mcp/su_mcp.rb:6-12` registers `SketchupExtension.new('Sketchup MCP Server', 'su_mcp/main')` with version `'1.5.0'` (`su_mcp/su_mcp.rb:8`) and `ext.creator = 'MCP Team'` (`su_mcp/su_mcp.rb:10`).
- `su_mcp/extension.json:8` says version `"1.6.0"`. `su_mcp/package.rb:8` says `VERSION = '1.6.0'`.
- Which loader ends up active in an installed `.rbz` is an open question (section 12). `su_mcp/package.rb:17-19` copies `su_mcp/` directory, root `su_mcp.rb`, and `extension.json` into a temp dir and zips them.

Main file `su_mcp/su_mcp/main.rb`:

- Requires: `sketchup`, `json`, `socket`, `fileutils` (`main.rb:1-4`).
- Module/class: `module SU_MCP` / `class Server` (`main.rb:9-10`). The class is instantiated and wired to menu items on load (`main.rb:1851-1859`): `menu = UI.menu("Plugins").add_submenu("MCP Server")`, `Start Server` calls `@server.start`, `Stop Server` calls `@server.stop` (`main.rb:1854-1856`).
- Console: `Server#initialize` shows the Ruby console (`main.rb:18-26`); `log` writes `"MCP: #{msg}"` to `SKETCHUP_CONSOLE` (`main.rb:29-36`).
- TCP server start (`main.rb:38-131`): `@server = TCPServer.new('127.0.0.1', @port)` with `@port = 9876` (`main.rb:12`, `:44`). Only the loopback interface is bound.

Threading and timer model:

- There is no Ruby `Thread`. Requests are polled by a SketchUp UI timer: `@timer_id = UI.start_timer(0.1, true) { ... }` (`main.rb:49`), i.e. a 100 ms repeating callback.
- Each tick does `IO.select([@server], nil, nil, 0)` (non-blocking, `main.rb:53`), then `@server.accept_nonblock` (`main.rb:56`), then a blocking `client.gets` (`main.rb:59`) with no timeout. The request is handled synchronously inside the timer callback (`main.rb:84`), the response is written (`main.rb:85-89`), and the connection is closed (`main.rb:112`). So one request per connection, handled one at a time on whatever thread SketchUp runs UI timers on (`ASSUMPTION` that this is the main UI thread).
- `stop` (`main.rb:133-145`) cancels the timer with `UI.stop_timer` (`main.rb:138`) and closes the server socket.

Command dispatch:

- `handle_jsonrpc_request` (`main.rb:149-200`) accepts a legacy `"command"` key (`main.rb:153-165`), `"tools/call"` (`main.rb:169-170`), `"resources/list"` (`main.rb:171`), `"prompts/list"` (`main.rb:180`), and returns `-32601 Method not found` otherwise (`main.rb:189-198`).
- `handle_tool_call` (`main.rb:214-292`) is a `case` over tool names (`main.rb:220-249`): `create_component`, `delete_component`, `transform_component`, `get_selection`, `export`/`export_scene`, `set_material`, `boolean_operation`, `chamfer_edges`, `fillet_edges`, `create_mortise_tenon`, `create_dovetail`, `create_finger_joint`, `eval_ruby`; anything else raises `"Unknown tool: ..."` (`main.rb:248`).
- Entity lookup uses `model.find_entity_by_id(id.to_i)` (for example `main.rb:499`). No `def find_entity_by_id` exists in the repo (grep), so this is a SketchUp API call (`ASSUMPTION`).

## 4. TCP protocol

- Host/port: `127.0.0.1:9876` on the Ruby side (`main.rb:12`, `main.rb:44`); the Python client hard-codes `localhost:9876` (`src/sketchup_mcp/server.py:222`). README says "The server will start on the default port (9876)" (`README.md:41`).
- Framing: newline-delimited JSON. Python sends `json.dumps(request).encode('utf-8') + b'\n'` (`server.py:146`) and Ruby reads one line with `client.gets` (`main.rb:59`). Ruby replies with `response.to_json + "\n"` (`main.rb:85`).
- Python reads responses without relying on the newline: it appends chunks and tries `json.loads` after each chunk until it parses (`server.py:74-80`, `:58-102`).
- Request shape built by Python (`server.py:127-135`):

  ```python
  request = {
      "jsonrpc": "2.0",
      "method": "tools/call",
      "params": {
          "name": command_name,
          "arguments": command_params
      },
      "id": request_id
  }
  ```

  `request_id` comes from FastMCP's `ctx.request_id` (for example `server.py:268`, `:286`).
- Success response shape built by Ruby (`main.rb:252-262`):

  ```ruby
  response = {
    jsonrpc: request["jsonrpc"] || "2.0",
    result: {
      content: [{ type: "text", text: result[:result] || "Success" }],
      isError: false,
      success: true,
      resourceId: result[:id]
    },
    id: request["id"]
  }
  ```

- Error response shape (`main.rb:266-274`): `error: { code: -32603, message: "Operation failed", data: { success: false } }`. Exceptions produce `code: -32603` with `message: e.message` (`main.rb:280-288`). Parse errors produce `code: -32700, message: "Parse error"` (`main.rb:93-97`).
- Python side turns `response["error"]` into an exception (`server.py:163-165`) and returns `response.get("result", {})` on success (`server.py:167`).
- Note the ping written by `get_sketchup_connection` (`server.py:205-211`) is `{"method": "ping", ...}` and is written with `sendall` but never read back. Whether this disturbs the next request is `ASSUMPTION` (see section 11).

## 5. Tool list

Python MCP tools in `src/sketchup_mcp/server.py` (10 tools). "Ruby command" is the `name` sent in `tools/call` and the handler in `main.rb`.

| MCP tool (server.py def line) | What it does (from code) | Ruby command (main.rb dispatch line) | Ruby handler |
|---|---|---|---|
| `create_component` (260) | Creates a `cube`, `cylinder`, `sphere` or `cone` group at `position` with `dimensions` (defaults `[0,0,0]`, `[1,1,1]`) | `create_component` (222) | `main.rb:294`; types at `:305`, `:335`, `:378`, `:440` |
| `delete_component` (296) | Erases an entity by ID | `delete_component` (224) | `main.rb:492` |
| `transform_component` (316) | Translates, rotates (degrees, about entity bounds centre) and/or scales an entity by ID | `transform_component` (226) | `main.rb:510` |
| `get_selection` (347) | Returns ID and type of selected entities | `get_selection` (228) | `main.rb:576` (see result-loss note in section 11) |
| `set_material` (364) | Gets or creates a named material and applies it to an entity; colour from a name table or `#RRGGBB` | `set_material` (232) | `main.rb:697` |
| `export_scene` (388) | Saves/exports the model to a temp dir; formats `skp`, `obj`, `dae`, `stl`, `png`/`jpg`/`jpeg` | `export` (229, also `export_scene`) | `main.rb:592` |
| `create_mortise_tenon` (410) | Cuts a mortise in one board and adds a tenon to another, using bounds to choose faces | `create_mortise_tenon` (239) | `main.rb:1204` |
| `create_dovetail` (452) | Creates tails on one board and pins on another | `create_dovetail` (241) | `main.rb:1482` (`create_tails` `:1533`, `create_pins` `:1586`) |
| `create_finger_joint` (498) | Creates fingers on one board and slots on the other | `create_finger_joint` (243) | `main.rb:1659` (`:1709`, `:1773`) |
| `eval_ruby` (542) | Evaluates arbitrary Ruby code in SketchUp and returns the value as text | `eval_ruby` (245) | `main.rb:1826` |

Ruby-only commands with no Python MCP tool (grep of `server.py` for `boolean`, `chamfer`, `fillet` returns nothing): `boolean_operation` (`main.rb:234`, handler `:777`), `chamfer_edges` (`main.rb:236`, handler `:959`), `fillet_edges` (`main.rb:238`, handler `:1081`).

Mismatches:

- `README.md:65-72` lists `get_scene_info` and `get_selected_components`, which do not exist in `server.py` (the real names are `get_selection`, `server.py:347`). `README.md` also omits the joinery tools and `eval_ruby` tools registered in `server.py` (e.g. `create_mortise_tenon`).
- `sketchup.json:7-127` lists only 6 tools (`create_component`, `delete_component`, `transform_component`, `get_selection`, `set_material`, `export_scene`; names at `sketchup.json:9`, `:39`, `:53`, `:88`, `:96`, `:114`). It omits `eval_ruby` and the three joinery tools.

## 6. Error handling

Python side (`src/sketchup_mcp/server.py`):

- Connection failures: `connect()` returns `False` and logs (`server.py:43-46`). `get_sketchup_connection()` raises `Exception("Could not connect to Sketchup. Make sure the Sketchup extension is running.")` (`server.py:226`).
- Socket timeouts: 15 s (`server.py:61`, `:152`). Retry loop with `max_retries = 2` (`server.py:138`), retrying on `socket.timeout`, `ConnectionError`, `BrokenPipeError`, `ConnectionResetError` (`server.py:169-182`). The request is re-sent on each retry (`server.py:149`), so a timed-out, non-idempotent command such as `create_component` may run twice (`ASSUMPTION` that Ruby may still complete a timed-out request, since its timer callback is not cancelled).
- Application errors from Ruby are raised as `Exception(message)` (`server.py:163-165`), but that exception is not in the retry `except` list, so it falls into the generic handler (`server.py:190-193`), which sets `self.sock = None` and re-raises `"Communication error with Sketchup: ..."`.
- Tool-level handling: most tools catch `Exception` and return a plain string such as `"Error deleting component: ..."` (`server.py:312-313`); `create_component` also logs (`server.py:291-293`). `eval_ruby` instead returns JSON `{"success": false, "error": ...}` (`server.py:572-577`) and wraps success as `{"success": true, "result": ...}` (`server.py:566-571`).

Ruby side (`su_mcp/su_mcp/main.rb`):

- Timer loop: `rescue IO::WaitReadable` (`main.rb:116`) and `rescue StandardError` logged with backtrace (`main.rb:118-121`). Parse errors return `-32700` (`main.rb:91-99`); other errors return `-32603` (`main.rb:100-108`).
- Tool failures: each handler raises a `RuntimeError` with a message (for example `raise "Entity not found"` at `main.rb:506`, `:572`, `:773`; `raise "Unknown component type: ..."` at `main.rb:488`). Handlers that partially create geometry sometimes clean up (`main.rb:1074-1078`, `:1197-1201`) but most do not.
- `eval_ruby` logs and re-raises as `"Ruby evaluation error: ..."` (`main.rb:1843-1846`). Note the rescue only catches `StandardError`; a `SyntaxError` or `ScriptError` from `eval` is not `StandardError` and is not rescued here (`ASSUMPTION` on the exact Ruby behaviour).

## 7. Dependencies

- `pyproject.toml:16-18`: `dependencies = ["mcp[cli]>=1.3.0"]`. `pyproject.toml:6`: `requires-python = ">=3.10"`. Build backend `setuptools` (`pyproject.toml:30-35`), `package-dir = {"" = "src"}` (`:34-35`).
- `requirements.txt:1-3`: `mcp[cli]>=1.3.0`, `websockets>=12.0`, `aiohttp>=3.9.0`. `websockets` and `aiohttp` are not imported anywhere in the repo (grep finds them only in `requirements.txt`), so they look unused.
- `.python-version:1`: `3.10`. The file has no trailing newline.
- Ruby: no Gemfile. `su_mcp/package.rb:3` does `require 'zip'` (rubyzip), which is not declared anywhere (`ASSUMPTION` that it must be installed manually).

## 8. Tests

- `test_eval_ruby.py` is the only test file at root. There is no pytest suite; `examples/*.py` are manual scripts (section 1).
- What it does: imports `eval_ruby` from `sketchup_mcp.server` (`test_eval_ruby.py:9`), passes a `MockContext` with `request_id` (`test_eval_ruby.py:4-6`), runs a Ruby snippet that adds a line and returns `line.entityID` (`test_eval_ruby.py:12-18`), prints the result, and parses it with `json.loads` (`test_eval_ruby.py:21-26`).
- Coverage: only the `eval_ruby` happy path. It has no `assert` statements (grep count 0).
- Gap (verified by reading, not run): because `eval_ruby` catches all exceptions and returns a JSON error string (`server.py:572-577`), the test does not fail when SketchUp is not running. It prints `{"success": false, ...}` and still exits normally.
- How it runs: by hand, `python test_eval_ruby.py` (`ASSUMPTION` that the `sketchup_mcp` package is importable, e.g. via `uv` or an installed wheel). It requires a running SketchUp with the extension server started (`README.md:40-42`). It was not run for this audit.

## 9. Install and deploy

- `README.md:27`: `brew install uv`. `README.md:29-34`: install the `.rbz` via SketchUp Extension Manager, restart SketchUp. `README.md:40-41`: start the server from `Extensions > SketchupMCP > Start Server` (the actual menu is `Plugins > MCP Server > Start Server`, `main.rb:1852-1855`, so the README path differs; `ASSUMPTION` that the README menu path is outdated).
- Client config `README.md:49-56` and `sketchup.json:128-133`: `"command": "uvx"`, `"args": ["sketchup-mcp"]` (README) vs `["sketchup_mcp"]` (sketchup.json). `README.md:59`: "This will pull the latest from PyPI".
- `update_and_restart.sh` (not executed):
  - `:4` `pkill -f "python -m sketchup_mcp"` kills running instances.
  - `:7` `pip install sketchup-mcp==0.1.15` installs a pinned version.
  - `:10` `python -m sketchup_mcp &` starts the server in the background.
  - `:13` `sleep 1`, `:15` echoes "Updated to sketchup-mcp 0.1.15 and restarted the server".
  - The pin (0.1.15) lags the current version `0.1.17` (`server.py:16`, `pyproject.toml:3`). It installs into whichever `pip` is first on PATH (`ASSUMPTION`).
- `sketchup.json` is a tool manifest (`name`, `description`, `package`, `module`, `object`, `tools`, `mcpServers`) at `sketchup.json:1-6` and `:128-133`. No code in this repo reads it (`ASSUMPTION` that an external registry consumes it).
- `.rbz` build: `su_mcp/package.rb:24-30` zips the files into `su_mcp_v1.6.0.rbz`-style output (`OUTPUT_NAME`, `package.rb:9`). The build has not been run.

## 10. License and attribution

Repo root check: `ls -la` shows no `LICENSE`, `COPYING` or `NOTICE` file, and `find . -iname '*licen*' -o -iname '*copying*' -o -iname '*notice*'` (excluding `.git`) returns nothing. `git log --all -- '*LICENSE*' '*COPYING*' '*licen*'` returns no commits.

What does exist (all verbatim):

- `README.md:104-106`:
  ```
  ## License

  MIT
  ```
- `pyproject.toml:7`: `license = {text = "MIT"}`. `pyproject.toml:13`: `"License :: OSI Approved :: MIT License",`.
- `pyproject.toml:8-10`: `authors = [ {name = "Your Name", email = "your.email@example.com"} ]` (placeholder values).
- `pyproject.toml:21-22`: `Homepage = "https://github.com/yourusername/sketchup-mcp"` (placeholder URL).
- `su_mcp/extension.json:4-6`: `"creator": "MCP Team"`, `"copyright": "2024"`, `"license": "MIT"`.
- `su_mcp/su_mcp.rb:9-10`: `ext.copyright   = '2024'` and `ext.creator     = 'MCP Team'`. `su_mcp.rb:11`: `ex.copyright   = '2024'`.
- `README.md:5`: "Big Shoutout to [Blender MCP](https://github.com/ahujasid/blender-mcp) for the inspiration and structure."
- No copyright or license header exists in any `.py` or `.rb` source file (grep for `license|copyright|author|creator|MIT` finds only the lines above).

Git metadata (read-only commands):

- `git -C ../sketchup-mcp remote -v`: `origin	https://github.com/mhyrr/sketchup-mcp.git (fetch)` and `(push)`.
- `git -C ../sketchup-mcp log -3 --format='%an %ad %s'`:
  - `mhyrr Sat Apr 25 09:23:10 2026 -0400 fix FastMCP kwarg and harden response parsing`
  - `mhyrr Thu Mar 13 22:08:47 2025 -0400 generic eval api allows way more complicated stuff`
  - `mhyrr Thu Mar 13 16:18:07 2025 -0400 Remove .rbz and .tar.gz files from git tracking and update .gitignore`

Finding: **MIT is declared in metadata, but the repository contains no LICENSE file and no license text, and no copyright holder is named.** The literal phrase "No license found in the upstream repository" does not strictly apply because license declarations exist; the accurate statement is "No license text found in the upstream repository; MIT is declared only as metadata."

Legal implication (`ASSUMPTION`): without the MIT license text or a copyright notice in the distributed copy, the grant is at best unclear. Absent a valid license grant, default copyright applies (all rights reserved), so reuse of code would need the author's permission. Confirm with the author (`mhyrr`) before copying code; the declared MIT is not a substitute for a license file.

## 11. Risks and observations relevant to reuse

Security:

- Arbitrary code execution: `eval_ruby` passes the client's string straight to `eval` in a dup of `TOPLEVEL_BINDING` (`su_mcp/su_mcp/main.rb:1831`, `:1835`). The comment above it says "Create a safe binding for evaluation" (`main.rb:1830`), which is misleading: nothing is sandboxed. The README says so openly: "Execute arbitrary Ruby code directly in SketchUp" (`README.md:14`) and `examples/README.md:81` warns about "full access to the SketchUp API". Whole-process Ruby access (for example file and shell calls) is `ASSUMPTION` given standard Ruby `eval` semantics.
- No authentication: the TCP server accepts any client that connects, with no token or handshake (`main.rb:44-59`, `server.py:222`). Bind is `127.0.0.1` (`main.rb:44`), which limits access to local processes; any local process (any user on the machine that can reach loopback) can send `eval_ruby` (`ASSUMPTION` on the local threat model).
- Blocking read on the UI thread: `client.gets` has no timeout (`main.rb:59`). A client that connects and sends no newline can block SketchUp's timer callback (`ASSUMPTION` on the exact impact in SketchUp).
- Logging of code and data: Ruby logs the full raw request (`main.rb:60`, `:66`, `:150`) and the eval code length; Python logs full request dicts and raw bytes at INFO (`server.py:143`, `:147`, `:158`). Code and model data therefore end up in the SketchUp console and Python logs (`ASSUMPTION` on where Python logs go).
- Export writes files to the system temp directory with a timestamp name (`main.rb:599-605`) and calls `model.save(export_path)` (`main.rb:612`). The format string is whitelisted by `case` (`main.rb:607-680`), so the path is not user-controlled.

Correctness and behaviour:

- Result loss: `handle_tool_call` only forwards `result[:result]` as text and `result[:id]` as `resourceId` (`main.rb:256`, `:259`). `get_selection` returns `{ success: true, entities: ... }` (`main.rb:589`) and `export_scene` returns `{ success: true, path: ..., format: ... }` (`main.rb:685-689`). Neither `entities` nor `path` is forwarded, so the client receives `"Success"` for both (verified by reading; not run).
- Chamfer and fillet are not real geometry operations: `chamfer_edges` builds a transform it never uses (`main.rb:1012`, not referenced in the loop `:1015-1058`), and the code comment says "This is a simplified approach" (`main.rb:1032-1033`). `fillet_edges` adds lines and a face from points on a circle around the edge midpoint (`main.rb:1147-1180`). These should not be trusted as real fillets or chamfers.
- Sphere: the code uses `Sketchup::Tools.respond_to?(:create_sphere)` (`main.rb:389`) and otherwise falls back to a UV-sphere quad mesh (`main.rb:396-425`), with faces that fail to create being skipped (`main.rb:418-423`). `Sketchup::Tools` existence is `ASSUMPTION`.
- Duplicate work on retry: the Python retry loop re-sends non-idempotent requests (section 6, `server.py:149`, `:169-182`).
- Persistent socket vs one-request-per-connection: Ruby closes each client after one reply (`main.rb:112`), but Python keeps `self.sock` and reuses it (`server.py:27-36`, `:211`). The first reuse therefore probably fails and is recovered by the retry path (`ASSUMPTION`, not run).
- The request ID is extracted with a regex over the raw line (`main.rb:70`, `/"id":\s*(\d+)/`), which only matches numeric IDs.
- Error code in tool path: `handle_tool_call` returns `"Operation failed"` for any falsy `result[:success]` (`main.rb:266-272`), hiding the cause.
- The Python `eval_ruby` tool returns the first `content` text or `"Success"` (`server.py:566-568`), which will hide non-text content.

Packaging and versions:

- Version drift: `server.py:16` and `pyproject.toml:3` say `0.1.17`; `update_and_restart.sh:7` pins `0.1.15`; `su_mcp.rb:10` says `0.1.0`; `su_mcp/su_mcp.rb:8` says `1.5.0`; `su_mcp/extension.json:8` and `su_mcp/package.rb:8` say `1.6.0`; `.local-index` wheel is `0.1.0`.
- Two competing loader files (`su_mcp.rb` and `su_mcp/su_mcp.rb`) register the same extension name with different versions and metadata (see section 3).
- Metadata placeholders: `pyproject.toml:8-10, 21-22` (see section 10).
- Dead dependencies: `requirements.txt:2-3` (`websockets`, `aiohttp`).
- `README.md:65-72` tool list is out of date (section 5).
- Ruby handles three commands that have no MCP wrapper (section 5).
- Menu path in README (`README.md:40`) differs from code (`main.rb:1852-1855`).

## 12. Open questions and ASSUMPTIONS

1. ASSUMPTION: Which loader is active in the installed `.rbz`. `su_mcp.rb:8` registers `'su_mcp/main'`, but `su_mcp/package.rb:17-19` places `main.rb` at `su_mcp/su_mcp/main.rb`; whether `'su_mcp/main'` resolves inside the `Plugins` folder has not been verified in SketchUp.
2. ASSUMPTION: `UI.start_timer` callbacks run on SketchUp's main UI thread (`main.rb:49`), and `TCPServer`/`IO.select` are usable from there.
3. ASSUMPTION: `Model#find_entity_by_id` (used at `main.rb:499`, `:517`, `:705`, `:792`, `:795`, `:967`, `:1089`, `:1213`, `:1216`) is a SketchUp API method; it is not defined in this repo.
4. ASSUMPTION: `Sketchup::Tools.create_sphere` (`main.rb:389-390`) either exists or is never called; the fallback path is what runs otherwise.
5. ASSUMPTION: FastMCP's `mcp.run()` (`server.py:580`) defaults to stdio transport; `@mcp.tool()` returns the original function so `test_eval_ruby.py` can call it directly (`test_eval_ruby.py:21`).
6. ASSUMPTION: `from mcp.client import Client` with `Client("sketchup").eval_ruby(code=...)` used in `examples/*.py` (for example `examples/simple_ruby_eval.py:11`, `:78`) exists in the `mcp` package. Not verified; the repo contains no `mcp` source.
7. ASSUMPTION: `uvx sketchup_mcp` (`sketchup.json:131`) and `uvx sketchup-mcp` (`README.md:51-53`) both resolve to the PyPI package. Only the README was used as the reference.
8. ASSUMPTION: Whether a Ruby `eval` in SketchUp can run shell commands or access the filesystem and network without restriction. This follows from standard Ruby semantics, not from a test.
9. ASSUMPTION: The consequences of the un-read ping (`server.py:205-211`) and of reusing a socket the Ruby side closed after one reply (`main.rb:112`). The retry path (`server.py:169-182`) probably recovers, but this was not tested.
10. ASSUMPTION: Where Python logs go (`server.py:11-12` configure stream handler only) and whether logs with code contents are a concern in the user's environment.
11. ASSUMPTION: `su_mcp/package.rb:3` needs `rubyzip` installed manually.
12. ASSUMPTION: The `update_and_restart.sh` pin (0.1.15) is intentional and not a stale value; the script was not executed.
13. ASSUMPTION: The `sketchup.json` manifest is consumed by an external registry, not by this repo.
14. ASSUMPTION: The MIT declaration in metadata with no license text leaves reuse rights unclear; default copyright (all rights reserved) applies until the author grants permission (section 10).

Claims that could not be verified from the repo:

- All SketchUp API behaviour (items 1-4 and the `find_entity_by_id` lookup).
- Runtime behaviour: nothing was executed. The retry/ping behaviour, result loss in `get_selection`/`export_scene`, and the test's pass-without-SketchUp behaviour are verified by reading the code only.
- The `mcp` SDK behaviour (items 5-6).

## Verification

- Read-only commands used: `ls -la`, `find`, `cat -n`, `grep`, `wc`, `git -C ... remote -v`, `git -C ... log`, `git -C ... ls-files`, `git -C ... log --all`, `unzip -l` on the wheel (listing only).
- Not executed: `update_and_restart.sh`, `test_eval_ruby.py`, `examples/*.py`, `su_mcp/package.rb`, any upstream code.
