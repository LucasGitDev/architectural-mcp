# Validation pack 1 (Windows 11, one session)

Follow this file top to bottom. Paste outputs into the marked slots and tick pass or fail. Do not
fix anything on Windows (see "If something fails"). Anything marked UNVERIFIED is an assumption
the pack itself tests or could not confirm.

- Machine: Windows 11, SketchUp 2025, LayOut 2025, Claude Code, Codex CLI.
- Scope: clean install, TASK-8 experiments, bridge end to end, SketchUp read-only MCP tools from
  Claude Code and Codex, final reset. LayOut MCP tools are not built yet (pack 2).
- Sources: `docs/windows-testing.md`, `docs/research/task-8-runtime-runbook.md`,
  `docs/research/validation-pending.md`.
- Version under test (`git rev-parse --short HEAD` on Windows; at writing, `main` was `d558e1a`):

```text
PASTE HERE
```

- Estimated time (UNVERIFIED): Part 0 10 min, A 25, B 60 to 90, C 25, D 60, E 25. Total about 3.5 h.
- Send back: this file filled in, plus the filled `docs/research/task-8-runtime-results.md`
  (Part B writes there directly). If a slot is too long, attach the raw text.

Conventions: PowerShell commands run in Windows PowerShell 5.1 (`powershell`), from
`C:\archmcp-exp\repo`. Ruby lines go in SketchUp's Ruby Console (Window > Ruby Console).
Paths use `%APPDATA%` and `%LOCALAPPDATA%`; in PowerShell write `$env:APPDATA`, `$env:LOCALAPPDATA`.
Plugins folder (UNVERIFIED, V-015): `%APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins`.

---

## Part 0: Preparation (before the session, 10 min)

Clone to `C:\archmcp-exp\repo` so the runbook commands work verbatim. If the repo is elsewhere,
copy it there.

```powershell
mkdir C:\archmcp-exp\out
git clone <your repository URL> C:\archmcp-exp\repo      # or: cd C:\archmcp-exp\repo; git pull
cd C:\archmcp-exp\repo
git rev-parse --short HEAD
git --version
uv --version
claude --version
codex --version
Get-ExecutionPolicy -List
Get-Process SketchUp, LayOut -ErrorAction SilentlyContinue
```

Close SketchUp and LayOut and any Claude Code or Codex session. If `uv` is missing, install it
from https://docs.astral.sh/uv/ (expected: `powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"`,
UNVERIFIED), open a new terminal and recheck. Covers V-022 (uv present) and context for V-019.

```text
PASTE HERE
```
☐ pass ☐ fail

---

## Part A: Clean install (25 min)

All scripts: `powershell -ExecutionPolicy Bypass -File scripts\windows\<name>.ps1 [flags]`.
Flags that exist: install-dev `-RepoDir -PluginsDir -Rbz -RegisterClaude -RegisterCodex -Force`;
reset-dev `-KeepConfig -KeepVenv -ExperimentsOutDir -PluginsDir -RepoDir -Force`; status `-RepoDir -PluginsDir`.

**A1. Process names and refusal (V-016).** Start SketchUp and LayOut (any state). Then:

```powershell
Get-Process SketchUp, LayOut
powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
```
Expected: both processes listed; reset stops with "SketchUp or LayOut is running: ..." and removes nothing.
Close both apps.

```text
PASTE HERE
```
☐ pass ☐ fail

**A2. Reset, twice (V-021 idempotence).** Run `reset-dev.ps1` two times. Expected: first run prints
each path with removed or absent; second run changes nothing, no error; final summary line each time.

```text
PASTE HERE (second run is enough; add the first if it failed)
```
☐ pass ☐ fail

**A3. `-KeepConfig` (V-021).** Create a harmless config, reset with `-KeepConfig`, check it survives:

```powershell
New-Item -ItemType Directory -Force "$env:APPDATA\ArchitecturalMCP" | Out-Null
[System.IO.File]::WriteAllText("$env:APPDATA\ArchitecturalMCP\config.json", '{"bridge":{"port":0}}')
powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1 -KeepConfig
Test-Path "$env:APPDATA\ArchitecturalMCP\config.json"
```
Expected: `True`, and the script says "Your config was kept". Then run `reset-dev.ps1` (no flag) and
check `Test-Path` is now `False`.

