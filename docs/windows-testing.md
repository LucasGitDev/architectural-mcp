# Windows testing: install, upgrade and clean reset

## Purpose

SketchUp and LayOut run only on Windows 11, so every runtime check happens there, in batches,
between iterations of different versions: fix code in the devcontainer, then reinstall on
Windows and retest. Leftovers from a previous version must never affect a test. Three scripts
in `scripts/windows/` make that repeatable:

- `install-dev.ps1`: removes the previous install, then installs the version in the checkout.
- `reset-dev.ps1`: removes every install artefact (table below).
- `status.ps1`: read-only report of what is installed and which versions.

All three share `scripts/windows/ArchMcp.Common.psm1`, are idempotent, refuse to run while
SketchUp or LayOut is open (override with `-Force`, which prints a loud warning and makes any
test result invalid), and print every path they create, write, copy or remove. They never
download or install software.

Items marked **UNVERIFIED** were written from documentation or memory and have not been run on
Windows. They are tracked as V-015 to V-023 in `docs/research/validation-pending.md`.

**UNVERIFIED (V-021):** the syntax of the PowerShell scripts was not machine-checked in the
devcontainer: the image declares PowerShell 7.7.0 for syntax checks (see `docs/development.md`),
but the scripts have not been parsed yet. They are part of the validation pack. If a script fails to parse, report the error text; it is a bug in the script.

## Prerequisites

- Windows 11.
- SketchUp 2025 and LayOut 2025.
- git, with this repository cloned.
- `uv` for Windows. UNVERIFIED (V-022), not fetched from the vendor docs here; the command
  published at https://docs.astral.sh/uv/ is expected to be:

  ```powershell
  powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
  ```

  Check the page before running it. The project scripts never run it for you.
- Claude Code and/or the Codex CLI, if you want the scripts to register the server.

## Execution policy

Windows may block local scripts. Run them in a process-scoped way and do not change the machine
policy (UNVERIFIED, V-019):

```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows\status.ps1
```

If the scripts were downloaded as a zip, Windows may mark them as from the internet; clone with
git instead.

## First install

