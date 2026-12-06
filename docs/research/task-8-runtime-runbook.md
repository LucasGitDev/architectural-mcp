# TASK-8 runtime runbook

Status: scripts written and statically checked in the dev container. No experiment has been run yet.
Each experiment below has `Result: _pending_` until the project owner runs it on Windows 11.

Scripts: `experiments/` (see `experiments/README.md`). Inputs to the decisions: ADR 0002, `docs/research/layout-api-survey.md`.

## Prerequisites

- Windows 11 with **SketchUp 2025** and **LayOut 2025** installed. Both must be the 2025 versions.
- A scratch folder, for example `C:/archmcp-exp/out/`. Create it before the first run. Use forward slashes in console calls.
- The repository copied to Windows, for example `C:/archmcp-exp/repo/`, so that `experiments/` can be loaded.
- Open the Ruby Console: in SketchUp, **Window > Ruby Console**.
- Each experiment prints `RESULT` lines and `ERROR` lines. Copy the full console output into the block under each experiment.
- Windows Firewall may prompt once for experiment 2. Record the answer.

## Safety

- Every script writes only new files, named `archmcp_exp_*`, into the scratch folder.
- The scripts refuse to overwrite an existing file.
- The only overwrite is in experiment 3c: LayOut `save` to the file that experiment 3a created in the same run set.
- No script saves the model you are working on, except the fixture in experiment 0, which saves a new file.
- Experiment 6 edits the active model, so run it only on a copy of the fixture.
- Experiment 5 opens a copy of the fixture with `Sketchup.open_file`. On Windows this replaces the current model in the SketchUp window, so save your work first and reopen your model afterwards.

---

## Experiment 0: fixture model

**Objective.** Build a reproducible model (four walls, a door, a window) with Plan, Elevation and Section scenes, and save it as a new `.skp`.

**Preconditions.**
- SketchUp is open with an **empty, unsaved** model: **File > New**, then **Edit > Select All** and **Delete** to remove the template's scale figure.
- `C:/archmcp-exp/out/archmcp_exp_fixture.skp` does not exist.

**Exact steps.**
1. Confirm that the model is empty and unsaved (the title bar shows no file name, and the scale figure is deleted).
2. In **Window > Ruby Console**, run:
   ```ruby
   load 'C:/archmcp-exp/repo/experiments/fixture/generate_fixture.rb'
   ArchMcpExperiments::Fixture.run('C:/archmcp-exp/out')
   ```
3. Check the console for `RESULT fixture_saved=true` and no `ERROR` lines.

**What to observe.**
- The model shows four walls, a door on the south side and a window on the north side.
- The Scenes tab lists `Plan`, `Elevation` and `Section`.
- The model title is now `archmcp_exp_fixture.skp`.
- If the model is not empty, the script raises before changing anything. Use **File > New** and run again.

Result: _pending_

Status: UNVERIFIED

Console output:

```text

```

---

## Experiment 1: environment

**Objective.** Record SketchUp and Ruby versions and platform, and whether the LayOut API is defined in the SketchUp Ruby Console.

**Preconditions.** SketchUp 2025 is running. Any model may be open. The script is read-only.

**Exact steps.**
1. In the Ruby Console, run:
   ```ruby
   load 'C:/archmcp-exp/repo/experiments/sketchup/01_environment.rb'
   ArchMcpExperiments::Environment.run
   ```
2. Copy the `RESULT` lines.

**What to observe.**
- `sketchup_version` (expected 2025.x), `sketchup_version_number`, `ruby_version`, `ruby_platform`.
- `layout_defined=true` means the `Layout` module is loaded in this SketchUp process. `false` means the LayOut API is not available from the SketchUp console.
- `layout_document_defined`, `send_to_layout_defined`, `main_thread`.

Result: _pending_

Status: UNVERIFIED

Console output:

```text

```

---

## Experiment 2: bridge viability (TCP polled by UI timer)

**Objective.** Check the bridge design in `docs/architecture/bridge-protocol.md`: a loopback TCP listener polled by `UI.start_timer` (0.1 s, repeating) that never waits on I/O, keeps a persistent connection, tolerates an idle client, and can open a modal dialog from the timer callback (needed for the `eval_ruby` confirmation, ADR 0002).

