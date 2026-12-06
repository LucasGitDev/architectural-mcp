"""The entry point reads config.json: eval_ruby appears only when enabled there."""

import json
import os
import subprocess
import sys
from pathlib import Path

from mcp.types import LATEST_PROTOCOL_VERSION

REPO_ROOT = Path(__file__).resolve().parents[2]


def _list_tools(config_dir: Path) -> tuple[list[str], str]:
    messages = [
        {
            "jsonrpc": "2.0",
            "id": 1,
            "method": "initialize",
            "params": {
                "protocolVersion": LATEST_PROTOCOL_VERSION,
                "capabilities": {},
                "clientInfo": {"name": "test", "version": "0"},
            },
        },
        {"jsonrpc": "2.0", "method": "notifications/initialized"},
        {"jsonrpc": "2.0", "id": 2, "method": "tools/list", "params": {}},
    ]
    env = {**os.environ, "ARCHMCP_CONFIG_DIR": str(config_dir)}
    proc = subprocess.Popen(
        [sys.executable, "-m", "architectural_mcp"],
        cwd=REPO_ROOT,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        env=env,
    )
    try:
        for message in messages:
            proc.stdin.write((json.dumps(message) + "\n").encode())
            proc.stdin.flush()
        listed = None
        while listed is None:
            line = proc.stdout.readline()
            assert line, "server closed stdout before answering tools/list"
            response = json.loads(line)
            if response.get("id") == 2:
                listed = response
    finally:
        proc.stdin.close()
        proc.wait(timeout=10)
    stderr = proc.stderr.read().decode()
    return [t["name"] for t in listed["result"]["tools"]], stderr


def test_default_config_has_no_eval_ruby(tmp_path) -> None:
    names, _ = _list_tools(tmp_path)
    assert names == [
        "server_info",
        "sketchup_get_model_info",
        "sketchup_list_scenes",
        "sketchup_list_tags",
        "sketchup_get_selection",
        "sketchup_get_entity",
    ]


def test_config_enables_eval_ruby(tmp_path) -> None:
    (tmp_path / "config.json").write_text(json.dumps({"eval_ruby": {"enabled": True}}))
    names, stderr = _list_tools(tmp_path)
    assert "eval_ruby" in names
    assert "eval_ruby is ENABLED" in stderr


def test_invalid_config_falls_back_to_safe_defaults(tmp_path) -> None:
    (tmp_path / "config.json").write_text("{not json")
    names, stderr = _list_tools(tmp_path)
    assert names == [
        "server_info",
        "sketchup_get_model_info",
        "sketchup_list_scenes",
        "sketchup_list_tags",
        "sketchup_get_selection",
        "sketchup_get_entity",
    ]
    assert "invalid configuration" in stderr
