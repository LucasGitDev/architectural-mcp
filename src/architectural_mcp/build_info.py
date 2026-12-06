"""Version and git commit of the running checkout.

`get_build_info()` never raises: when git or the checkout is unavailable the commit is
`"unknown"`. The result is computed once per process and cached.
"""

from __future__ import annotations

import subprocess
from dataclasses import dataclass
from functools import cache
from pathlib import Path

from architectural_mcp import __version__

UNKNOWN = "unknown"
REPO_ROOT = Path(__file__).resolve().parents[2]
_GIT_TIMEOUT_S = 5


@dataclass(frozen=True)
class BuildInfo:
    version: str
    commit: str
    dirty: bool


def _git(root: Path, *args: str) -> str | None:
    try:
        completed = subprocess.run(
            ["git", *args],
            cwd=root,
            capture_output=True,
            text=True,
            timeout=_GIT_TIMEOUT_S,
            check=False,
        )
    except (OSError, subprocess.SubprocessError):
        return None
    return completed.stdout.strip() if completed.returncode == 0 else None


def read_build_info(root: Path = REPO_ROOT) -> BuildInfo:
    """Read the commit and dirty flag of the git checkout at `root` (uncached)."""
    if not (root / ".git").exists():
        return BuildInfo(__version__, UNKNOWN, False)
    commit = _git(root, "rev-parse", "--short=7", "HEAD") or UNKNOWN
    status = _git(root, "status", "--porcelain")
    return BuildInfo(__version__, commit, bool(status))


@cache
def get_build_info() -> BuildInfo:
    """Return the cached build info of the running checkout."""
    return read_build_info()
