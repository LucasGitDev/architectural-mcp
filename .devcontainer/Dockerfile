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
    && /opt/venv/bin/pip install --no-cache-dir uv pytest \
    && chmod -R a+rX /opt/venv

ENV PATH="/opt/venv/bin:${PATH}"

# Ruby tooling, installed system-wide (root) so it is on PATH for every user.
RUN gem install --no-document bundler rubocop \
    && gem cleanup

# Debian's /etc/profile (used by login shells such as `bash -l`) resets PATH, dropping the
# ENV PATH entries above. Symlink the tools into /usr/local/bin, which survives that reset.
RUN for tool in python pip uv pytest; do ln -sf "/opt/venv/bin/${tool}" "/usr/local/bin/${tool}"; done \
    && ln -sf /usr/local/bundle/bin/rubocop /usr/local/bin/rubocop

# Non-root development user (uid 1000). No sudo.
RUN groupadd --gid 1000 vscode \
    && useradd --uid 1000 --gid 1000 --create-home --shell /bin/bash vscode \
    && mkdir -p /workspaces/architectural-mcp \
    && chown vscode:vscode /workspaces/architectural-mcp

WORKDIR /workspaces/architectural-mcp
USER vscode
