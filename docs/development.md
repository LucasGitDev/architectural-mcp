# Development environment

All code in this project is executed inside a dev container. Nothing is installed on the host: no `npm`, `brew`, `pip`, or `gem` installs on the macOS machine. Host tools are limited to an editor, Git, and Docker.

## Opening the container

### VS Code (recommended)

1. Install the Dev Containers extension (`ms-vscode-remote.remote-containers`) in VS Code.
2. Open this repository folder.
3. Run **Dev Containers: Reopen in Container** from the command palette.

VS Code builds `.devcontainer/Dockerfile` (build context is the repository root), starts the container as user `vscode`, opens `/workspaces/architectural-mcp`, and installs the extensions listed in `.devcontainer/devcontainer.json` (`ms-python.python`, `Shopify.ruby-lsp`, `ms-python.vscode-pylance`).

### devcontainer CLI

Only if you already have the `@devcontainers/cli` installed on your machine:

```sh
devcontainer up --workspace-folder .
devcontainer exec --workspace-folder . bash
```

### Plain Docker

Build the image from the repository root:

```sh
docker build -f .devcontainer/Dockerfile -t architectural-mcp-dev .
```

Open a shell with the repository mounted:

```sh
docker run --rm -it -v "$PWD":/workspaces/architectural-mcp architectural-mcp-dev bash
```

Inside the shell, run the Python and Ruby tooling directly, for example `pytest` or `rubocop`.

## What the container covers

- Python development and testing for the MCP server (Python 3.11, `uv`, `pytest`, `ruff`).
- Ruby syntax checks, linting, and unit tests for pure-Ruby logic, with the SketchUp API stubbed (Ruby 3.2.x, Bundler, RuboCop).

## What the container does NOT cover

- SketchUp and LayOut cannot run in the container. Anything that needs the real SketchUp API or the SketchUp Ruby console must be tested on the host application.
- Nothing in the container is a substitute for testing inside SketchUp or LayOut.

## Installed tools

Versions below were recorded by running the image built from `.devcontainer/Dockerfile` on 2026-12-06 (`docker run --rm architectural-mcp-dev:test ...`).

| Tool | Command | Verified version |
| --- | --- | --- |
| Python (Debian bookworm `python3`, in `/opt/venv`) | `python` | 3.11.2 |
| uv | `uv` | 0.13.13 |
| pip (venv) | `pip` | 23.0.1 |
| Ruby (official `ruby:3.2.2-bookworm` image) | `ruby` | 3.2.2 (2023-03-30) |
| Bundler | `bundle` | 4.1.1 |
| RuboCop | `rubocop` | 1.93.0 |
| pytest | `pytest` | 9.2.0 |
| ruff | `ruff` | 0.17.6 (pinned; verify after rebuild) |

Other tools in the image: `git`, `curl`, `build-essential`. The `vscode` user (uid 1000) has no sudo access.

`uv`, `pytest`, `ruff`, `pip`, and `python` live in a virtualenv at `/opt/venv` and are symlinked into `/usr/local/bin`. This keeps them on PATH for login shells, which reset PATH on Debian.

## Running the MCP server locally

The Python package lives in `src/architectural_mcp/` and is managed with `uv` (`pyproject.toml`, `uv.lock`). Dependencies go into the project `.venv`; nothing is installed globally.

1. Install the locked dependencies (run from the repository root):

   ```sh
   uv sync
   ```

2. Start the server:

   ```sh
   uv run architectural-mcp
   ```

   The server speaks MCP (JSON-RPC over newline-delimited JSON) on stdin and stdout, so it prints nothing and waits for a client. Stop it with Ctrl+C or by closing stdin. Logs go to **stderr** only, so stdout stays clean for the protocol. The same entry point is available as `uv run python -m architectural_mcp`.

   To check that it starts and exits when stdin closes:

   ```sh
   uv run architectural-mcp < /dev/null
   ```

3. Register the server in Claude Code for local testing. This is an **example**: replace `<repo>` with the absolute path of your clone.

   ```sh
   claude mcp add --transport stdio architectural-mcp -- uv run --directory <repo> architectural-mcp
   ```

   The form follows the official `claude mcp add` syntax (see `docs/research/mcp-sdk-choice.md`, section 6.1). The current server exposes one read-only tool, `server_info`, which returns the server name, version and protocol label. It is a smoke test for the client-to-server connection.

The server has been exercised only inside the Linux devcontainer. Behaviour on Windows 11 is not tested.

## SketchUp extension layout

The SketchUp extension lives in `extension/`, which is the root of the `.rbz` package. Its contents
are exactly the package contents:

- `extension/architectural_mcp.rb`: the loader. It requires `sketchup` and `extensions`, registers
  a `SketchupExtension` named `Architectural MCP` that points at `architectural_mcp/main`, and runs
  once (guarded by `file_loaded?`).