```text
PASTE HERE
```
☐ pass ☐ fail

**A4. Install with both registrations, twice (V-015, V-017, V-018, V-019, V-021).**

```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterClaude -RegisterCodex
powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterClaude -RegisterCodex
```
Expected: `uv sync` ok; COPY lines into the Plugins folder; `build_info.json` written; Claude Code
registered; Codex registered (if `codex mcp remove` is unavailable the script says so and continues);
"Done. Extension version X, commit <7 chars>". The second run ends in the same state. If the Plugins
folder differs from the default, note the real path (V-015).

```text
PASTE HERE (second run output; add the first if it failed)
```
☐ pass ☐ fail

**A5. Status.**

```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows\status.ps1
```
Expected: SketchUp and LayOut "Not running"; loader and folder present; `build_info.json` commit equals
Part header commit; bridge.json absent; config absent, eval_ruby disabled; `.venv` present; uv version;
"Claude Code: registered"; "Codex: registered". Optional (V-021, PowerShell 7): if `pwsh` exists, run the same
with `pwsh -ExecutionPolicy Bypass -File scripts\windows\status.ps1` and note differences.

```text
PASTE HERE
```
☐ pass ☐ fail

**A6. First SketchUp start (V-004, V-007, V-009, V-015).** Start SketchUp (new empty model is fine).
Observe: any Windows Defender Firewall prompt (record text and answer; none is expected); menu
Extensions > Architectural MCP with Start bridge, Stop bridge, Bridge status; the Ruby Console shows
`Architectural MCP [info] bridge listening on 127.0.0.1:<port>`; click Bridge status and read
`version ..., commit ..., bridge running`. Then, in PowerShell: `Get-Content "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json"`
and paste it with the token value replaced by `REDACTED`. Leave SketchUp running for Part B.

```text
PASTE HERE (console lines, firewall yes/no, menu present yes/no, bridge.json with token redacted)
```
☐ pass ☐ fail

---

## Part B: TASK-8 experiments (60 to 90 min)

Do not copy procedures here. Run each experiment exactly as written in
`docs/research/task-8-runtime-runbook.md`, in this order, and fill its row(s) in
`docs/research/task-8-runtime-results.md` (Observed result + Status) and the console block in the runbook.
Everything is already at `C:/archmcp-exp/repo` and `C:/archmcp-exp/out`.

| Order | Experiment | File to run | Result rows | Covers |
| --- | --- | --- | --- | --- |
| B0 | 0 fixture (File > New, delete scale figure first) | `experiments/fixture/generate_fixture.rb` | row 0 | V-001 |
| B1 | 1 environment | `experiments/sketchup/01_environment.rb` | 1a, 1b | V-001, V-011 |
| B2 | 2 bridge viability | `experiments/sketchup/02_bridge_timer_tcp.rb` | 2a to 2e | V-001, V-005 (2d), V-004 (2e) |
| B3 | 3 LayOut lifecycle (LayOut closed for 3a/3b) | `experiments/layout/03_document_lifecycle.rb` | 3a, 3b, 3c | V-001, V-011, V-014 |
| B4 | 4 MVP pipeline | `experiments/layout/04_mvp_pipeline.rb` | 4a, 4b, 4c | V-001, V-011, V-012 |
| B5 | 5 reference update (replaces the open model; save first) | `experiments/layout/05_model_reference_update.rb` | 5 | V-001 |
| B6 | 6 undo (only on `archmcp_exp_06_undo_copy.skp`) | `experiments/sketchup/06_undo_operation.rb` | 6 | V-001 |

Ordering constraints:
- B0 first. B4 and B5 need the fixture; B5 needs B4's `.layout`. B6 needs a copy of the fixture made in Explorer.
- Before B2: Extensions > Architectural MCP > Stop bridge. Precaution only (UNVERIFIED that anything
  clashes): the extension bridge uses a dynamic port (config `bridge.port` 0) and experiment 2 uses fixed port
  47831, and experiment 2 does not touch `bridge.json`, so no clash is expected; stopping it keeps timers separate
  and lets B2 measure responsiveness alone. After B2 step 6 run Start bridge again (or restart SketchUp).
- Experiment 2e and the A6 firewall check are the same V-004 question; record both.
- LayOut must be closed for B3 (3a/3b), B4 and B5; B3 step 3c opens it, close it afterwards.

