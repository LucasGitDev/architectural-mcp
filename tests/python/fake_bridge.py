"""Scripted fake of the SketchUp extension bridge (bridge-protocol.md) for client tests.

The fake listens on 127.0.0.1 with an ephemeral port. It validates `bridge.hello`, then serves
requests with per-method handlers. Tests can replace a handler through `FakeBridge.handlers`.

Built-in methods:

- `bridge.ping`: returns a fixed pong.
- `fake.echo`: returns the request params as the result.
- `fake.hang`: never answers.
- `fake.drop`: closes the connection without answering.
- `fake.partial`: writes half a line and closes.
- `fake.malformed`: writes a line that is not JSON.
- `fake.wrong_id`: answers with an id that does not match the request.
- `fake.error`: answers with the error object given in params.
"""

from __future__ import annotations

import asyncio
import hmac
import json
import os
from collections import Counter
from collections.abc import Awaitable, Callable
from pathlib import Path
from typing import Any

from architectural_mcp import __version__
from architectural_mcp.build_info import get_build_info

TOKEN = "ab" * 32  # 64 hex characters, as the extension generates.
PROTOCOL_VERSION = 1

Handler = Callable[["FakeBridge", asyncio.StreamWriter, dict[str, Any]], Awaitable[None]]


async def _send(writer: asyncio.StreamWriter, message: dict[str, Any]) -> None:
    writer.write(json.dumps(message, separators=(",", ":")).encode("utf-8") + b"\n")
    await writer.drain()


async def _echo(fake: FakeBridge, writer: asyncio.StreamWriter, request: dict[str, Any]) -> None:
    await _send(writer, {"id": request["id"], "result": request["params"]})


async def _bridge_ping(
    fake: FakeBridge, writer: asyncio.StreamWriter, request: dict[str, Any]
) -> None:
    result = {"pong": True, "time": "2026-12-06T12:00:00Z"}
    await _send(writer, {"id": request["id"], "result": result})


async def _hang(fake: FakeBridge, writer: asyncio.StreamWriter, request: dict[str, Any]) -> None:
    await asyncio.sleep(3600)  # Cancelled when the fake shuts down or the client closes.


async def _drop(fake: FakeBridge, writer: asyncio.StreamWriter, request: dict[str, Any]) -> None:
    writer.close()


async def _partial(fake: FakeBridge, writer: asyncio.StreamWriter, request: dict[str, Any]) -> None:
    writer.write(b'{"id":"r-')
    await writer.drain()
    writer.close()


async def _malformed(
    fake: FakeBridge, writer: asyncio.StreamWriter, request: dict[str, Any]
) -> None:
    writer.write(b"this is not json\n")
    await writer.drain()


async def _wrong_id(
    fake: FakeBridge, writer: asyncio.StreamWriter, request: dict[str, Any]
) -> None:
    await _send(writer, {"id": "someone-else", "result": {}})


async def _error(fake: FakeBridge, writer: asyncio.StreamWriter, request: dict[str, Any]) -> None:
    await _send(writer, {"id": request["id"], "error": request["params"]})


async def _unknown_method(
    fake: FakeBridge, writer: asyncio.StreamWriter, request: dict[str, Any]
) -> None:
    error = {"code": "unknown_method", "message": "not served", "data": {}}
    await _send(writer, {"id": request["id"], "error": error})


DEFAULT_HANDLERS: dict[str, Handler] = {
    "bridge.ping": _bridge_ping,
    "fake.echo": _echo,
    "fake.hang": _hang,
    "fake.drop": _drop,
    "fake.partial": _partial,
    "fake.malformed": _malformed,
    "fake.wrong_id": _wrong_id,
    "fake.error": _error,
}


class FakeBridge:
    """Async context manager that runs the fake server for the duration of a test."""

    def __init__(self, *, token: str = TOKEN) -> None:
        self.token = token
        self.handlers: dict[str, Handler] = dict(DEFAULT_HANDLERS)
        self.hello_attempts = 0
        self.connections = 0
        self.method_counts: Counter[str] = Counter()
        self.requests: list[dict[str, Any]] = []
        self.hello_result: dict[str, Any] = {
            "protocol_version": PROTOCOL_VERSION,
            "extension_version": __version__,
            "extension_commit": get_build_info().commit,
            "sketchup_version": "25.0.0",
            "ruby_version": "3.2.0",
            "methods": sorted(DEFAULT_HANDLERS),
            "eval_ruby_enabled": False,
        }
        self.port = 0
        self._server: asyncio.Server | None = None
        self._tasks: set[asyncio.Task[None]] = set()
        self._writers: set[asyncio.StreamWriter] = set()

    async def __aenter__(self) -> FakeBridge:
        self._server = await asyncio.start_server(self._on_connect, "127.0.0.1", 0)
        self.port = self._server.sockets[0].getsockname()[1]
        return self

    async def __aexit__(self, *exc_info: object) -> None:
        for task in list(self._tasks):
            task.cancel()
        if self._tasks:
            await asyncio.gather(*self._tasks, return_exceptions=True)
        for writer in list(self._writers):
            writer.close()
        assert self._server is not None
        self._server.close()
        await asyncio.wait_for(self._server.wait_closed(), 2)

    def write_runtime_file(
        self, directory: Path, *, port: int | None = None, token: str | None = None
    ) -> Path:
        """Write a `bridge.json` pointing at this fake, with the current pid (always alive)."""
        payload = {
            "protocol_version": PROTOCOL_VERSION,
            "port": port or self.port,
            "token": self.token if token is None else token,
            "pid": os.getpid(),
            "started_at": "2026-12-06T12:00:00Z",
        }
        path = directory / "bridge.json"
        path.write_text(json.dumps(payload), encoding="utf-8")
        return path

    async def _on_connect(self, reader: asyncio.StreamReader, writer: asyncio.StreamWriter) -> None:
        task = asyncio.current_task()
        assert task is not None
        self._tasks.add(task)
        self._writers.add(writer)
        self.connections += 1
        try:
            await self._serve(reader, writer)
        except ConnectionError:
            pass
        finally:
            writer.close()
            self._writers.discard(writer)
            self._tasks.discard(task)

    async def _serve(self, reader: asyncio.StreamReader, writer: asyncio.StreamWriter) -> None:
        hello = await _read_message(reader)
        if hello is None:
            return
        if hello.get("method") != "bridge.hello":
            error = {"code": "auth_required", "message": "first message must be hello", "data": {}}
            await _send(writer, {"id": hello.get("id"), "error": error})
            return
        self.hello_attempts += 1
        params = hello.get("params") or {}
        supplied = str(params.get("token", "")).encode("utf-8")
        if not hmac.compare_digest(supplied, self.token.encode("utf-8")):
            error = {"code": "auth_failed", "message": "wrong token", "data": {}}
            await _send(writer, {"id": hello["id"], "error": error})
            return
        await _send(writer, {"id": hello["id"], "result": self.hello_result})
        while True:
            request = await _read_message(reader)
            if request is None:
                return
            self.requests.append(request)
            self.method_counts[request["method"]] += 1
            handler = self.handlers.get(request["method"], _unknown_method)
            await handler(self, writer, request)
            if writer.is_closing():
                return


async def _read_message(reader: asyncio.StreamReader) -> dict[str, Any] | None:
    line = await reader.readline()
    if not line:
        return None
    message: dict[str, Any] = json.loads(line)
    return message
