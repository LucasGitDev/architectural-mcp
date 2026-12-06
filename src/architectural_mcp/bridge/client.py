"""Asyncio client for the SketchUp extension bridge (bridge-protocol.md).

Behaviour summary:

- One request is in flight at a time (section 3). An `asyncio.Lock` serializes calls.
- Connection setup is lazy. Setup failures with `bridge_unavailable` (no runtime file, stale pid,
  refused or unreachable port) are retried once. Every other setup failure, including
  `auth_failed`, is raised immediately.
- Requests are never re-sent automatically, whether idempotent or not (section 9). Only setup is
  retried.
- A timeout or a lost connection closes the connection (section 8). The next call reconnects.
- Outcome rules after a request was written to the socket:
  - an error response from the extension is a known outcome and raises a plain `BridgeError`;
  - `timeout`, `connection_lost` and a malformed or mismatched response are unknown outcomes.
    For a non-idempotent method they raise `OutcomeUnknownError`, with `data["outcome"] ==
    "unknown"`. A malformed or mismatched response becomes `connection_lost` in that case, and
    `data["cause"]` holds the original code. For an idempotent method they raise a plain
    `BridgeError` with the code (`timeout`, `connection_lost`, `parse_error`, and so on).
- A request whose line is over the size limit is refused before anything is sent.
- The token is never logged. Requests and outcomes are logged on `architectural_mcp.bridge`.
"""

from __future__ import annotations

import asyncio
import contextlib
import logging
import time
from collections.abc import Callable, Mapping
from typing import Any

from architectural_mcp import __version__
from architectural_mcp.bridge.config import RuntimeInfo, read_runtime_file
from architectural_mcp.bridge.protocol import (
    MAX_MESSAGE_BYTES,
    PROTOCOL_VERSION,
    decode,
    encode,
    error_from_wire,
)
from architectural_mcp.build_info import UNKNOWN, get_build_info
from architectural_mcp.errors import BridgeError, ErrorCode, OutcomeUnknownError

LOGGER = logging.getLogger("architectural_mcp.bridge")
BRIDGE_HOST = "127.0.0.1"
# Allow one byte more than the limit so that an over-long line is detected, not split.
_STREAM_LIMIT = MAX_MESSAGE_BYTES + 1


def version_mismatches(hello: Mapping[str, Any]) -> list[str]:
    """Compare a `bridge.hello` result with this server's version and commit."""
    own = get_build_info()
    problems = []
    extension_version = hello.get("extension_version")
    if extension_version != own.version:
        problems.append(f"extension version {extension_version!r}, server version {own.version!r}")
    extension_commit = hello.get("extension_commit")
    if extension_commit in (None, UNKNOWN) or own.commit == UNKNOWN:
        problems.append(
            f"commit cannot be compared (extension {extension_commit or UNKNOWN!r}, "
            f"server {own.commit!r})"
        )
    elif extension_commit != own.commit:
        problems.append(f"extension commit {extension_commit!r}, server commit {own.commit!r}")
    return problems


class _ConnectionLost(Exception):
    """The peer closed or reset the connection, or the line was cut off, after a send."""


class _Malformed(Exception):
    """The response could not be parsed or does not belong to the request."""

    def __init__(self, code: ErrorCode | str, message: str) -> None:
        super().__init__(message)
        self.code = code


def _failure(
    method: str,
    idempotent: bool,
    code: ErrorCode | str,
    message: str,
    *,
    cause: ErrorCode | str | None = None,
) -> BridgeError:
    """Build the error for a failed exchange, following the outcome rules in the module doc."""
    data: dict[str, Any] = {"method": method}
    if cause is not None:
        data["cause"] = str(cause)
    if idempotent:
        return BridgeError(code, message, data)
    unknown_code = code if code == ErrorCode.TIMEOUT else ErrorCode.CONNECTION_LOST
    return OutcomeUnknownError(
        unknown_code,
        f"{message}. The request may have reached SketchUp, so check the model state "
        "before retrying.",
        data,
    )


