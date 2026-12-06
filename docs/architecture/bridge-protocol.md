# Bridge protocol and local configuration (v1, draft)

- Status: Draft for owner review (TASK-17)
- Date: 2026-12-06
- Decisions this follows: ADR 0001 (clean-room, shared comms layer), ADR 0002 (safety policy,
  Windows 11 + SketchUp 2025)

The bridge connects the Python MCP server (the **client**) to the Architectural MCP SketchUp
extension (the **extension**).

The design concept comes from upstream sketchup-mcp: newline-delimited JSON over loopback
TCP, served by a timer inside SketchUp. This spec is written fresh. Each audited upstream
issue is addressed in the section listed below.

| Upstream issue (audit section 11) | Addressed in |
| --- | --- |
| No authentication | 4. Handshake and authentication |
| Blocking `gets` on the UI thread | 8. Timeouts and responsiveness |
| Blind retry of non-idempotent commands | 9. Idempotency and retries |
| Numeric-only request IDs parsed by regex | 5. Messages |
| Results collapsed to `"Success"` | 5. Messages, 6. Errors |
| Persistent client socket vs one-shot server socket | 3. Connection model |

Items marked **OPEN (TASK-8 exp N)** depend on runtime experiments that are not run yet. They
must not be treated as settled.

## 1. Transport

- TCP on the loopback interface only: the extension binds `127.0.0.1`, never `0.0.0.0`.
- **The port is ephemeral by default.** The extension binds port 0, lets the OS choose a free
  port, and publishes the port in the runtime file (section 11.2). A fixed port can be set in
  `config.json` for debugging.
- OPEN (TASK-8 exp 2): whether `TCPServer` polled from `UI.start_timer` is viable on SketchUp
  2025 on Windows 11. If it is not, ADR 0003 picks an alternative, for example a Windows named
  pipe or a different polling model. Sections 2 to 10 do not depend on that choice.
- OPEN (TASK-8 exp 2): whether Windows Defender Firewall prompts for a loopback listener
  inside `SketchUp.exe`.

## 2. Framing

- UTF-8 JSON, exactly one message per line, terminated by `\n` (LF). A trailing `\r` before the
  `\n` is tolerated and stripped.
- Messages must not contain raw newlines. JSON serializers escape newlines inside strings, so
  this only rules out pretty-printing.
- Maximum message size: 4 MiB, including the newline. If a peer receives a longer line, it
  answers with `message_too_large` (when an `id` can be recovered) and closes the connection.

## 3. Connection model

- The extension accepts **one client connection at a time**. A second connection gets one
  error line, `busy`, and is closed. This matches the MVP, where one MCP server runs per
  SketchUp instance.
- The connection is **persistent**. The client opens it on the first tool call, keeps it open
  and reuses it, and reconnects (with a new handshake) when it is lost.
- Requests on one connection are processed **sequentially**, in arrival order. In the MVP the
  client sends one request at a time: it waits for the response or a timeout before sending the
  next.
- Either side may close the connection at any time. A closed connection fails every pending
  request on the client with `connection_lost` (section 9 covers the outcome).

## 4. Handshake and authentication

The first message on every connection must be `bridge.hello`. The extension rejects any other first
message with `auth_required` and closes the connection.

Request:

```json
{"id": "h-1", "method": "bridge.hello", "params": {"protocol_version": 1, "token": "<64 hex chars>", "client": {"name": "architectural-mcp", "version": "0.1.0"}}}
```

Success response:

```json
{"id": "h-1", "result": {"protocol_version": 1, "extension_version": "0.1.0", "extension_commit": "abc1234", "sketchup_version": "25.0.x", "ruby_version": "3.2.x", "methods": ["sketchup.list_scenes", "..."], "eval_ruby_enabled": false}}
```

Rules:

- The token is a random 32-byte value, hex-encoded (64 characters). The extension generates a
  new one each time its bridge starts. It never logs the token.
- The token is compared in constant time. A wrong token gets `auth_failed`, and the connection
  is closed.
- The client reads the token and the port from the runtime file (section 11.2). Only the
  current Windows user can read that file.
- OPEN: how to restrict the file to the current user on Windows. The default ACL of
  `%LOCALAPPDATA%` is per-user. Whether an explicit ACL is needed is checked in TASK-21.
- `extension_commit` is the git commit the extension was built from, or `"unknown"` when the
  build has no `build_info.json`. It is an additive field (section 10). The Python server logs a
  warning when the version or commit differs from its own.
