"""Local configuration and runtime file access (bridge-protocol.md, section 11).

Directory rules:

- `ARCHMCP_CONFIG_DIR` overrides both the config and the runtime directory (tests, development).
- On Windows: `%APPDATA%\\ArchitecturalMCP` (config, may roam) and
  `%LOCALAPPDATA%\\ArchitecturalMCP` (runtime, must not roam).
- On other platforms the fallback is `~/.config/architectural-mcp` and
  `~/.local/state/architectural-mcp`. Non-Windows paths exist for development only; the bridge
  runs on Windows 11.
"""

from __future__ import annotations

import json
import os
import sys
from collections.abc import Callable, Mapping
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from architectural_mcp.errors import BridgeError, ErrorCode

ENV_CONFIG_DIR = "ARCHMCP_CONFIG_DIR"
CONFIG_FILE_NAME = "config.json"
RUNTIME_FILE_NAME = "bridge.json"
LOG_LEVELS = frozenset({"debug", "info", "warning", "error"})


class ConfigError(ValueError):
    """`config.json` is not valid JSON or has a wrong type or value."""


@dataclass(frozen=True)
class Config:
    """User settings from `config.json`. Keys map to section 11.1 as shown in the comments."""

    bridge_port: int = 0  # bridge.port
    request_timeout_ms: int = 30000  # bridge.request_timeout_ms
    eval_ruby_enabled: bool = False  # eval_ruby.enabled
    log_level: str = "info"  # logging.level


@dataclass(frozen=True)
class RuntimeInfo:
    """Contents of `bridge.json`, written by the extension (section 11.2)."""

    protocol_version: int
    port: int
    token: str
    pid: int
    started_at: str


def _windows_app_dir(env_name: str, fallback_parts: tuple[str, ...]) -> Path:
    base = os.environ.get(env_name) or str(Path.home().joinpath(*fallback_parts))
    return Path(base) / "ArchitecturalMCP"


def config_dir() -> Path:
    """Directory holding `config.json`."""
    override = os.environ.get(ENV_CONFIG_DIR)
    if override:
        return Path(override)
    if sys.platform == "win32":
        return _windows_app_dir("APPDATA", ("AppData", "Roaming"))
    return Path.home() / ".config" / "architectural-mcp"


def runtime_dir() -> Path:
    """Directory holding `bridge.json`."""
    override = os.environ.get(ENV_CONFIG_DIR)
    if override:
        return Path(override)
    if sys.platform == "win32":
        return _windows_app_dir("LOCALAPPDATA", ("AppData", "Local"))
    return Path.home() / ".local" / "state" / "architectural-mcp"


_DESCRIPTIONS: dict[type, str] = {int: "an integer", bool: "true or false", str: "a string"}


def _section(root: Mapping[str, Any], key: str, source: Path) -> Mapping[str, Any]:
    value = root.get(key, {})
    if not isinstance(value, dict):
        raise ConfigError(f"{source}: '{key}' must be a JSON object")
    return value


def _typed(
    section: Mapping[str, Any], key: str, expected: type, default: Any, name: str, source: Path
) -> Any:
    value = section.get(key, default)
    if not isinstance(value, expected) or (expected is int and isinstance(value, bool)):
        raise ConfigError(f"{source}: '{name}' must be {_DESCRIPTIONS[expected]}")
    return value


