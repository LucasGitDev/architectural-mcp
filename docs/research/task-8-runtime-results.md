# TASK-8 runtime results

- Status: no experiment run yet. Every row is UNVERIFIED until the project owner runs the
  runbook on Windows 11 and the console output is recorded.
- Runbook: [task-8-runtime-runbook.md](task-8-runtime-runbook.md)
- Scripts: `experiments/`
- Environment: _to fill from experiment 1_ (SketchUp version, Ruby version, Windows build)

A row becomes VERIFIED only when its console output is pasted in the runbook and supports the
observed result. Decisions that follow from these results are recorded in ADR 0003.

| # | Question | Script | Observed result | Status |
|---|---|---|---|---|
| 0 | Can the fixture model (walls, door, window; Plan, Elevation, Section scenes) be generated and saved as a new `.skp`? | `experiments/fixture/generate_fixture.rb` | _pending_ | UNVERIFIED |
| 1a | SketchUp 2025 version and embedded Ruby version (expected 3.2.x) | `experiments/sketchup/01_environment.rb` | _pending_ | UNVERIFIED |
| 1b | Is the `Layout` module available in the SketchUp Ruby Console? | `experiments/sketchup/01_environment.rb` | _pending_ | UNVERIFIED |
| 2a | Does a `TCPServer` polled by `UI.start_timer` with non-blocking accept and read answer requests? Which thread runs the callback? | `experiments/sketchup/02_bridge_timer_tcp.rb` | _pending_ | UNVERIFIED |
| 2b | Does a persistent connection carry several requests with string and integer ids? | `experiments/sketchup/02_bridge_timer_tcp.rb` | _pending_ | UNVERIFIED |
| 2c | Does SketchUp stay responsive with an idle connected client? | `experiments/sketchup/02_bridge_timer_tcp.rb` | _pending_ | UNVERIFIED |
| 2d | Can a modal `UI.messagebox` open from the timer callback, and does the repeating timer re-enter while it is open? | `experiments/sketchup/02_bridge_timer_tcp.rb` | _pending_ | UNVERIFIED |
| 2e | Does Windows Defender Firewall prompt for the loopback listener? | `experiments/sketchup/02_bridge_timer_tcp.rb` | _pending_ | UNVERIFIED |
| 3a | Can a `.layout` be created (with and without a template) and saved with LayOut closed? | `experiments/layout/03_document_lifecycle.rb` | _pending_ | UNVERIFIED |
| 3b | Can a saved `.layout` be opened and saved to a new path with LayOut closed? | `experiments/layout/03_document_lifecycle.rb` | _pending_ | UNVERIFIED |
| 3c | What happens on open, save to the same path, and save to a new path while LayOut has the file open? | `experiments/layout/03_document_lifecycle.rb` | _pending_ | UNVERIFIED |
| 4a | Can the MVP pipeline build one viewport per scene at a set scale, add a title, save, and export PDF with LayOut closed? | `experiments/layout/04_mvp_pipeline.rb` | _pending_ | UNVERIFIED |
| 4b | Are `Geom::Bounds2d` page coordinates in inches, and does `scale = 0.01` mean 1:100? | `experiments/layout/04_mvp_pipeline.rb` | _pending_ | UNVERIFIED |
| 4c | How long do the LayOut save and PDF export take for the fixture (sets the bridge export deadline)? | `experiments/layout/04_mvp_pipeline.rb` | _pending_ | UNVERIFIED |
| 5 | How do `render_needed?` and `render` behave for viewports before and after the `.skp` changes? | `experiments/layout/05_model_reference_update.rb` | _pending_ | UNVERIFIED |
| 6 | Is one named operation undone by a single Ctrl+Z? | `experiments/sketchup/06_undo_operation.rb` | _pending_ | UNVERIFIED |

## Go/no-go

_Pending the runs._ Two verdicts will be recorded here:
- LayOut automation approach (experiments 1b, 3, 4, 5).
- Timer plus TCP bridge (experiment 2).