- `methods` lists what the extension serves. The Python server registers MCP tools only for
  methods that appear in it.

## 5. Messages

Request:

```json
{"id": <string or integer>, "method": "<module>.<name>", "params": {...}, "timeout_ms": 30000}
```

- `id` can be any JSON string or integer, unique per connection. The extension echoes it
  unchanged. Parsing is plain JSON parsing, never a regex.
- `method` is namespaced by module: `bridge.*` (hello, ping), `sketchup.*`, `layout.*`, `eval.*`.
- `params` is always a JSON object, `{}` when empty.
- `timeout_ms` is optional. It tells the extension the client's deadline so it can skip work
  that has expired before it starts (section 8).

Success response:

```json
{"id": <same id>, "result": {...}}
```

- `result` is always a JSON object and carries the actual data, such as entity IDs, scene lists
  or output paths. A bare `"Success"` string is not allowed.
- Every method that changes the SketchUp model returns `"operation": "<operation name>"`, the
  name of the undo step it created.

Error response:

```json
{"id": <same id or null>, "error": {"code": "<code>", "message": "<human text>", "data": {...}}}
```

- `id` is `null` only when the request was unparseable.

## 6. Errors

`code` is a stable string. The Python server maps each code to an MCP tool result with
`isError: true` and the same code (the error model is defined in TASK-19).

| Code | Meaning |
| --- | --- |
| `auth_required` | The first message was not `bridge.hello`. |
| `auth_failed` | Wrong token. |
| `protocol_version_unsupported` | Major version mismatch. `data.supported` lists the accepted versions. |
| `busy` | Another client is connected. |
| `parse_error` | The line is not valid JSON. |
| `invalid_request` | The envelope is malformed (missing `id` or `method`, `params` is not an object). |
| `message_too_large` | The line is over the size limit. |
| `unknown_method` | The method is not served. |
| `invalid_params` | Params fail validation. `data.errors` lists field errors. |
| `not_found` | A referenced entity, scene, file or page does not exist. |
| `confirmation_required` | A destructive method was called without `confirm: true` (ADR 0002). |
| `file_exists` | The target file exists and `overwrite: true` was not given (ADR 0002). |
| `eval_disabled` | `eval.ruby` was called while it is disabled in config. |
| `eval_rejected` | The user answered No in the SketchUp confirmation modal. |
| `deadline_exceeded` | The extension skipped the request because `timeout_ms` had already passed. |
| `operation_failed` | The SketchUp or LayOut API raised. The operation was aborted, so the model is unchanged. `data.exception` holds the class name. |
| `internal_error` | A bug in the extension. |

Client-side only, never sent on the wire:

| Code | Meaning |
| --- | --- |
| `timeout` | No response before the deadline. |
| `connection_lost` | The connection closed while a request was pending. |
| `bridge_unavailable` | No runtime file, no listener, or the connection was refused. |

## 7. Methods (MVP baseline)

Only the bridge-level methods are fixed here. Tool methods are defined in M3 (SketchUp) and M4
(LayOut) tasks.

| Method | Idempotent | Params | Result |
| --- | --- | --- | --- |
| `bridge.hello` | yes | section 4 | section 4 |
| `bridge.ping` | yes | `{}` | `{"pong": true, "time": "<ISO 8601>"}` |

Each method definition in M3 and M4 must state:

- whether it is idempotent;
- whether it changes the model, and the name of its undo operation;
- whether it writes files, and so needs `overwrite`;
- whether it is destructive, and so needs `confirm`.

## 8. Timeouts and responsiveness

**Client:**
- The default request deadline is 30 s. A method may declare a longer default, for example PDF
  export.
- On timeout, the client fails the request with `timeout` and closes the connection, so a late
  response cannot be matched to the wrong request.

**Extension:**
- It must never block the SketchUp UI thread on I/O. It reads with non-blocking calls into a
  per-connection buffer and handles complete lines only.
- A partial line that does not complete within 5 s closes the connection.
- A client that sends nothing is kept connected (idle is allowed) and costs one non-blocking
  check per tick.
- Each timer tick processes at most one request, so the UI stays responsive between requests.

**OPEN:**
- TASK-8 exp 2: the timer interval (upstream used 100 ms), whether the timer callback runs on
  the main thread, and whether `read_nonblock` behaves as expected on Windows inside SketchUp.
- TASK-8 exp 4: how long a LayOut save or PDF export of the fixture takes. That sets the
  export deadline. Long operations still block SketchUp while they run, because the API is
  synchronous.