- `extension/architectural_mcp/`: the extension code, in the `ArchitecturalMcp` namespace.
  `main.rb` requires the other files. The rest are `version.rb`, `errors.rb`, `protocol.rb`,
  `config.rb`, `method_registry.rb`, `handshake.rb`, `session.rb`, `dispatcher.rb` and
  `model_operation.rb`.

The `ruby/` placeholder directory was removed in favour of `extension/`.

### Building the .rbz

Run `make rbz` from the repository root, inside the container. It deletes any previous
`build/architectural_mcp-*.rbz` and runs `scripts/build_rbz.py`, which zips the contents of
`extension/` with paths relative to that directory. The loader `architectural_mcp.rb` and the
`architectural_mcp/` folder therefore sit at the root of the archive. The script prints the output
path and the entry list.

- Output: `build/architectural_mcp-<version>.rbz`, where `<version>` is the `VERSION` in
  `extension/architectural_mcp/version.rb`. The `build/` directory and `*.rbz` files are git-ignored.
- The archive includes a generated `architectural_mcp/build_info.json` (`version`, `commit`,
  `dirty`, `built_at`). It is git-ignored and never read from the source tree. `built_at` is the
  only moving part, so the build is reproducible when you pin it: `--built-at <ISO time>` or
  `ARCHMCP_BUILT_AT`, and `--commit <sha>` or `ARCHMCP_COMMIT` (the tests pin both). Entries are
  sorted and carry a fixed timestamp, so two builds with the same pins and sources are
  byte-identical.
- Caches and junk are left out: `__pycache__`, `*.pyc`, `.DS_Store`, `Thumbs.db`, `*.tmp` and
  dotfiles.
- `scripts/build_rbz.py --output-dir <dir>` writes to another directory. Without `--force` the
  script refuses to overwrite an existing file. `make rbz` does not pass `--force`; it removes the
  old package first.

Manual install in SketchUp 2025 (UNVERIFIED: the exact menu labels below are not yet confirmed on
Windows 11; they will be confirmed in the Windows validation pack):

1. Open SketchUp 2025.
2. Choose Extensions > Extension Manager.
3. Click Install Extension, select `build/architectural_mcp-<version>.rbz`, and confirm.
4. Restart SketchUp if it asks you to.

The scripted dev install, the clean reset and the status check for Windows are described in
`docs/windows-testing.md`.

### What is pure Ruby and tested here

The following files use only the standard library and never call the SketchUp API directly, so
`make test-ruby` covers them. Their tests live in `tests/ruby/` and use the fake SketchUp API in
`tests/ruby/support/sketchup_stub.rb`:

- framing: `LineBuffer` and request decoding (`protocol.rb`);
- the error codes and `BridgeError` (`errors.rb`);
- configuration (`config.rb`), with invalid files falling back to defaults with eval disabled;
- the method registry and the namespace and flag rules (`method_registry.rb`);
- the `bridge.hello` handshake (`handshake.rb`) and per-connection state (`session.rb`);
- dispatch, the undo operation wrapper, and the confirm, overwrite and deadline checks
  (`dispatcher.rb`, `model_operation.rb`).

`architectural_mcp.rb` and `main.rb` are not loaded by the tests, because they need the real
`sketchup` library or add nothing testable.

### Not implemented yet

- The socket bridge (`TCPServer`), the timer that polls it and the `bridge.json` runtime file are
  TASK-21. They wait for the TASK-8 runtime experiments. Until then `main.rb` starts nothing.
- Starting the bridge automatically on load or from a menu item is also decided in TASK-21.
- `eval.ruby` is refused with `eval_disabled` while it is disabled. Its implementation (the
  confirmation modal and the evaluation) is a later task.

## Tests and linting

Run everything from the repository root, inside the container:

- `make test`: runs the Python and Ruby test suites.
- `make lint`: runs the Python and Ruby linters.

Sub-targets:

- `make test-python`: `uv run pytest tests/python`.
- `make test-ruby`: runs every `tests/ruby/**/*_test.rb` file in one Ruby process (minitest).
- `make lint-python`: `ruff check .` and `ruff format --check .`, run through `uv run ruff` (ruff is a dev dependency pinned to 0.17.6 in `pyproject.toml`). Override the binary with `RUFF=...` if needed, for example `make lint RUFF=ruff`.
- `make lint-ruby`: `rubocop`.

Configuration files:

- `ruff.toml`: ruff settings (target Python 3.11, line length 100, rule sets E, F, I, B, UP). `backlog/` and Markdown files are excluded, so ruff does not reformat code snippets embedded in docs.
- `.rubocop.yml`: RuboCop settings (target Ruby 3.2). `backlog/` and `vendor/` are excluded.
- `Makefile`: the `make` targets above. The ruff command is set by `RUFF ?= uv run ruff`.

