# Tool modules, error model and safety flags

- Status: Implemented (TASK-19)
- Code: `src/architectural_mcp/registry.py`, `errors.py`, `safety.py`, `modules/`
- Follows: ADR 0001 (separate modules), ADR 0002 section 4 (safety policy),
  `bridge-protocol.md` section 6 (error codes)

## Tool modules

- **A module groups related tools.** Examples: `server`, `eval`, and later `sketchup` and
  `layout`. Each module has a `name` and a `register(registry)` method.
- **Modules register through a `ToolRegistry`, never on the `MCPServer` directly.**
  `create_server(settings, bridge, modules)` builds one registry per module.
- **Tool names start with `<module>_`.** For example `server_info`, `eval_ruby` and later
  `sketchup_list_scenes`. Registration fails otherwise, so modules cannot collide. Module
  names must be unique.
- **Tools call SketchUp through the `bridge` object.** The registry passes it to each module.
  Modules depend only on `BridgeLike.request(method, params, idempotent=, timeout_s=)`, so
  tests can substitute a fake.

## Safety flags (`ToolSpec`)

| Flag | MCP annotation | Registration rule |
| --- | --- | --- |
| `read_only` | `readOnlyHint` (and `idempotentHint`) | Cannot be combined with `destructive` or `writes_files`. |
| `destructive` | `destructiveHint` | The function must take `confirm: bool = False`, unless `confirmed_in_extension`. |
| `writes_files` | (none) | The function must take `overwrite: bool = False`. |
| `idempotent` | `idempotentHint` | Also tells the bridge client the request may be re-sent safely. |
| `opt_in` | (none) | The tool is registered only if the opt-in is enabled in `Settings`. |
| `confirmed_in_extension` | (none) | A human confirms in SketchUp (the `eval_ruby` modal). This replaces `confirm`. |

Every tool also gets `openWorldHint: false`, because tools act only on the local SketchUp
instance.

At call time:
- `require_confirm(confirm, action)` refuses with `confirmation_required`.
- `ensure_writable(path, overwrite)` refuses with `file_exists`.

The extension enforces the same rules on its side.

## Error model

- **Failures a tool anticipated** raise `ArchitecturalMcpError` or a subclass:
  - `BridgeError`: failures reported by the extension, plus transport failures on the client.
  - `OutcomeUnknownError`: the request may have run, but no response arrived.
  - `ToolInputError`: the call was refused before it reached the bridge.
- **The registry turns these into an MCP tool result with `isError: true`:**

  ```json
  {"error": {"code": "confirmation_required", "message": "...", "data": {...}}}
  ```

  - The object is sent as `structuredContent`.
  - The same object is sent as JSON text in `content`, for clients that ignore
    structured content.
- **`code` is stable.** It is one of the codes in `bridge-protocol.md` section 6. Codes from a
  newer extension that this server does not know are passed through as plain strings.
- **`data.outcome = "unknown"`** marks a timeout or connection loss after a non-idempotent
  request. The agent must check state before retrying.
- **Any other exception is a bug.** The SDK reports it as `Error executing tool <name>`, without
  details, and logs the traceback to stderr.
- **Invalid arguments are rejected by the SDK** from the tool's typed signature, as an `isError`
  result, before the tool runs.

## eval_ruby

- **Off by default.** `eval_ruby` is registered only when `Settings.from_flags(eval_ruby_enabled=True)`
  is used. The flag comes from `eval_ruby.enabled` in `config.json`.
- **When enabled, a call goes to the extension.** It sends `eval.ruby` with
  `idempotent=False` and a 300 s timeout, because a human must answer the modal.
- **Defence in depth:** the extension checks the same config key and shows the mandatory modal
  (ADR 0002, `bridge-protocol.md` section 11.1).