**Preconditions.**
- SketchUp 2025 is open. Any model may be open.
- Port `47831` on `127.0.0.1` is free.
- A second window of PowerShell is available on the same Windows machine.

**Exact steps.**
1. In the Ruby Console, run:
   ```ruby
   load 'C:/archmcp-exp/repo/experiments/sketchup/02_bridge_timer_tcp.rb'
   ArchMcpExperiments::BridgeTimerTcp.start
   ```
   Expect `RESULT bridge_started=true`, then `RESULT main_thread_in_timer=...` on the first tick.
2. **2a/2b, persistent connection.** In PowerShell, run these lines one by one. Each `ReadLine()` must print one JSON reply with the same `id`:
   ```powershell
   $c = New-Object System.Net.Sockets.TcpClient('127.0.0.1', 47831)
   $s = $c.GetStream(); $w = New-Object System.IO.StreamWriter($s); $w.AutoFlush = $true
   $r = New-Object System.IO.StreamReader($s)
   $w.WriteLine('{"id":1,"method":"echo","params":{"x":1}}'); $r.ReadLine()
   $w.WriteLine('{"id":"two","method":"echo","params":{}}'); $r.ReadLine()
   $w.WriteLine('not json'); $r.ReadLine()
   ```
   Expected: `{"id":1,"result":{"echo":{"x":1}},"main_thread":...}`, then the `"two"` reply, then `{"id":null,"error":{"code":"parse_error",...}}`.
3. **2d, modal from the timer.** In the same PowerShell session:
   ```powershell
   $w.WriteLine('{"id":3,"method":"modal","params":{}}'); $r.ReadLine()
   ```
   A Yes/No dialog appears in SketchUp. Wait about 5 s before answering **Yes**. The reply must be `{"id":3,"result":{"modal_answer":"yes"},...}`. Count the dialogs that appear (expected: exactly one), and note whether `RESULT reentrant_tick=true` lines show in the console while the dialog is open. Then run `$c.Close()`.
4. **2c, idle client.** In PowerShell, run `$c = New-Object System.Net.Sockets.TcpClient('127.0.0.1', 47831); Start-Sleep 30; $c.Close()`. During those 30 s, orbit the model and open menus in SketchUp. Note any stutter or freeze.
5. In the Ruby Console, run `ArchMcpExperiments::BridgeTimerTcp.stop`. Expect `RESULT bridge_stopped=true`.
6. Repeat the first PowerShell `TcpClient` line. It must fail with a connection error, which shows the port is released.

**What to observe.**
- **2e:** did a Windows Firewall prompt appear at step 1 or 2? If yes, record its text, the answer given, and whether requests still work.
- `main_thread_in_timer`: true or false.
- Whether SketchUp stays responsive in steps 2 to 4, and whether replies arrive within about 0.1 to 0.3 s.
- The number of dialogs in step 3, the `reentrant_tick` lines, and the reply.
- Every `ERROR` line, verbatim.

Result: _pending_

Status: UNVERIFIED

Console output:

```text

```

---

## Experiment 3: LayOut document lifecycle

**Objective.** Check create, save, open and resave of `.layout` files with LayOut closed (3a, 3b), and open and save while the file is open in the LayOut application (3c).

**Preconditions.**
- LayOut 2025 is **closed** for 3a and 3b.
- `C:/archmcp-exp/out/` exists.
- For 3c only: `archmcp_exp_03a_new.layout` must exist and is open in LayOut.
- A template is optional. Use one only if you have a `.layout` file with your title block.

**Exact steps (3a, 3b).**
1. Close LayOut.
2. In the Ruby Console, run:
   ```ruby
   load 'C:/archmcp-exp/repo/experiments/layout/03_document_lifecycle.rb'
   ArchMcpExperiments::DocumentLifecycle.run('C:/archmcp-exp/out')
   ```
   To use a template, pass it as the second argument: `run('C:/archmcp-exp/out', 'C:/archmcp-exp/template.layout')`.
3. Check the results: `archmcp_exp_03a_new.layout` and `archmcp_exp_03b_resaved.layout` exist in the output folder.