Final check for Part B: `docs/research/task-8-runtime-results.md` has no `_pending_` row left except
ones you could not run (write why).

```text
PASTE HERE (anything not written in the two files, e.g. firewall text; or "all in the files")
```
☐ pass ☐ fail

---

## Part C: Bridge end to end (25 min)

Use Claude Code started from the repo (`cd C:\archmcp-exp\repo; claude`). Check `/mcp` shows `architectural-mcp` connected.
Tool prompt template: "Call the architectural-mcp tool `<name>` and show the raw JSON result, unchanged."

**C1. Start with the fixture.** Quit SketchUp (File > Exit), start it, File > Open
`C:\archmcp-exp\out\archmcp_exp_fixture.skp`. Confirm the Ruby Console shows the bridge started and
Bridge status prints commit X.

**C2. bridge.json permissions (V-006).**
```powershell
Get-Content "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json"   # redact the token
icacls "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json"
```
Expected: JSON with protocol_version, port, token, pid, started_at; ACL lists only your user, SYSTEM and
Administrators (default inherited ACL; UNVERIFIED that this is acceptable, record it).

```text
PASTE HERE
```
☐ pass ☐ fail

**C3. Commit equality (V-002, V-020).** In Claude Code, call `server_info`, then `sketchup_get_model_info`
(this opens the bridge connection). Compare `commit` from server_info with the Bridge status commit and with
the Part header. All three must be equal, `dirty` false. Look for a `WARNING` about a version or commit mismatch
in the client's MCP log (Claude Code: start with `claude --debug` and read the log it names; UNVERIFIED location).
No warning expected.

```text
PASTE HERE (server_info JSON, Bridge status line, warning present yes/no or "log not found")
```
☐ pass ☐ fail

**C4. Idle responsiveness (V-002, V-003).** With the connection open from C3, do nothing in the client for 30 s
while you orbit, zoom and open menus in SketchUp. Then call `sketchup_get_model_info` again. Expected: no
stutter or freeze in SketchUp, the second call answers within a few seconds, no errors in the Ruby Console.

```text
PASTE HERE (stutter yes/no, reply time, console errors)
```
☐ pass ☐ fail

**C5. Quit removes bridge.json (V-008).** File > Exit SketchUp. Then
`Test-Path "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json"` must print `False`. In Claude Code call
`sketchup_get_model_info`: expected error code `bridge_unavailable`.

```text
PASTE HERE
```
☐ pass ☐ fail

**C6. Stale file (V-010).** Start SketchUp, confirm bridge.json exists, then kill it:
`Stop-Process -Name SketchUp -Force` (do not use File > Exit). Then:
```powershell
Test-Path "$env:LOCALAPPDATA\ArchitecturalMCP\bridge.json"      # expected True (stale)
powershell -ExecutionPolicy Bypass -File scripts\windows\status.ps1
```
Expected: status says "NOT running: stale file". In Claude Code call `sketchup_get_model_info`: expected
`bridge_unavailable` mentioning a stale file / process not running. Then start SketchUp, reopen the fixture,
and call `sketchup_get_model_info` again: expected success (reconnect; if not, restart Claude Code and note it).

```text
PASTE HERE
```
☐ pass ☐ fail

**C7. Missing build_info (V-020).** Quit SketchUp. Delete
`%APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins\architectural_mcp\build_info.json`. Restart Claude Code,
start SketchUp, reopen the fixture, click Bridge status (expected `commit unknown`), call `sketchup_get_model_info`
and look for a mismatch WARNING in the client log (expected, UNVERIFIED location). Then quit SketchUp and restore:
`powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterClaude -RegisterCodex`, and start
SketchUp again with the fixture for Part D.

```text
PASTE HERE
```
☐ pass ☐ fail

---

## Part D: SketchUp read-only tools (60 min)

Fixture facts (from `experiments/fixture/generate_fixture.rb`): six top-level groups (wall_south,
wall_north, wall_west, wall_east, door, window) plus one section plane; box extents in metres x 0 to 8,
y 0 to 6.05, z 0 to 3; scenes `Plan`, `Elevation`, `Section`, all orthographic; one tag, the default
`Untagged`. Values marked UNVERIFIED depend on SketchUp behaviour; record what you see.

