"""Protocol compatibility: the Python BridgeClient against the real Ruby BridgeServer.

The Ruby server runs outside SketchUp (tests/integration/ruby_bridge_runner.rb) with a plain
loop instead of UI.start_timer. This proves both sides speak the same protocol; behaviour
inside SketchUp stays UNVERIFIED until the Windows validation pack.
"""

import asyncio
import json
import os
import shutil
import socket
import subprocess
import time
from collections.abc import Iterator
from pathlib import Path

import pytest

from architectural_mcp.bridge import BridgeClient
from architectural_mcp.bridge.config import RuntimeInfo, read_runtime_file
from architectural_mcp.errors import BridgeError

REPO_ROOT = Path(__file__).resolve().parents[2]
RUNNER = REPO_ROOT / "tests" / "integration" / "ruby_bridge_runner.rb"

pytestmark = pytest.mark.skipif(shutil.which("ruby") is None, reason="ruby not installed")


@pytest.fixture
def ruby_bridge(tmp_path: Path) -> Iterator[Path]:
    env = {**os.environ, "ARCHMCP_CONFIG_DIR": str(tmp_path)}
    proc = subprocess.Popen(
        ["ruby", str(RUNNER)],
        env=env,
        stdin=subprocess.PIPE,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE,
    )
    runtime = tmp_path / "bridge.json"
    deadline = time.monotonic() + 10
    while not runtime.exists():
        if proc.poll() is not None or time.monotonic() > deadline:
            proc.kill()
            stderr = proc.stderr.read().decode() if proc.stderr else ""
            raise AssertionError(f"ruby bridge runner did not start: {stderr}")
        time.sleep(0.05)
    try:
        yield runtime
    finally:
        assert proc.stdin is not None
        proc.stdin.close()
        proc.wait(timeout=10)
    assert not runtime.exists(), "the Ruby server must delete bridge.json on stop"


def _client(runtime: Path, **kwargs) -> BridgeClient:
    return BridgeClient(runtime_loader=lambda: read_runtime_file(runtime), **kwargs)


def test_handshake_ping_and_echo(ruby_bridge: Path) -> None:
    async def run():
        async with _client(ruby_bridge) as client:
            pong = await client.ping()
            echo = await client.request("sketchup.test_echo", {"x": 1}, idempotent=True)
            return client.server_info, pong, echo

    info, pong, echo = asyncio.run(run())
    assert info["protocol_version"] == 1
    assert isinstance(info["extension_commit"], str) and info["extension_commit"]
    assert info["eval_ruby_enabled"] is False
    assert "sketchup.test_echo" in info["methods"]
    assert pong["pong"] is True
    assert echo == {"echo": {"x": 1}}


def test_unknown_method_and_eval_disabled(ruby_bridge: Path) -> None:
    async def run(method: str) -> str:
        async with _client(ruby_bridge) as client:
            try:
                await client.request(method, {}, idempotent=True)
            except BridgeError as error:
                return str(error.code)
        return "no error"

    assert asyncio.run(run("sketchup.nope")) == "unknown_method"
    assert asyncio.run(run("eval.ruby")) == "eval_disabled"


def test_destructive_method_requires_confirm_and_reports_operation(ruby_bridge: Path) -> None:
    async def run():
        async with _client(ruby_bridge) as client:
            try:
                await client.request("sketchup.test_delete", {"id": 7}, idempotent=False)
            except BridgeError as error:
                refused = str(error.code)
            done = await client.request(
                "sketchup.test_delete", {"id": 7, "confirm": True}, idempotent=False
            )
            return refused, done

    refused, done = asyncio.run(run())
    assert refused == "confirmation_required"
    assert done == {"deleted": 7, "operation": "sketchup.test_delete"}


def test_wrong_token_is_refused(ruby_bridge: Path) -> None:
    real = read_runtime_file(ruby_bridge)
    forged = RuntimeInfo(
        protocol_version=real.protocol_version,
        port=real.port,
        token="0" * 64,
        pid=real.pid,
        started_at=real.started_at,
    )

    async def run() -> str:
        async with BridgeClient(runtime_loader=lambda: forged) as client:
            try:
                await client.ping()
            except BridgeError as error:
                return str(error.code)
        return "no error"

    assert asyncio.run(run()) == "auth_failed"


def test_second_client_gets_busy(ruby_bridge: Path) -> None:
    port = json.loads(ruby_bridge.read_text())["port"]

    async def run() -> bytes:
        async with _client(ruby_bridge) as client:
            await client.ping()
            with socket.create_connection(("127.0.0.1", port), timeout=5) as second:
                second.settimeout(5)
                return second.makefile("rb").readline()

    reply = json.loads(asyncio.run(run()))
    assert reply["id"] is None
    assert reply["error"]["code"] == "busy"
