#!/usr/bin/env bash
# Expose host skills (mounted read-only under /host-skills) to Claude Code inside the container.
# Claude Code only reads ~/.claude/skills, but some host skills live in ~/.agents/skills
# (e.g. caveman). Build a symlink farm in the container's ~/.claude/skills.
set -euo pipefail

dest="${HOME}/.claude/skills"
claude_src=/host-skills/claude
agents_src=/host-skills/agents

mkdir -p "${dest}"
# Remove only stale symlinks from a previous run; never touch real directories.
find "${dest}" -maxdepth 1 -type l -delete

link_dirs() {
  local src="$1"
  [ -d "${src}" ] || return 0
  for entry in "${src}"/*/; do
    [ -d "${entry}" ] || continue  # skips dangling symlinks (e.g. absolute host paths)
    name="$(basename "${entry}")"
    [ -e "${dest}/${name}" ] || [ -L "${dest}/${name}" ] || ln -s "${src}/${name}" "${dest}/${name}"
  done
}

# Real dirs from ~/.claude/skills win; ~/.agents/skills fills the rest. Relative host
# symlinks (../../.agents/skills/x) resolve through the agents source instead.
link_dirs "${claude_src}"
link_dirs "${agents_src}"