Prompt template (use it for every call; replace NAME and args):
`Use the architectural-mcp tool NAME (args) once. Return the raw JSON result or the raw error, with no summary.`

### D1. Claude Code (from `C:\archmcp-exp\repo`)

**D1.1 Tool list; eval_ruby absent.** Prompt: `List the exact names of every tool provided by the architectural-mcp server.`
Also run `/mcp`. Expected exactly: `server_info`, `sketchup_get_model_info`, `sketchup_list_scenes`,
`sketchup_list_tags`, `sketchup_get_selection`, `sketchup_get_entity`. `eval_ruby` must NOT appear
(confirm `%APPDATA%\ArchitecturalMCP\config.json` does not exist or has no `eval_ruby.enabled: true`).

```text
PASTE HERE
```
☐ pass ☐ fail

**D1.2 `server_info`.** Expected `{name: "architectural-mcp", version, commit: <header commit>, dirty: false, protocol: "mcp"}`.

```text
PASTE HERE
```
☐ pass ☐ fail

**D1.3 `sketchup_get_model_info`, three states (V-024).**
- (a) Unsaved, empty: File > New with a millimetre template, Edit > Select All, Delete. Expected: `path` "", `entities` 0,
  `bounds_m` null, `scenes` 0, `modified` (record: never-saved value is UNVERIFIED), `length_unit` "millimeters" (or as
  the template). Repeat once with a metre template; expect "meters". Record `length_precision` and `sketchup_version`.
- (b) Saved fixture: File > Open `archmcp_exp_fixture.skp`. Expected: `path` ends `archmcp_exp_fixture.skp`, `modified` false,
  `entities` 7 (6 groups + section plane; UNVERIFIED), `scenes` 3, `tags` 1, `bounds_m` min about (0,0,0), max about (8, 6.05, 3)
  (UNVERIFIED: section plane may widen it).
- (c) Modified: in the fixture draw one line with the Line tool, do not save. Expected `modified` true, `entities` 8.
  Then Ctrl+Z (state becomes unmodified again; record). Do not save the fixture.

```text
PASTE HERE (three JSON results, labelled a, b, c)
```
☐ pass ☐ fail

**D1.4 Fixture scenes (V-025, V-028 partial, V-029).** Reopen the fixture (discard changes), call `sketchup_list_scenes`.
Expected `scenes` in this order with `index` 1, 2, 3:
| index | name | perspective | direction (x, y, z) | kind | section_planes_saved / section_active | hidden_tags |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Plan | false | (0, 0, -1) | plan | false / false | [] |
| 2 | Elevation | false | (0, 1, 0) | elevation | false / false | [] |
| 3 | Section | false | (-1, 0, 0) | section | true / true | [] |
`stores_camera` true for all. `selected_index`: record (UNVERIFIED). Compare each `kind`, order and section state with the
Scenes panel by eye (V-029, V-025). Eye and target may differ from the generator because `zoom_extents` runs after the
camera is set; direction is what matters.

```text
PASTE HERE
```
☐ pass ☐ fail

**D1.5 Working copy (modifications happen only here).** In the fixture: File > Save As
`C:\archmcp-exp\out\archmcp_exp_pack1_work.skp`. Then, in the copy:
1. Tags panel: add tag `Pack1Tag`; add folder `Pack1Folder`, inside it folder `Sub`, inside it tag `Pack1TagNested`.
2. Assign `Pack1Tag` to the south wall group (select it, Entity Info > Tag).
3. Scene `Elevation`: select it, untick `Pack1Tag` visibility in Tags panel, Scenes panel > Update (Visible tags checked), then click scene `Plan`.
4. Add scene `Pack1NoCamera`: change the view, Scenes panel > Add scene, then in Scene properties untick Camera location,
   change the view again and Update.
5. Right-click the east wall group > Make Component, name `Pack1Comp`.
6. File > Save (this is the copy).

**D1.6 `sketchup_list_tags` (V-030).** Expected `tags` contains: `Untagged` (visible true, folder null), `Pack1Tag`
(visible true, folder null), `Pack1TagNested` (folder `Pack1Folder/Sub`). Order is model order. Compare with Tags panel.

```text
PASTE HERE
```
☐ pass ☐ fail