From the repository root, with SketchUp and LayOut closed:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterClaude
```

Options: `-RegisterCodex`; `-RepoDir <path>`; `-PluginsDir <path>` to override the Plugins
folder; `-Rbz` to install through the Extension Manager instead of copying files; `-Force`.

What it does: `uv sync`, removes any previous copy of this project's extension files from the
Plugins folder, copies `extension\architectural_mcp.rb` and `extension\architectural_mcp\` there,
and writes `architectural_mcp\build_info.json` with the version and the current git commit.
Default Plugins folder, UNVERIFIED (V-015): `%APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins`.

With `-Rbz` nothing is copied. Build the package (in the devcontainer: `make rbz`; on Windows:
`uv run python scripts\build_rbz.py`), then in SketchUp use Extensions > Extension Manager >
Install Extension and pick `build\architectural_mcp-<version>.rbz`. The `.rbz` carries its own
`build_info.json`. UNVERIFIED (V-020, V-023).

Registration forms (UNVERIFIED, V-017, V-018; taken from `docs/research/mcp-sdk-choice.md`
section 6):

```powershell
claude mcp add --transport stdio architectural-mcp -- uv run --directory "<repo>" architectural-mcp
codex mcp add architectural-mcp -- uv run --directory "<repo>" architectural-mcp
```

The script runs them from the repository folder and removes an existing registration first. The
Claude Code registration uses the default (local) scope, so start `claude` from the repository
folder. The Codex docs read for this project show only `codex mcp add`; if `codex mcp remove`
does not exist, delete the `[mcp_servers.architectural-mcp]` table from the Codex `config.toml`
by hand before re-registering.

Then start SketchUp. The extension starts the bridge on load and writes `bridge.json`.

## The upgrade loop

1. Close SketchUp and LayOut, and end Claude Code / Codex sessions that use the server (a running
   Python server can lock files in `.venv`).
2. Reset: `powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1 -KeepConfig`
   (omit `-KeepConfig` to also remove `config.json`).
3. Update the checkout: `git pull`, or `git checkout <version under test>`.
4. Install: `powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterClaude`.
5. Start SketchUp.
6. Verify: `powershell -ExecutionPolicy Bypass -File scripts\windows\status.ps1`.
7. Verify that the `server_info` commit equals the extension commit (see below).

Running reset and then install is the clean path. `install-dev.ps1` also replaces the extension
files on its own, but only reset removes the runtime files, venv and registrations.

## What reset removes

| Path | Removed | Notes |
| --- | --- | --- |
| `<Plugins>\architectural_mcp.rb` | always | Only this file and the folder below; no other plugin is touched. |
| `<Plugins>\architectural_mcp\` | always | Includes `build_info.json`. |
| `%LOCALAPPDATA%\ArchitecturalMCP\` | always | Holds `bridge.json`. |
| `%APPDATA%\ArchitecturalMCP\` | unless `-KeepConfig` | Holds `config.json`. |
| Claude Code registration `architectural-mcp` | always | `claude mcp remove`; not found is ignored. UNVERIFIED. |
| Codex registration `architectural-mcp` | always | `codex mcp remove`; failure is reported, not fatal. UNVERIFIED. |
| `<repo>\.venv\` | unless `-KeepVenv` | |
| `<repo>\build\architectural_mcp-*.rbz` | always | Only `.rbz` outputs. |
| `<ExperimentsOutDir>\archmcp_exp_*` | only when `-ExperimentsOutDir` is given | Files only; nothing else in that folder. |

`<Plugins>` is `%APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins` (UNVERIFIED) unless
`-PluginsDir` is given. If `ARCHMCP_CONFIG_DIR` is set it replaces both the config and runtime
directories; then reset removes only `bridge.json` (and `config.json` unless `-KeepConfig`) from
that folder, never the folder. Reset refuses any path that is empty or a drive root and deletes
nothing outside the table. It prints every path and a final summary.

## Verifying versions

- Python server: call the `server_info` tool; it returns `version`, `commit` and `dirty` of the
  checkout the server runs from.
- Extension: Extensions > Architectural MCP > Bridge status prints the version and commit in the
  Ruby Console (UNVERIFIED, V-007), and `status.ps1` prints the installed `build_info.json`.
- The commits must be equal. On the first connection the server compares them with the
  `bridge.hello` result (`extension_version`, `extension_commit`) and logs a WARNING on stderr
  when the version or commit differs, or when either commit is `unknown`. Claude Code and Codex
  show server stderr in their MCP logs (location UNVERIFIED).
- Commits are 7 characters (`git rev-parse --short=7`) on both sides. A commit marked dirty means
  uncommitted changes were present when it was built or started.

## Troubleshooting

| Symptom | Likely cause and action |
| --- | --- |
| `bridge_unavailable` | SketchUp is not running, the extension did not load, or `bridge.json` is stale. Run `status.ps1`: it shows whether the pid in `bridge.json` is alive. |
| Stale `bridge.json` (pid not running) | SketchUp crashed or was killed. Start SketchUp again, or run `reset-dev.ps1 -KeepConfig`. |
| Port problems | The bridge picks a free port and writes it to `bridge.json`; do not hard-code one. If `config.json` sets `bridge.port` and it is taken, remove that key or free the port. |
| Firewall prompt | A Windows Defender Firewall prompt for SketchUp on the first start is not expected for a loopback listener (V-004). Record it. Allowing it on private networks is not needed; the bridge listens on 127.0.0.1 only. |
| Extension not loading | Check the files exist in the Plugins folder (`status.ps1`), that the folder is the one SketchUp 2025 uses (V-015), and Extension Manager shows it enabled. Restart SketchUp. |
| Ruby Console errors | Open Window > Ruby Console and read the `Architectural MCP [level]` lines. Report the text. |
| Mismatch warning | Run `reset-dev.ps1`, then `install-dev.ps1`, restart SketchUp and the MCP client. A server started before the pull keeps running the old code until the client restarts it. |
| `eval_ruby` disabled | By design. Enable it only in `%APPDATA%\ArchitecturalMCP\config.json` with `{"eval_ruby": {"enabled": true}}`; both sides read it, and each SketchUp and server restart is needed. `status.ps1` shows the flag. |
| Script refuses to run | SketchUp or LayOut is open. Close it. `-Force` skips the check and invalidates the test. |
| Script blocked by policy | Use the `-ExecutionPolicy Bypass -File` form above. |
| `uv` not found | Install it (Prerequisites); the scripts do not. Open a new terminal afterwards so PATH refreshes. |

## UNVERIFIED items

Each is tracked in `docs/research/validation-pending.md`.

- V-015: default Plugins folder `%APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins`.
- V-016: process names `SketchUp` and `LayOut`.
- V-017: Claude Code `mcp add`, `mcp remove`, `mcp get` forms and local scope.
- V-018: Codex `mcp add`, `mcp remove`, `mcp list` forms.
- V-019: `-ExecutionPolicy Bypass -File` behaviour, including module import.
- V-020: `build_info.json` inside the `.rbz` and in the dev copy is read by the extension.
- V-021: PowerShell scripts parse and behave as written; syntax not machine-checked here.
- V-022: the `uv` installer command and PATH visibility for the MCP client.
- V-023: no stale Extension Manager entry after reset; `.rbz` installs into the same Plugins folder.
