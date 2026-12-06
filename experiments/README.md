# Runtime experiments (TASK-8)

Ruby scripts for the project owner to run in SketchUp 2025 and LayOut 2025 on Windows 11.
They are not part of the MCP server. Nothing here runs in the dev container except
syntax and lint checks.

- `fixture/` experiment 0: builds the test model and saves it as a new `.skp`.
- `sketchup/` experiments 1, 2 and 6: environment, TCP bridge, undo.
- `layout/` experiments 3, 4 and 5: LayOut document lifecycle, MVP pipeline, model references.

The step-by-step procedure, expected observations and result fields are in
`docs/research/task-8-runtime-runbook.md`.

## How to load a script

1. Copy the repository (or this `experiments/` folder) to Windows, for example `C:/archmcp-exp/repo/`.
2. In SketchUp: **Window > Ruby Console**.
3. Load the file, then call its documented entry method:

```ruby
load 'C:/archmcp-exp/repo/experiments/sketchup/01_environment.rb'
ArchMcpExperiments::Environment.run
```

Loading a file has no side effects. Only the entry method does anything.

## Conventions

- Every script writes only new files, named with the prefix `archmcp_exp_`, into the output
  directory given as an argument. The scripts refuse to overwrite an existing file. The one
  exception is experiment 3c, which saves over the file that experiment 3a created.
- Output lines are `RESULT key=value` (findings) and `ERROR step=... class=... message=...`
  (failures). Copy the console output into the runbook.
- SketchUp model edits run inside one named operation (`start_operation` / `commit_operation`).