def load_config(path: Path | None = None) -> Config:
    """Read `config.json`. A missing file yields the defaults. Unknown keys are ignored."""
    config_path = config_dir() / CONFIG_FILE_NAME if path is None else path
    try:
        text = config_path.read_text(encoding="utf-8")
    except FileNotFoundError:
        return Config()
    try:
        root = json.loads(text)
    except ValueError as exc:
        raise ConfigError(f"{config_path}: invalid JSON: {exc}") from exc
    if not isinstance(root, dict):
        raise ConfigError(f"{config_path}: the top level must be a JSON object")

    bridge = _section(root, "bridge", config_path)
    eval_ruby = _section(root, "eval_ruby", config_path)
    logging_section = _section(root, "logging", config_path)

    port = _typed(bridge, "port", int, 0, "bridge.port", config_path)
    if not 0 <= port <= 65535:
        raise ConfigError(f"{config_path}: 'bridge.port' must be between 0 and 65535")
    timeout_ms = _typed(
        bridge, "request_timeout_ms", int, 30000, "bridge.request_timeout_ms", config_path
    )
    if timeout_ms < 1:
        raise ConfigError(f"{config_path}: 'bridge.request_timeout_ms' must be at least 1")
    enabled = _typed(eval_ruby, "enabled", bool, False, "eval_ruby.enabled", config_path)
    level = _typed(logging_section, "level", str, "info", "logging.level", config_path)
    if level not in LOG_LEVELS:
        allowed = ", ".join(sorted(LOG_LEVELS))
        raise ConfigError(f"{config_path}: 'logging.level' must be one of {allowed}")

    return Config(
        bridge_port=port,
        request_timeout_ms=timeout_ms,
        eval_ruby_enabled=enabled,
        log_level=level,
    )


def pid_alive(pid: int) -> bool:
    """Return True when a process with this pid is running.

    On POSIX, `os.kill(pid, 0)` only probes. On Windows, `os.kill` terminates the process for
    any signal except CTRL_C/CTRL_BREAK, so the check uses OpenProcess and GetExitCodeProcess.
    """
    if pid <= 0:
        return False
    if sys.platform == "win32":
        return _pid_alive_windows(pid)
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    except PermissionError:
        return True  # The process exists but belongs to another user.
    return True


def _pid_alive_windows(pid: int) -> bool:  # pragma: no cover - exercised on Windows only
    import ctypes
    from ctypes import wintypes

    process_query_limited_information = 0x1000
    still_active = 259
    error_access_denied = 5
    kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
    kernel32.OpenProcess.restype = wintypes.HANDLE
    handle = kernel32.OpenProcess(process_query_limited_information, False, pid)
    if not handle:
        # Access denied means the process exists but is protected.
        return ctypes.get_last_error() == error_access_denied
    try:
        exit_code = wintypes.DWORD()
        if not kernel32.GetExitCodeProcess(handle, ctypes.byref(exit_code)):
            return True
        return exit_code.value == still_active
    finally:
        kernel32.CloseHandle(handle)


def read_runtime_file(
    path: Path | None = None,
    *,
    pid_checker: Callable[[int], bool] = pid_alive,
) -> RuntimeInfo:
    """Read `bridge.json`. Missing, malformed or stale files raise `bridge_unavailable`.

    The token is never placed in an error message.
    """
    runtime_path = runtime_dir() / RUNTIME_FILE_NAME if path is None else path
    try:
        text = runtime_path.read_text(encoding="utf-8")
    except FileNotFoundError as exc:
        raise BridgeError(
            ErrorCode.BRIDGE_UNAVAILABLE,
            f"bridge runtime file not found at {runtime_path}; start the bridge in SketchUp",
        ) from exc
    info = _parse_runtime(text, runtime_path)
    if not pid_checker(info.pid):
        raise BridgeError(
            ErrorCode.BRIDGE_UNAVAILABLE,
            f"bridge runtime file is stale: process {info.pid} is not running",
        )
    return info


def _parse_runtime(text: str, source: Path) -> RuntimeInfo:
    def malformed(detail: str) -> BridgeError:
        return BridgeError(
            ErrorCode.BRIDGE_UNAVAILABLE, f"bridge runtime file {source} is malformed: {detail}"
        )

    try:
        obj = json.loads(text)
    except ValueError as exc:
        raise malformed("invalid JSON") from exc
    if not isinstance(obj, dict):
        raise malformed("top level must be a JSON object")

    def field(name: str, kind: type) -> Any:
        value = obj.get(name)
        if not isinstance(value, kind) or (kind is int and isinstance(value, bool)):
            raise malformed(f"'{name}' is missing or has the wrong type")
        return value

    port = field("port", int)
    if not 1 <= port <= 65535:
        raise malformed("'port' is out of range")
    token = field("token", str)
    if not token:
        raise malformed("'token' is empty")
    return RuntimeInfo(
        protocol_version=field("protocol_version", int),
        port=port,
        token=token,
        pid=field("pid", int),
        started_at=field("started_at", str),
    )