class BridgeClient:
    """Client for one bridge connection. Use `async with` or call `close()`."""

    def __init__(
        self,
        *,
        runtime_loader: Callable[[], RuntimeInfo] = read_runtime_file,
        request_timeout_s: float = 30.0,
        connect_timeout_s: float = 5.0,
        client_name: str = "architectural-mcp",
        client_version: str = __version__,
    ) -> None:
        self._runtime_loader = runtime_loader
        self._request_timeout_s = request_timeout_s
        self._connect_timeout_s = connect_timeout_s
        self._client_info = {"name": client_name, "version": client_version}
        self._lock = asyncio.Lock()
        self._reader: asyncio.StreamReader | None = None
        self._writer: asyncio.StreamWriter | None = None
        self._next_id = 0
        self.server_info: dict[str, Any] | None = None

    @property
    def connected(self) -> bool:
        """True while a connection is open. It does not guarantee the peer is still there."""
        return self._writer is not None

    async def __aenter__(self) -> BridgeClient:
        return self

    async def __aexit__(self, *exc_info: object) -> None:
        await self.close()

    async def connect(self) -> None:
        """Open the connection and complete the handshake. Calling it again is a no-op."""
        async with self._lock:
            await self._ensure_connected()

    async def close(self) -> None:
        """Close the connection. Safe to call more than once."""
        await self._discard_connection()

    async def ping(self) -> dict[str, Any]:
        """Call `bridge.ping`, which is idempotent."""
        return await self.request("bridge.ping", {}, idempotent=True)

    async def request(
        self,
        method: str,
        params: Mapping[str, Any] | None = None,
        *,
        idempotent: bool,
        timeout_s: float | None = None,
    ) -> dict[str, Any]:
        """Send one request and return its `result` object.

        `idempotent` must match the method's declaration in bridge-protocol.md section 7. It
        controls only how a timeout or a lost connection is reported. The request is never
        re-sent. `timeout_s` defaults to the client's request deadline.
        """
        timeout = self._request_timeout_s if timeout_s is None else timeout_s
        async with self._lock:
            if self._reader is not None and self._reader.at_eof():
                # The peer closed while idle. Nothing was sent, so reconnecting is safe.
                await self._discard_connection()
            await self._ensure_connected()
            return await self._exchange(
                method, dict(params or {}), idempotent=idempotent, timeout_s=timeout
            )

    async def _ensure_connected(self) -> None:
        if self._writer is not None:
            return
        try:
            await self._handshake()
        except BridgeError as exc:
            if exc.code != ErrorCode.BRIDGE_UNAVAILABLE:
                raise
            LOGGER.info("bridge unavailable, retrying setup once: %s", exc.message)
            await self._handshake()

    async def _handshake(self) -> None:
        runtime = self._runtime_loader()  # Raises bridge_unavailable when the file is missing.
        try:
            reader, writer = await asyncio.wait_for(
                asyncio.open_connection(BRIDGE_HOST, runtime.port, limit=_STREAM_LIMIT),
                self._connect_timeout_s,
            )
        except (OSError, TimeoutError) as exc:
            raise BridgeError(
                ErrorCode.BRIDGE_UNAVAILABLE,
                f"cannot connect to the bridge on port {runtime.port}: {exc or 'timed out'}",
            ) from exc
        self._reader, self._writer = reader, writer
        try:
            await self._hello(reader, writer, runtime)
        except BaseException:
            await self._discard_connection()
            raise
        LOGGER.info("connected to bridge on port %d", runtime.port)

    async def _hello(
        self, reader: asyncio.StreamReader, writer: asyncio.StreamWriter, runtime: RuntimeInfo
    ) -> None:
        self._next_id += 1
        hello_id = f"h-{self._next_id}"
        message = {
            "id": hello_id,
            "method": "bridge.hello",
            "params": {
                "protocol_version": PROTOCOL_VERSION,
                "token": runtime.token,
                "client": self._client_info,
            },
        }
        LOGGER.debug("send method=bridge.hello id=%s", hello_id)
        try:
            writer.write(encode(message))
            await writer.drain()
            raw = await asyncio.wait_for(reader.readline(), self._connect_timeout_s)
        except TimeoutError as exc:
            raise BridgeError(ErrorCode.TIMEOUT, "bridge handshake timed out") from exc
        except OSError as exc:
            raise BridgeError(
                ErrorCode.CONNECTION_LOST, f"connection failed during handshake: {exc}"
            ) from exc
        except ValueError as exc:  # StreamReader raises ValueError past its limit.
            raise BridgeError(
                ErrorCode.MESSAGE_TOO_LARGE, "handshake response exceeds the size limit"
            ) from exc
        if not raw.endswith(b"\n"):
            raise BridgeError(
                ErrorCode.CONNECTION_LOST, "bridge closed the connection during the handshake"
            )
        response = decode(raw)
        if "error" in response:
            # The extension may answer `busy` or `auth_failed` without a matching id.
            LOGGER.info("handshake rejected: %s", response["error"].get("code"))
            raise error_from_wire(response["error"])
        if response["id"] != hello_id:
            raise BridgeError(ErrorCode.INTERNAL_ERROR, "handshake response id does not match")
        result = response["result"]
        if result.get("protocol_version") != PROTOCOL_VERSION:
            raise BridgeError(
                ErrorCode.PROTOCOL_VERSION_UNSUPPORTED,
                f"extension answered protocol version {result.get('protocol_version')!r}; "
                f"this client speaks {PROTOCOL_VERSION}",
            )
        self.server_info = dict(result)
        self._warn_on_mismatch(self.server_info)

    def _warn_on_mismatch(self, hello: Mapping[str, Any]) -> None:
        """Log a WARNING when the extension and this server are not the same build."""
        for problem in version_mismatches(hello):
            LOGGER.warning("extension/server mismatch: %s", problem)

    async def _exchange(
        self, method: str, params: dict[str, Any], *, idempotent: bool, timeout_s: float
    ) -> dict[str, Any]:
        self._next_id += 1
        request_id = f"r-{self._next_id}"
        line = encode(
            {
                "id": request_id,
                "method": method,
                "params": params,
                "timeout_ms": round(timeout_s * 1000),
            }
        )
        started = time.monotonic()
        LOGGER.debug("send method=%s id=%s idempotent=%s", method, request_id, idempotent)
        failure: BridgeError | None
        try:
            response = await asyncio.wait_for(self._send_and_receive(line, request_id), timeout_s)
        except TimeoutError:
            await self._discard_connection()
            failure = _failure(
                method,
                idempotent,
                ErrorCode.TIMEOUT,
                f"no response to {method} within {timeout_s:g} s",
            )
        except _ConnectionLost as exc:
            await self._discard_connection()
            failure = _failure(method, idempotent, ErrorCode.CONNECTION_LOST, str(exc))
        except _Malformed as exc:
            await self._discard_connection()
            failure = _failure(method, idempotent, exc.code, str(exc), cause=exc.code)
        else:
            failure = None
            if "error" in response:
                failure = error_from_wire(response["error"])

        duration_ms = round((time.monotonic() - started) * 1000)
        if failure is not None:
            LOGGER.info(
                "outcome method=%s id=%s code=%s duration_ms=%d",
                method,
                request_id,
                failure.code,
                duration_ms,
            )
            raise failure
        LOGGER.info(
            "outcome method=%s id=%s code=ok duration_ms=%d", method, request_id, duration_ms
        )
        return response["result"]

    async def _send_and_receive(self, line: bytes, request_id: str) -> dict[str, Any]:
        reader, writer = self._reader, self._writer
        if reader is None or writer is None:
            raise _ConnectionLost("the bridge connection is not open")
        try:
            writer.write(line)
            await writer.drain()
            raw = await reader.readline()
        except OSError as exc:
            raise _ConnectionLost(f"connection error: {exc}") from exc
        except ValueError as exc:  # StreamReader raises ValueError past its limit.
            raise _Malformed(
                ErrorCode.MESSAGE_TOO_LARGE, "response line exceeds the size limit"
            ) from exc
        if not raw.endswith(b"\n"):
            raise _ConnectionLost("the bridge closed the connection before responding")
        try:
            response = decode(raw)
        except BridgeError as exc:
            raise _Malformed(exc.code, f"malformed response: {exc}") from exc
        if response["id"] != request_id:
            raise _Malformed(
                ErrorCode.INTERNAL_ERROR,
                f"response id {response['id']!r} does not match request id {request_id!r}",
            )
        return response

    async def _discard_connection(self) -> None:
        writer = self._writer
        self._reader = None
        self._writer = None
        if writer is None:
            return
        writer.close()
        with contextlib.suppress(OSError):
            await writer.wait_closed()