**D1.7 `sketchup_list_scenes` on the working copy (V-026, V-027, V-028).** Expected 4 scenes, same order as the Scenes panel
(Plan, Elevation, Section, Pack1NoCamera, index 1 to 4). `Elevation.hidden_tags` = `["Pack1Tag"]`; others `[]`. For
`Pack1NoCamera` (`stores_camera` false) record `camera` and say whether it equals the current view or an old one
(UNVERIFIED, expected to be a non-stored value).

```text
PASTE HERE
```
☐ pass ☐ fail

**D1.8 `sketchup_get_selection` with 0, 1 and several (V-032).**
- 0: Edit > Select None. Expected `count` 0, `truncated` false, `entities` [].
- 1: click the south wall. Expected `count` 1; entity `type` "Group", `tag` "Pack1Tag", `name` (string or null), `persistent_id`
  integer, `bounds_m` min about (0,0,0) max about (8,0.2,3). Note the persistent_id.
- several: select west wall, north wall and the component (east wall). Expected `count` 3, types `Group`, `Group`,
  `ComponentInstance`, `tag` "Untagged" (or null; record), `truncated` false. Note the component's persistent_id.

```text
PASTE HERE (three results)
```
☐ pass ☐ fail

**D1.9 `sketchup_get_entity` (V-031, V-032, V-033).**
- With the south wall id: expected same fields as the selection plus `definition_name` (a group definition name, record it)
  and `material` null (no error).
- With the component id: `type` "ComponentInstance", `definition_name` "Pack1Comp", `material` null, `bounds_m` set.
- With `999999999`: expected error code `not_found` with `data.persistent_id` 999999999.
- With `0`: expected `invalid_params` raised by the server (persistent_id must be a positive integer).

```text
PASTE HERE
```
☐ pass ☐ fail

### D2. Codex (TASK-27)

Start `codex` (any folder; registration is global, UNVERIFIED). Check `/mcp` or `codex mcp list` shows `architectural-mcp`.
SketchUp stays on the saved working copy (reopen it if needed; Select None first). Use the same prompt template.

| Step | Prompt target | Expected (same as Claude Code) | Slot |
| --- | --- | --- | --- |
| D2.1 | list all tool names | the six tools of D1.1; no `eval_ruby` | below |
| D2.2 | `server_info` | commit equal to header | below |
| D2.3 | `sketchup_get_model_info` | path ends `archmcp_exp_pack1_work.skp`, `modified` false, `scenes` 4, `tags` 3 (Untagged, Pack1Tag, Pack1TagNested; UNVERIFIED whether folders count, record) | below |
| D2.4 | `sketchup_list_scenes` | as D1.7 | below |
| D2.5 | `sketchup_list_tags` | as D1.6 | below |
| D2.6 | `sketchup_get_selection` with 0, then 1 (south wall), then 3 selected | as D1.8 | below |
| D2.7 | `sketchup_get_entity` with the south wall id, then `999999999` | entity as D1.9; `not_found` | below |

```text
PASTE HERE (label each step D2.1 to D2.7; note any difference from Claude Code)
```
☐ pass ☐ fail

### D3. More than 500 selected (V-033, Claude Code)

In the working copy (do not save afterwards). Ruby Console, UNVERIFIED snippet (adds 520 construction points and selects them):
```ruby
m = Sketchup.active_model
m.start_operation('pack1 many', true)
520.times { |i| m.entities.add_cpoint(Geom::Point3d.new(i * 10.mm, 0, 5.m)) }
m.commit_operation
m.selection.clear
m.selection.add(m.entities.to_a.last(520))
puts m.selection.size
```
Call `sketchup_get_selection`. Expected: `count` 520, `truncated` true, `entities` has exactly 500 items. Also record whether the
call raised an error because construction points lack `name` (V-032). Then File > Exit and discard changes. If the snippet
fails, instead draw a circle with 600 segments (type `600s` after picking the Circle tool), Select All, and call again.

```text
PASTE HERE
```
☐ pass ☐ fail

---

## Part E: Final reset (25 min)

Close SketchUp, LayOut, Claude Code and Codex.

**E1. Package install and reset (V-020, V-023).**
```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -Rbz
uv run python scripts\build_rbz.py
```
Expected: reset clean; install `-Rbz` copies nothing and (first time) warns that no `.rbz` exists; build writes
`build\architectural_mcp-<version>.rbz`. Start SketchUp, Extensions > Extension Manager > Install Extension, pick
that `.rbz`, restart SketchUp if asked. Check: the files appear in the same Plugins folder as before (V-023);
menu present; Bridge status commit equals the header commit (the `.rbz` carries its own `build_info.json`, V-020).
Close SketchUp.

