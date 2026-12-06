"""Configuration, directory rules and runtime file handling (bridge-protocol.md section 11)."""

from __future__ import annotations

import dataclasses
import json
import os
import subprocess
import sys
from pathlib import Path

import pytest

from architectural_mcp.bridge.config import (
    Config,
    ConfigError,
    config_dir,
    load_config,
    pid_alive,
    read_runtime_file,
    runtime_dir,
)
from architectural_mcp.errors import BridgeError, ErrorCode

TOKEN = "ef" * 32


@pytest.fixture
def config_home(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> Path:
    """Point the config and runtime directories at a temp dir so no real user dir is touched."""
    monkeypatch.setenv("ARCHMCP_CONFIG_DIR", str(tmp_path))
    return tmp_path


def test_env_override_sets_both_directories(config_home: Path) -> None:
    assert config_dir() == config_home
    assert runtime_dir() == config_home


def test_non_windows_fallback_directories(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.delenv("ARCHMCP_CONFIG_DIR", raising=False)
    monkeypatch.setenv("HOME", str(tmp_path))

    assert config_dir() == tmp_path / ".config" / "architectural-mcp"
    assert runtime_dir() == tmp_path / ".local" / "state" / "architectural-mcp"


def test_missing_config_file_yields_defaults(config_home: Path) -> None:
    assert load_config() == Config()
    assert Config() == Config(bridge_port=0, request_timeout_ms=30000, eval_ruby_enabled=False)
    assert Config().log_level == "info"


def test_config_is_frozen() -> None:
    with pytest.raises(dataclasses.FrozenInstanceError):
        Config().bridge_port = 1  # type: ignore[misc]


def test_nested_keys_are_parsed(config_home: Path) -> None:
    (config_home / "config.json").write_text(
        json.dumps(
            {
                "bridge": {"port": 5050, "request_timeout_ms": 1500},
                "eval_ruby": {"enabled": True},
                "logging": {"level": "debug"},
            }
        ),
        encoding="utf-8",
    )

    assert load_config() == Config(
        bridge_port=5050, request_timeout_ms=1500, eval_ruby_enabled=True, log_level="debug"
    )


def test_partial_config_keeps_other_defaults(config_home: Path) -> None:
    (config_home / "config.json").write_text('{"bridge": {"port": 7}}', encoding="utf-8")

    config = load_config()

    assert config.bridge_port == 7
    assert config.request_timeout_ms == 30000
    assert config.eval_ruby_enabled is False


def test_unknown_keys_are_ignored(config_home: Path) -> None:
    (config_home / "config.json").write_text('{"future": {"x": 1}}', encoding="utf-8")

    assert load_config() == Config()


def test_invalid_json_is_config_error(config_home: Path) -> None:
    (config_home / "config.json").write_text("{not json", encoding="utf-8")

    with pytest.raises(ConfigError):
        load_config()


@pytest.mark.parametrize(
    "content",
    [
        "[]",
        '{"bridge": []}',
        '{"bridge": {"port": "5050"}}',
        '{"bridge": {"port": true}}',
        '{"bridge": {"port": 70000}}',
        '{"bridge": {"request_timeout_ms": 0}}',
        '{"eval_ruby": {"enabled": "yes"}}',
        '{"logging": {"level": "loud"}}',
    ],
)
def test_wrong_types_or_values_are_config_error(config_home: Path, content: str) -> None:
    (config_home / "config.json").write_text(content, encoding="utf-8")

    with pytest.raises(ConfigError):
        load_config()


def test_config_error_is_a_value_error() -> None:
    assert issubclass(ConfigError, ValueError)


def _runtime_payload(**overrides: object) -> dict[str, object]:
    payload: dict[str, object] = {
        "protocol_version": 1,
        "port": 51234,
        "token": TOKEN,
        "pid": os.getpid(),
        "started_at": "2026-12-06T12:00:00Z",
    }
    payload.update(overrides)
    return payload


def test_read_runtime_file_returns_runtime_info(tmp_path: Path) -> None:
    path = tmp_path / "bridge.json"
    path.write_text(json.dumps(_runtime_payload()), encoding="utf-8")

    info = read_runtime_file(path)

    assert info.protocol_version == 1
    assert info.port == 51234
    assert info.token == TOKEN
    assert info.pid == os.getpid()
    assert info.started_at == "2026-12-06T12:00:00Z"


def test_missing_runtime_file_is_bridge_unavailable(tmp_path: Path) -> None:
    with pytest.raises(BridgeError) as info:
        read_runtime_file(tmp_path / "bridge.json")

    assert info.value.code == ErrorCode.BRIDGE_UNAVAILABLE


def test_stale_runtime_file_uses_injected_pid_checker(tmp_path: Path) -> None:
    path = tmp_path / "bridge.json"
    path.write_text(json.dumps(_runtime_payload(pid=424242)), encoding="utf-8")
    checked: list[int] = []

    def dead(pid: int) -> bool:
        checked.append(pid)
        return False

    with pytest.raises(BridgeError) as info:
        read_runtime_file(path, pid_checker=dead)

    assert info.value.code == ErrorCode.BRIDGE_UNAVAILABLE
    assert checked == [424242]
    assert TOKEN not in info.value.message


@pytest.mark.parametrize(
    "content",
    [
        "not json",
        "[]",
        json.dumps(_runtime_payload(port="51234")),
        json.dumps(_runtime_payload(port=0)),
        json.dumps(_runtime_payload(token="")),
    ],
)
def test_malformed_runtime_file_is_bridge_unavailable(tmp_path: Path, content: str) -> None:
    path = tmp_path / "bridge.json"
    path.write_text(content, encoding="utf-8")

    with pytest.raises(BridgeError) as info:
        read_runtime_file(path, pid_checker=lambda pid: True)

    assert info.value.code == ErrorCode.BRIDGE_UNAVAILABLE
    assert TOKEN not in info.value.message


def test_pid_alive_detects_running_and_exited_processes() -> None:
    assert pid_alive(os.getpid()) is True
    assert pid_alive(0) is False
    assert pid_alive(-1) is False

    child = subprocess.Popen([sys.executable, "-c", "pass"])
    child.wait()

    assert pid_alive(child.pid) is False