ruff is pinned in the `dev` dependency group of `pyproject.toml`, so `make lint` works after `uv sync` without rebuilding the container.

## Ruby version

The image uses Ruby **3.2.2** (`ruby:3.2.2-bookworm`). The project owner states that SketchUp 2025 embeds Ruby 3.2.x, and this image was chosen to match that line.

This is stated by the project owner. It has not yet been verified against official SketchUp docs or the SketchUp Ruby console (tracked in TASK-8).

## Rules

- Nothing is installed on the host. All builds, tests, and linters run inside the container.
- Do not install the devcontainer CLI or any language toolchain on the host to work around a container problem. Fix the Dockerfile instead.

## Claude Code and Backlog.md inside the container

The image ships `claude` (Claude Code, native installer, pinned by `CLAUDE_CODE_VERSION`) and `backlog` (`backlog.md` npm package, pinned by `BACKLOG_VERSION`), plus Node.js (pinned by `NODE_VERSION`, SHA-256 verified). Versions are build arguments in `.devcontainer/Dockerfile`.

### Authentication

No credentials are baked into the image or stored in the repository. Authenticate interactively the first time you run `claude` inside the container (`claude` then follow the login prompt, or `claude auth login`). The credential is stored in `/home/vscode/.claude`.

Why not reuse the host login: on macOS the host credential lives in the Keychain, not in `~/.claude`, so mounting the host directory would not carry it anyway.

### `~/.claude` strategy: named Docker volume

`devcontainer.json` mounts the named volume `architectural-mcp-claude-config` at `/home/vscode/.claude`.

- Survives container rebuilds, so you log in once.
- Isolated from the host: the host `~/.claude` (global `CLAUDE.md`, hooks, plugins, history, `settings.json`) is **not** mounted.
- Trade-off: the container does not see your host hooks or plugins. Only the caveman and grill-me skills are exposed (see below). Host `settings.json` also wires macOS-only hooks and host binaries (for example `rtk`, a macOS arm64 binary) that cannot run in this Linux image.
- To reset: `docker volume rm architectural-mcp-claude-config` (this logs you out).
- Mounting the host `~/.claude` read-write is not allowed without explicit approval from the human owner.

### Host skills: caveman and grill-me (read-only)

Only two host skills are exposed, each through one read-only bind mount:

- `~/.agents/skills/caveman` -> `/home/vscode/.claude/skills/caveman`
- `~/.claude/plugins/synced/<uuid>/grill-me/skills/grill-me` -> `/home/vscode/.claude/skills/grill-me`

Nothing else from the host `~/.claude` or `~/.agents` is visible in the container. A host path that does not exist makes the container fail to start. Only the skills load: host plugin hooks (for example caveman auto-activation) do not run here, so invoke them with `/caveman` and `/grill-me`. The mounts are read-only, so nothing in the container can modify the host skills.

Fragile path: the `grill-me` source lives in a synced-plugin folder whose `<uuid>` is assigned by the host and may change after a re-sync. If the container stops starting after a re-sync, update that path in `.devcontainer/devcontainer.json` (find it with `find ~/.claude/plugins -type d -name grill-me`).

To expose another skill, add one more bind mount with the same pattern (source = the skill directory, target under `/home/vscode/.claude/skills/`).

### Upstream reference (read-only)

The upstream `../sketchup-mcp` is mounted read-only at `/workspaces/sketchup-mcp`, so from the workspace (`/workspaces/architectural-mcp`) the relative path `../sketchup-mcp` resolves as on the host. The mount is read-only: nothing in the container can modify upstream. The host path (`<repo>/../sketchup-mcp`) must exist, otherwise the container fails to start. Git may refuse read-only operations on it for ownership reasons; read files directly, or use `git -c safe.directory=/workspaces/sketchup-mcp -C ../sketchup-mcp log` for history.

## PowerShell (syntax check only)

The image ships PowerShell (`pwsh` 7.7.0, pinned by `POWERSHELL_VERSION`) so the Windows scripts under `scripts/windows/` can be syntax-checked on Linux. It does not run them meaningfully: they target Windows and SketchUp. Real validation happens on Windows.

```bash
pwsh -NoLogo -NoProfile -Command '
$bad = 0
Get-ChildItem scripts/windows -Filter *.ps1 | ForEach-Object {
  $tokens = $null; $errs = $null
  [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$tokens, [ref]$errs)
  if ($errs.Count) { $bad++; $errs | ForEach-Object { "$($_.Extent.File):$($_.Extent.StartLineNumber): $($_.Message)" } } else { "OK $($_.Name)" }
}
exit $bad'
```
