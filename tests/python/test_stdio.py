"""Subprocess test: run `python -m architectural_mcp` over stdio and speak JSON-RPC to it.

Checks that stdout carries only JSON-RPC 2.0 messages and that the process exits once stdin
is closed.
"""

import json
import queue
import subprocess
import sys
import threading
from pathlib import Path

from mcp.types import LATEST_PROTOCOL_VERSION

REPO_ROOT = Path(__file__).resolve().parents[2]
RESPONSE_TIMEOUT_S = 10
EXIT_TIMEOUT_S = 5


def _send(proc: subprocess.Popen[bytes], message: dict[str, object]) -> None:
    assert proc.stdin is not None
    proc.stdin.write((json.dumps(message) + "\n").encode("utf-8"))
    proc.stdin.flush()


def _reader(stream, lines: queue.Queue[bytes | None]) -> None:
    for raw in iter(stream.readline, b""):
        lines.put(raw)
    lines.put(None)


def _next_line(lines: queue.Queue[bytes | None]) -> bytes:
    raw = lines.get(timeout=RESPONSE_TIMEOUT_S)
    assert raw is not None, "server closed stdout before answering"
    return raw


def _parse_jsonrpc(raw: bytes) -> dict[str, object]:
    assert raw.endswith(b"\n"), f"line is not newline-terminated: {raw!r}"
    message = json.loads(raw.decode("utf-8"))
    assert isinstance(message, dict), f"not a JSON object: {raw!r}"
    assert message.get("jsonrpc") == "2.0", f"not JSON-RPC 2.0: {raw!r}"
    return message


def test_stdio_session_emits_only_jsonrpc_and_exits_on_eof() -> None:
    proc = subprocess.Popen(
        [sys.executable, "-m", "architectural_mcp"],
        cwd=REPO_ROOT,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    assert proc.stdout is not None
    lines: queue.Queue[bytes | None] = queue.Queue()
    threading.Thread(target=_reader, args=(proc.stdout, lines), daemon=True).start()

    try:
        _send(
            proc,
            {
                "jsonrpc": "2.0",
                "id": 1,
                "method": "initialize",
                "params": {
                    "protocolVersion": LATEST_PROTOCOL_VERSION,
                    "capabilities": {},
                    "clientInfo": {"name": "architectural-mcp-test", "version": "0"},
                },
            },
        )
        init = _parse_jsonrpc(_next_line(lines))
        assert init["id"] == 1
        assert "result" in init, init

        _send(proc, {"jsonrpc": "2.0", "method": "notifications/initialized"})

        _send(proc, {"jsonrpc": "2.0", "id": 2, "method": "tools/list", "params": {}})
        listed = _parse_jsonrpc(_next_line(lines))
        assert listed["id"] == 2
        assert [t["name"] for t in listed["result"]["tools"]] == [
            "server_info",
            "sketchup_get_model_info",
            "sketchup_list_scenes",
            "sketchup_list_tags",
            "sketchup_get_selection",
            "sketchup_get_entity",
        ]

        _send(
            proc,
            {
                "jsonrpc": "2.0",
                "id": 3,
                "method": "tools/call",
                "params": {"name": "server_info", "arguments": {}},
            },
        )
        called = _parse_jsonrpc(_next_line(lines))
        assert called["id"] == 3
        assert called["result"]["structuredContent"]["name"] == "architectural-mcp"
        assert called["result"]["isError"] is False
    finally:
        assert proc.stdin is not None
        proc.stdin.close()

    # Everything the server still writes until EOF must also be JSON-RPC.
    while True:
        raw = lines.get(timeout=EXIT_TIMEOUT_S)
        if raw is None:
            break
        _parse_jsonrpc(raw)

    try:
        returncode = proc.wait(timeout=EXIT_TIMEOUT_S)
    except subprocess.TimeoutExpired:  # pragma: no cover - failure path
        proc.kill()
        proc.wait()
        raise AssertionError("server did not exit within a few seconds of stdin EOF") from None

    stderr = proc.stderr.read().decode("utf-8") if proc.stderr else ""
    assert returncode == 0, stderr