```text
PASTE HERE
```
☐ pass ☐ fail

**E2. Final reset (twice) and status.**
```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1
powershell -ExecutionPolicy Bypass -File scripts\windows\status.ps1
claude mcp get architectural-mcp
codex mcp list
```
Expected: second reset changes nothing; status shows loader and folder absent, bridge.json absent, config absent, `.venv` absent,
Claude Code and Codex "not registered"; `claude mcp get` fails; `codex mcp list` does not list `architectural-mcp`.
Outputs of `C:\archmcp-exp\out` are left in place (optional cleanup: add `-ExperimentsOutDir C:\archmcp-exp\out`).

```text
PASTE HERE
```
☐ pass ☐ fail

**E3. No stale entry (V-023).** Start SketchUp. Expected: no Extensions > Architectural MCP menu; Extension Manager has no
Architectural MCP entry. Close SketchUp.

```text
PASTE HERE
```
☐ pass ☐ fail

---

## Coverage table

Every V-ID in `docs/research/validation-pending.md` and the step that checks it (33 of 33).

| V-ID | Step | V-ID | Step |
| --- | --- | --- | --- |
| V-001 | B0 to B6 | V-018 | A4, A5, E2 |
| V-002 | C3, C4 | V-019 | Part 0 (policy), A1 to A5, E1, E2 |
| V-003 | C4 | V-020 | C3, C7, E1 |
| V-004 | A6, B2 (2e) | V-021 | A2 to A5, E2 (second runs, `-KeepConfig`, optional pwsh 7) |
| V-005 | B2 (2d) | V-022 | Part 0, D1.2 (uv found from the client) |
| V-006 | C2 | V-023 | E1, E3 |
| V-007 | A6 | V-024 | D1.3 |
| V-008 | C5 | V-025 | D1.4 |
| V-009 | A6 (extension loads) | V-026 | D1.5, D1.7 |
| V-010 | C6 | V-027 | D1.5, D1.7 |
| V-011 | B1, B3, B4 | V-028 | D1.4, D1.7 (order only); full check deferred to pack 2 (needs `layout_create_sheets`) |
| V-012 | B4 | V-029 | D1.4 |
| V-013 | Deferred to pack 2 (needs `layout_create_sheets`, TASK-36; tool not built) | V-030 | D1.6 |
| V-014 | B3 (3c) | V-031 | D1.9 |
| V-015 | A4, A6 | V-032 | D1.8, D1.9, D3 |
| V-016 | A1 | V-033 | D1.9 (not_found), D3 (over 500) |
| V-017 | A4, A5, E2 | | |

Two items are only partly checkable now because they need LayOut tools: V-013 (pack 2 only) and the full form of V-028.

---

## If something fails

- Do not fix, edit scripts or retry creatively on Windows. Note the step ID, paste the exact error text (and the Ruby
  Console or client log if relevant), tick fail, and continue with the next independent step.
- Blocking steps:
  - A4 (install) or A6 (extension does not load) blocks C, D and E1. Still run B (experiments need only SketchUp and the repo),
    then E2.
  - A6 failing only on the firewall or menu text does not block; record it.
  - B0 (fixture) blocks B4, B5, B6 and C1 onward (use any saved model instead for C and D and say so; scene and entity
    expectations will then not match).
  - C3 failing (no connection, `bridge_unavailable` with SketchUp running) blocks D1 and D2. Run C5 and C6 if possible,
    then go to E.
  - B2 or B3 failing does not block other steps.
  - A client that does not start (Claude Code or Codex) blocks only its own part of D.
- If SketchUp becomes unresponsive, note when, kill it, and run E2 only after the remaining steps.
- Always run Part E2 last, even after failures, so the machine is left clean.

---

## Notes

- The `-Rbz` build runs as `make rbz` in the devcontainer, or `uv run python scripts\build_rbz.py`
  from the repo folder on Windows (`install-dev.ps1` prints the `--directory` form; equivalent).
- V-013 and the full V-028 cannot be checked in pack 1 (LayOut tools not built); deferred to pack 2.