## 9. Idempotency and retries

- The client **never re-sends a request that may have reached the extension**, unless the
  method is declared idempotent (section 7).
- After `timeout` or `connection_lost`, a non-idempotent request returns an error whose
  `data.outcome` is `"unknown"`. The message tells the agent to check state, for example by
  listing scenes or files, before retrying.
- Connection setup failures that leave the bridge unreachable (`bridge_unavailable`: no
  runtime file, stale pid, connection refused) happen before any tool request is sent, so the
  client retries setup once. `auth_failed`, `busy` and `protocol_version_unsupported` are not
  retried: they need a human or a configuration change.
- During the handshake, an error response may carry the hello `id` or `null` (for example
  `busy`, sent before the request is read). The client treats any error response to the
  handshake as a handshake failure.

## 10. Versioning

- `protocol_version` is an integer, and this document is version 1. A breaking change
  increments it.
- Additive changes keep the version: new methods, new optional params, new result fields, new
  error codes. Peers ignore unknown fields.
- The extension rejects a client `protocol_version` it does not support with
  `protocol_version_unsupported`.

## 11. Local configuration (Windows 11)

The configuration directory is:

- `%APPDATA%\ArchitecturalMCP\` for user settings, which can roam;
- `%LOCALAPPDATA%\ArchitecturalMCP\` for runtime state, which must not roam.

The environment variable `ARCHMCP_CONFIG_DIR` overrides both, for tests and development. Both
the extension and the server honour it.

### 11.1 `config.json` (user-edited, optional)

| Key | Default | Meaning |
| --- | --- | --- |
| `bridge.port` | `0` | `0` means ephemeral. A fixed port is for debugging only. |
| `bridge.request_timeout_ms` | `30000` | The client's default deadline. |
| `eval_ruby.enabled` | `false` | Enables `eval.ruby` (ADR 0002 section 4). |
| `logging.level` | `"info"` | Log level for both sides. |

How `eval_ruby` is enforced:

- **Both sides read `eval_ruby.enabled` independently.** The Python server registers the
  `eval_ruby` MCP tool only when the key is `true`. The extension refuses `eval.ruby` with
  `eval_disabled` when it is `false`, whatever the client sends.
- When it is enabled, the extension shows a modal `UI.messagebox` with the full code and Yes/No
  buttons **on every call**. No configuration key disables the modal (ADR 0002). No returns
  `eval_rejected`.
- The modal blocks SketchUp until it is answered, and the request may hit the client deadline.
  The client uses a 5-minute deadline for `eval.ruby`.
- OPEN (TASK-8 exp 2): whether a modal opened from a timer callback behaves correctly.

### 11.2 `bridge.json` (runtime, written by the extension)

Location: `%LOCALAPPDATA%\ArchitecturalMCP\bridge.json`.

```json
{"protocol_version": 1, "port": 51234, "token": "<64 hex chars>", "pid": 12345, "started_at": "2026-12-06T12:00:00Z"}
```

- The extension writes the file when its bridge starts and deletes it on a clean stop.
- The extension writes the file atomically: it writes to a temp file, then renames it.
- The client treats a file whose `pid` is not running as stale and reports
  `bridge_unavailable`.
- OPEN: how the extension starts its bridge. Options are automatically on load or from a menu
  item (upstream used a menu). This is decided in TASK-20 or TASK-21.

## 12. Logging

- Both sides log the method, the id, the duration and the outcome code.
- Params and results are not logged at `info` level. At `debug` level they are logged, except
  the token, which is never logged.
- `eval.ruby` code is never logged at any level beyond its length.
- The Python server logs only to stderr, because stdout carries MCP JSON-RPC (TASK-7).

## 13. OPEN items summary

| Item | Resolved by |
| --- | --- |
| `TCPServer` plus `UI.start_timer` viability, callback thread, `read_nonblock` on Windows | TASK-8 exp 2 |
| Firewall prompt for a loopback listener in `SketchUp.exe` | TASK-8 exp 2 |
| Modal `UI.messagebox` from a timer callback | TASK-8 exp 2 |
| Duration of LayOut save and PDF export, which sets the export deadline | TASK-8 exp 4 |
| One undo step per named operation | TASK-8 exp 6 |
| Per-user ACL needed for `bridge.json` | TASK-21 |
| Bridge start: automatic or from a menu | TASK-20 / TASK-21 |
