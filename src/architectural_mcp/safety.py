"""Safety checks shared by tools (ADR 0002 section 4).

The SketchUp extension enforces the same rules on its side. These checks refuse a call early,
before anything is sent over the bridge.
"""

from __future__ import annotations

from pathlib import Path

from architectural_mcp.errors import ErrorCode, ToolInputError


def require_confirm(confirm: bool, action: str) -> None:
    """Refuse a destructive action unless the caller passed `confirm: true`."""
    if confirm is not True:
        raise ToolInputError(
            ErrorCode.CONFIRMATION_REQUIRED,
            f"{action} is destructive. Call again with confirm: true to proceed.",
            {"action": action},
        )


def ensure_writable(path: str | Path, overwrite: bool) -> Path:
    """Refuse to write over an existing file unless the caller passed `overwrite: true`."""
    target = Path(path)
    if target.exists() and overwrite is not True:
        raise ToolInputError(
            ErrorCode.FILE_EXISTS,
            f"{target} already exists. Choose a new path, or call again with overwrite: true.",
            {"path": str(target)},
        )
    return target
