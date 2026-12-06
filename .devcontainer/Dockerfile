# Development image for architectural-mcp.
# Ruby 3.2.x is chosen to match the Ruby line the project owner states SketchUp 2025 embeds
# (stated by the project owner; not yet verified against official SketchUp docs or the
# SketchUp Ruby console, see TASK-8).
FROM ruby:3.2.2-bookworm

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        python3 \
        python3-venv \
        python3-pip \
        git \
        curl \
        ca-certificates \
        build-essential \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Python tooling lives in a virtualenv so PEP 668 (externally managed system Python)
# does not block installs. `python` resolves to the venv interpreter via /opt/venv/bin.
RUN python3 -m venv /opt/venv \
    && /opt/venv/bin/pip install --no-cache-dir uv pytest ruff==0.17.6 \
    && chmod -R a+rX /opt/venv

ENV PATH="/opt/venv/bin:${PATH}"

# Ruby tooling, installed system-wide (root) so it is on PATH for every user.
RUN gem install --no-document bundler rubocop \
    && gem cleanup

# Node.js (official tarball, SHA-256 verified). Needed by the `backlog.md` npm package.
# Pinned to the 22.x line used on the host when this was written.
ARG NODE_VERSION=22.23.5
RUN set -eux; \
    arch="$(dpkg --print-architecture)"; \
    case "$arch" in amd64) node_arch=x64 ;; arm64) node_arch=arm64 ;; *) echo "unsupported arch: $arch" >&2; exit 1 ;; esac; \
    base="https://nodejs.org/dist/v${NODE_VERSION}"; \
    file="node-v${NODE_VERSION}-linux-${node_arch}.tar.xz"; \
    curl -fsSLO "${base}/${file}"; \
    curl -fsSLO "${base}/SHASUMS256.txt"; \
    grep " ${file}\$" SHASUMS256.txt | sha256sum -c -; \
    tar -xJf "${file}" -C /usr/local --strip-components=1 --no-same-owner; \
    rm -f "${file}" SHASUMS256.txt; \
    node --version; npm --version

# Backlog.md CLI, pinned to the version used on the host when this was written.
ARG BACKLOG_VERSION=1.50.1
RUN npm install -g "backlog.md@${BACKLOG_VERSION}" && npm cache clean --force

# PowerShell (official tarball, SHA-256 verified; the upstream hash file is UTF-16). Used only to syntax-check the Windows
# PowerShell scripts under scripts/windows/; they cannot be executed meaningfully on Linux.
ARG POWERSHELL_VERSION=7.7.0
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends libicu72; \
    rm -rf /var/lib/apt/lists/*; \
    arch="$(dpkg --print-architecture)"; \
    case "$arch" in amd64) ps_arch=x64 ;; arm64) ps_arch=arm64 ;; *) echo "unsupported arch: $arch" >&2; exit 1 ;; esac; \
    base="https://github.com/PowerShell/PowerShell/releases/download/v${POWERSHELL_VERSION}"; \
    file="powershell-${POWERSHELL_VERSION}-linux-${ps_arch}.tar.gz"; \
    curl -fsSLO "${base}/${file}"; \
    curl -fsSLO "${base}/hashes.sha256"; \
    iconv -f UTF-16 -t UTF-8 hashes.sha256 | tr -d '\r' | grep " \*${file}\$" | sed 's/ \*/  /' | sha256sum -c -; \
    mkdir -p /opt/microsoft/powershell/7; \
    tar -xzf "${file}" -C /opt/microsoft/powershell/7 --no-same-owner; \
    chmod +x /opt/microsoft/powershell/7/pwsh; \
    ln -sf /opt/microsoft/powershell/7/pwsh /usr/local/bin/pwsh; \
    rm -f "${file}" hashes.sha256; \
    pwsh -NoLogo -NoProfile -Command '$PSVersionTable.PSVersion.ToString()'

# Debian's /etc/profile (used by login shells such as `bash -l`) resets PATH, dropping the
# ENV PATH entries above. Symlink the tools into /usr/local/bin, which survives that reset.
RUN for tool in python pip uv pytest ruff; do ln -sf "/opt/venv/bin/${tool}" "/usr/local/bin/${tool}"; done \
    && ln -sf /usr/local/bundle/bin/rubocop /usr/local/bin/rubocop

# Non-root development user (uid 1000). No sudo.
RUN groupadd --gid 1000 vscode \
    && useradd --uid 1000 --gid 1000 --create-home --shell /bin/bash vscode \
    && mkdir -p /workspaces/architectural-mcp \
    && chown vscode:vscode /workspaces/architectural-mcp

WORKDIR /workspaces/architectural-mcp
USER vscode

# Claude Code, official native installer, run as the non-root user and pinned.
# No credentials are baked in: authenticate interactively inside the container.
# ~/.claude is created here so the named volume mounted by devcontainer.json inherits
# vscode ownership.
ARG CLAUDE_CODE_VERSION=2.1.337
RUN mkdir -p /home/vscode/.claude \
    && curl -fsSL https://claude.ai/install.sh | bash -s "${CLAUDE_CODE_VERSION}"
ENV PATH="/home/vscode/.local/bin:${PATH}"