**Exact steps (3c).**
4. Double-click `C:/archmcp-exp/out/archmcp_exp_03a_new.layout` to open it in LayOut. Leave LayOut open and do not edit the document.
5. In the Ruby Console, run:
   ```ruby
   ArchMcpExperiments::DocumentLifecycle.run_while_open('C:/archmcp-exp/out')
   ```
6. Copy every `ERROR` line exactly. Note any LayOut dialog (for example, a file-in-use or conflict warning) and its text.
7. Close LayOut, and record whether the 3c saves produced files: `archmcp_exp_03c_new_path.layout`.

**What to observe.**
- Does `Layout::Document.open` work while the file is open in LayOut?
- Does `save` to the same path succeed, fail, or silently corrupt the file? Compare the LayOut window after the call.
- Does the new-path save succeed while LayOut is open?

Result: _pending_

Status: UNVERIFIED

Console output:

```text

```

---

## Experiment 4: MVP pipeline (model to layout to PDF)

**Objective.** From the fixture `.skp`, build a new `.layout` with one SketchUp viewport per scene (current scene, orthographic, scale), a title, save it, and export a PDF.

**Preconditions.**
- Experiment 0 completed: `C:/archmcp-exp/out/archmcp_exp_fixture.skp` exists.
- LayOut is **closed** (the script does not need the LayOut window).
- `archmcp_exp_04_mvp.layout` and `archmcp_exp_04_mvp.pdf` do not exist yet.

**Exact steps.**
1. In the Ruby Console, run:
   ```ruby
   load 'C:/archmcp-exp/repo/experiments/layout/04_mvp_pipeline.rb'
   ArchMcpExperiments::MvpPipeline.run('C:/archmcp-exp/out', 'C:/archmcp-exp/out/archmcp_exp_fixture.skp')
   ```
