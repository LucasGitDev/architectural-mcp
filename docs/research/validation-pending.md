# Pending Windows validation items

Every behaviour that only SketchUp or LayOut on Windows 11 can confirm is listed here when the
code or docs mark it UNVERIFIED (ADR 0002 section 7a). TASK-31 (validation pack 1) turns this
list into one ordered runbook. When an item is confirmed or refuted, move it to the results
document and update the UNVERIFIED marker at the source.

| ID | Item | Source | Check |
| --- | --- | --- | --- |
| V-001 | TASK-8 experiments 0 to 6 (fixture, environment, timer + TCP, LayOut lifecycle, MVP pipeline, references, undo) | `docs/research/task-8-runtime-runbook.md` | Run the runbook. |
| V-002 | `UI.start_timer` callbacks run on the main thread and keep firing at 0.1 s while a client is connected | `extension/architectural_mcp/bridge_server.rb`, `ui_timer.rb` | Start the bridge, connect the Python server, watch the console and the responsiveness. |
| V-003 | `accept_nonblock` and `read_nonblock` behave inside SketchUp 2025 on Windows as in MRI; an idle client does not freeze SketchUp | `bridge_server.rb`, `client_connection.rb` | Same session as V-002, with an idle client for 30 s. |
| V-004 | No Windows Defender Firewall prompt for the 127.0.0.1 listener in SketchUp.exe | `bridge_server.rb` | Record whether a prompt appears on the first bridge start. |
| V-005 | A modal `UI.messagebox` opened from a timer tick works, and re-entrant ticks are skipped | `bridge_server.rb` (re-entrancy guard) | TASK-8 experiment 2d; later the eval_ruby modal. |
| V-006 | `bridge.json` under `%LOCALAPPDATA%\ArchitecturalMCP` is readable only by the current user (default ACL) | `runtime_file.rb` | `icacls` on the file. |
| V-007 | The extension menu appears under Extensions > Architectural MCP; the bridge auto-starts on load; `puts` output reaches the Ruby Console | `extension/architectural_mcp/main.rb` | Install, start SketchUp, check menu and console. |
| V-008 | `AppObserver#onQuit` runs on quit and removes `bridge.json` | `main.rb` | Quit SketchUp, check the file is gone. |
| V-009 | Anonymous block forwarding (`&`) is supported by SketchUp 2025's embedded Ruby (3.2 assumed) | `ui_timer.rb` | Covered by V-007 (the extension loads). |
| V-010 | `pid_alive` on Windows (`OpenProcess`/`GetExitCodeProcess` via ctypes) detects a stale `bridge.json` | `src/architectural_mcp/bridge/config.py` | Kill SketchUp, start the Python server, expect `bridge_unavailable`. |
| V-011 | `Layout` available in SketchUp's Ruby; documents created, saved and exported with LayOut closed | `docs/architecture/layout-module.md` sections 1, 7 | TASK-8 exp 1, 3, 4. |
| V-012 | Bounds2d page units are inches; `scale = 1/N` means 1:N; export renders viewports without an explicit `render` | `layout-module.md` sections 5.3, 6, 7 | TASK-8 exp 4. |
| V-013 | `MCP Viewport` rectangle placeholder found and removed; custom-text auto-text fields filled via `custom_text=` | `layout-module.md` sections 5.2, 5.3 | Run `layout_create_sheets` on the example template (TASK-36). |
| V-014 | Behaviour when the output or template `.layout` is open in LayOut | `layout-module.md` section 8 | TASK-8 exp 3c. |
