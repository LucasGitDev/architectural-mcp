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

- Python development and testing for the MCP server (Python 3.11, `uv`, `pytest`).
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

Other tools in the image: `git`, `curl`, `build-essential`. The `vscode` user (uid 1000) has no sudo access.

`uv`, `pytest`, `pip`, and `python` live in a virtualenv at `/opt/venv` and are symlinked into `/usr/local/bin`. This keeps them on PATH for login shells, which reset PATH on Debian.

## Ruby version

The image uses Ruby **3.2.2** (`ruby:3.2.2-bookworm`). The project owner states that SketchUp 2025 embeds Ruby 3.2.x, and this image was chosen to match that line.

This is stated by the project owner. It has not yet been verified against official SketchUp docs or the SketchUp Ruby console (tracked in TASK-8).

## Rules

- Nothing is installed on the host. All builds, tests, and linters run inside the container.
- Do not install the devcontainer CLI or any language toolchain on the host to work around a container problem. Fix the Dockerfile instead.