2. Check the console: `RESULT scene_count=4` (LayOut's default scene plus Plan, Elevation, Section), two `RESULT viewport` lines per model scene, `RESULT pdf_exists=true`.
3. Open `archmcp_exp_04_mvp.pdf` in a PDF viewer. Note the page count, the viewport content, and the title.
4. Optionally open `archmcp_exp_04_mvp.layout` in LayOut and compare the viewports with the PDF.

**What to observe.**
- Whether each viewport shows the intended scene (Plan from above, Elevation and Section orthographic).
- The `RESULT paper_width` and `paper_height` values. PageInfo reports inches per the docs, so compare them with the paper size shown in LayOut (**File > Document Setup > Paper**). This checks the unit assumption for viewport bounds.
- The viewport scale on paper. `SCALE = 0.01` is assumed to mean 1:100 (NOT VERIFIED). In LayOut, select a viewport and read the scale in the SketchUp Model panel. Record it.
- `camera_modified` for each viewport. It should be `false`: the script keeps the scene's own camera.
- The scene list: index 0 is LayOut's default "Last saved SketchUp View", which the script skips. `scene_count` therefore includes it (expected 4: default plus 3 scenes), and the PDF should have 3 pages.
- Whether the PDF has the expected number of pages.
- The `seconds=` value on the `04_save_layout` and `04_export_pdf` lines (sets the bridge export deadline). Note whether SketchUp was unresponsive during those steps.

Result: _pending_

Status: UNVERIFIED

Console output:

```text

```

---

## Experiment 5: SketchUp reference update after a source change

**Objective.** Check `render_needed?` and `render` for `Layout::SketchUpModel` viewports before and after the `.skp` changes, and check how a new layout reacts to a changed copy.

**Preconditions.**
- Experiments 0 and 4 completed.
- LayOut is **closed**.
- None of the `archmcp_exp_05_*` files exist.

**Exact steps.**
1. In the Ruby Console, run:
   ```ruby
   load 'C:/archmcp-exp/repo/experiments/layout/05_model_reference_update.rb'
   ArchMcpExperiments::ModelReferenceUpdate.run(
     'C:/archmcp-exp/out',
     'C:/archmcp-exp/out/archmcp_exp_04_mvp.layout',
     'C:/archmcp-exp/out/archmcp_exp_fixture.skp'
   )
   ```
   This opens the changed copy with `Sketchup.open_file`. On Windows it replaces the current model; if SketchUp asks to save the current model, record the prompt and answer as appropriate.
2. Look at the copy: it has a new square group 2 m west of the origin.
3. Reopen your own model afterwards if you need it.
4. Copy the `RESULT` and `ERROR` lines.
5. Open `C:/archmcp-exp/out/archmcp_exp_05_ref_changed.layout` in LayOut and check that the new viewport shows the added square after render.

**What to observe.**
- `before_change_viewport=0 render_needed=...` and the result of the render call.
- `after_change_viewport=0 render_needed=...` for the viewport that references the changed copy, and whether it renders the square.
- Any ERROR line, verbatim.

Result: _pending_

Status: UNVERIFIED

Console output:

```text

```

---

## Experiment 6: one operation is one undo step

**Objective.** Check that the edit in `start_operation` / `commit_operation` is reverted by exactly one Ctrl+Z.

**Preconditions.**
- SketchUp 2025 is open on a **copy** of the fixture. Do not use your own model.
- Make the copy in Windows Explorer: copy `C:/archmcp-exp/out/archmcp_exp_fixture.skp` to `C:/archmcp-exp/out/archmcp_exp_06_undo_copy.skp`. Then **File > Open** the copy.

**Exact steps.**
1. In the Ruby Console, run:
   ```ruby
   load 'C:/archmcp-exp/repo/experiments/sketchup/06_undo_operation.rb'
   ArchMcpExperiments::UndoOperation.run
   ```
2. Check `RESULT marker_added=true` and see the new 1 m cube at the origin.
3. Press **Ctrl+Z once**.
4. Observe: is the cube gone, and did anything else change (scenes, camera, other geometry)?
5. Do not save the model.

**What to observe.**
- Whether a single Ctrl+Z removes exactly the marker.
- Whether the Edit menu shows the operation name `ArchMCP Exp Undo Probe` before the undo.

Result: _pending_

Status: UNVERIFIED

Console output:

```text

```

---

## API references

Verification was done on 2026-12-06 against the official reference pages on ruby.sketchup.com. "VERIFIED" means the signature and version tag were confirmed on the page. "NOT VERIFIED" means the page does not confirm the item, or the behaviour depends on a runtime test.

| API | Used in | Reference | Status |
|---|---|---|---|
| `Sketchup.version` | 01 | https://ruby.sketchup.com/Sketchup.html | VERIFIED |
| `Sketchup.version_number` | 01 | https://ruby.sketchup.com/Sketchup.html | VERIFIED |
| `Sketchup.active_model` | 0, 5, 6 | https://ruby.sketchup.com/Sketchup.html | VERIFIED |
| `Sketchup.open_file(path, with_status: true)` | 5 | https://ruby.sketchup.com/Sketchup.html | VERIFIED (returns status Integer or false, not a model) |
| `Sketchup.send_to_layout` | 01 (probe only) | https://ruby.sketchup.com/Sketchup.html | VERIFIED |
| `Numeric#m`, `Numeric#mm` | 0, 5, 6 | https://ruby.sketchup.com/Numeric.html | VERIFIED (result in inches) |
| `Sketchup::Model#entities` | 0, 5, 6 | https://ruby.sketchup.com/Sketchup/Model.html | VERIFIED |
| `Sketchup::Model#path` | 0, 5 | https://ruby.sketchup.com/Sketchup/Model.html | VERIFIED |
| `Sketchup::Model#save(path)` | 0, 5 | https://ruby.sketchup.com/Sketchup/Model.html | VERIFIED |
| `Sketchup::Model#start_operation(name, disable_ui)` | 0, 5, 6 | https://ruby.sketchup.com/Sketchup/Model.html | VERIFIED (third parameter is `disable_ui`; the docs recommend `true`) |
| `Sketchup::Model#commit_operation` | 0, 5, 6 | https://ruby.sketchup.com/Sketchup/Model.html | VERIFIED |
| `Sketchup::Model#abort_operation` | 0, 5, 6 | https://ruby.sketchup.com/Sketchup/Model.html | VERIFIED |
| `Sketchup::Model#active_view` | 0 | https://ruby.sketchup.com/Sketchup/Model.html | VERIFIED |
| `Sketchup::Model#pages` | 0 | https://ruby.sketchup.com/Sketchup/Model.html | VERIFIED |
| `Sketchup::Entities#length` / `#size` | 0 | https://ruby.sketchup.com/Sketchup/Entities.html | VERIFIED |
| `Sketchup::Entities#add_group` (no argument) | 0, 5, 6 | https://ruby.sketchup.com/Sketchup/Entities.html | VERIFIED (the `*entities` splat form takes zero arguments) |
| `Sketchup::Entities#add_face(points_array)` | 0, 5, 6 | https://ruby.sketchup.com/Sketchup/Entities.html | VERIFIED |
| `Sketchup::Entities#add_section_plane(point, vector)` | 0 | https://ruby.sketchup.com/Sketchup/Entities.html | VERIFIED (the second `plane` overload is garbled on the page, not used) |
| `Sketchup::Group#entities` | 0, 5, 6 | https://ruby.sketchup.com/Sketchup/Group.html | VERIFIED |
| `Sketchup::Face#pushpull(distance, copy = false)` | 0, 5, 6 | https://ruby.sketchup.com/Sketchup/Face.html | VERIFIED |
| `Sketchup::Face#normal`, `#reverse!` | 0, 5 | https://ruby.sketchup.com/Sketchup/Face.html | VERIFIED |
| `Sketchup::SectionPlane#activate` | 0 | https://ruby.sketchup.com/Sketchup/SectionPlane.html | VERIFIED |
| `Sketchup::Pages#add(name)` | 0 | https://ruby.sketchup.com/Sketchup/Pages.html | VERIFIED (signature is `add(name = nil, flags, index)`) |
| `Sketchup::Camera.new(eye, target, up, perspective)` | 0 | https://ruby.sketchup.com/Sketchup/Camera.html | VERIFIED |
| `Sketchup::View#camera=(camera)` | 0 | https://ruby.sketchup.com/Sketchup/View.html | VERIFIED |
| `Sketchup::View#zoom_extents` | 0 | https://ruby.sketchup.com/Sketchup/View.html | VERIFIED |
| `Geom::Point3d.new(x, y, z)` | 0, 5, 6 | https://ruby.sketchup.com/Geom/Point3d.html | VERIFIED |
| `Geom::Vector3d.new(x, y, z)` | 0 | https://ruby.sketchup.com/Geom/Vector3d.html | VERIFIED |
| `UI.start_timer(seconds, repeat) { }` | 2 | https://ruby.sketchup.com/UI.html | VERIFIED |
| `UI.stop_timer(id)` | 2 | https://ruby.sketchup.com/UI.html | VERIFIED |
| `Layout::Document.new` / `.new(template_path)` | 3, 4 | https://ruby.sketchup.com/Layout/Document.html | VERIFIED (the template form raises if the file is missing) |
| `Layout::Document.open(path)` | 3, 5 | https://ruby.sketchup.com/Layout/Document.html | VERIFIED |
| `Layout::Document#save(path)` | 3, 4, 5 | https://ruby.sketchup.com/Layout/Document.html | VERIFIED (the docs say it raises if the file is open in LayOut; the behaviour is tested in 3c) |
| `Layout::Document#export(file_path, options = nil)` | 4 | https://ruby.sketchup.com/Layout/Document.html | VERIFIED (options used: none; `:page_range` 2024.0, `:start_page`, `:end_page` documented) |
| `Layout::Document#pages`, `#layers`, `#path` | 3, 4, 5 | https://ruby.sketchup.com/Layout/Document.html | VERIFIED |
| `Layout::Document#add_entity(entity, layer, page)` | 4, 5 | https://ruby.sketchup.com/Layout/Document.html | VERIFIED |
| `Layout::Pages#add(name)`, `#[]`, `#length` / `#size`, `#index(page)`, `#each` | 3, 4, 5 | https://ruby.sketchup.com/Layout/Pages.html | VERIFIED |
| `Layout::Layers#[]` | 4, 5 | https://ruby.sketchup.com/Layout/Layers.html | VERIFIED |
| `Layout::Page#entities` | 5 | https://ruby.sketchup.com/Layout/Page.html | VERIFIED |
| `Layout::Entities#each`, `#length` | 5 | https://ruby.sketchup.com/Layout/Entities.html | VERIFIED |
| `Layout::SketchUpModel.new(path, bounds)` | 4, 5 | https://ruby.sketchup.com/Layout/SketchUpModel.html | VERIFIED |
| `Layout::SketchUpModel#scenes`, `#current_scene=(index)` | 4 | https://ruby.sketchup.com/Layout/SketchUpModel.html | VERIFIED |
| `Layout::SketchUpModel#perspective?`, `#camera_modified?` | 4 | https://ruby.sketchup.com/Layout/SketchUpModel.html | VERIFIED (`camera_modified?` LayOut 2020.1) |
| `Layout::SketchUpModel#scenes` index 0 | 4 | https://ruby.sketchup.com/Layout/SketchUpModel.html | VERIFIED: index 0 is the default "Last saved SketchUp View"; model scenes start at 1 |
| `Layout::Document#page_info`, `Layout::PageInfo#width` / `#height` | 4, 5 | https://ruby.sketchup.com/Layout/PageInfo.html | VERIFIED (paper size in inches per the docs; `page_info` shown in examples) |
| `UI.messagebox(text, MB_YESNO)`, `IDYES` | 2 | https://ruby.sketchup.com/UI.html | Signature not re-checked by fetch; behaviour from a timer callback tested in 2d |
| `Layout::SketchUpModel#scale=(scale)` | 4 | https://ruby.sketchup.com/Layout/SketchUpModel.html | VERIFIED (signature); NOT VERIFIED: the meaning of the value `0.01` and the viewport units |
| `Layout::SketchUpModel#render_needed?` | 5 | https://ruby.sketchup.com/Layout/SketchUpModel.html | VERIFIED |
| `Layout::SketchUpModel#render` | 5 | https://ruby.sketchup.com/Layout/SketchUpModel.html | VERIFIED |
| `Layout::FormattedText.new(text, bounds)` | 4 | https://ruby.sketchup.com/Layout/FormattedText.html | VERIFIED |
| `Geom::Bounds2d.new(x, y, width, height)` | 4, 5 | https://ruby.sketchup.com/Geom/Bounds2d.html | VERIFIED |
| Units of `Geom::Bounds2d` on a LayOut page | 4, 5 | none | NOT VERIFIED. Bounds are now computed from `PageInfo` width and height (inches), assuming the same unit; checked in experiment 4 |
| `TCPServer`, `IO#accept_nonblock`, `IO#read_nonblock`, `JSON` | 2 | Ruby core and stdlib, not SketchUp docs | NOT VERIFIED in the SketchUp runtime (tested in experiment 2) |
| `FileUtils.cp`, `File.identical?` | 5 | Ruby core, not SketchUp docs | NOT VERIFIED in the SketchUp runtime (tested in experiment 5) |

## Review notes

The orchestrator reviewed and changed the subagent's draft on 2026-12-06:
- Experiment 2 now follows the bridge spec: persistent connection, no waiting on I/O in the timer, an idle-client check, a modal from the timer with a re-entrancy guard, and string or integer ids. The earlier draft waited up to 1 s per request inside the timer.
- Experiment 4 skips scene index 0 (LayOut's default scene), keeps each scene's camera (no `view=` override), and computes bounds from the paper size.
- Experiment 5 documents that `Sketchup.open_file` replaces the current model on Windows.
- Experiment 0 asks the operator to delete the template's scale figure first.

Static checks: `ruby -c` and `rubocop experiments` pass. Nothing was run in SketchUp.

## Open questions for ADR 0003

These are answered only by the runs above:
- Does the bridge stay responsive with persistent and idle clients, can a modal open from the timer, and is a firewall prompt needed? (2)
- Is the LayOut API available from the SketchUp console, and what does LayOut do when a file is open? (1, 3)
- Does `Document#save` to an open file fail or corrupt it? (3c)
- How do viewports react to a changed `.skp`? (5)
- Is one Ctrl+Z enough for a scripted operation? (6)
