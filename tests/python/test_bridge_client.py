"""BridgeClient against the scripted fake bridge: handshake, correlation, errors and retries."""

from __future__ import annotations

import asyncio
import json
import os
import socket
from pathlib import Path
from typing import Any

import pytest
from fake_bridge import FakeBridge

from architectural_mcp.bridge import BridgeClient, read_runtime_file
from architectural_mcp.bridge.client import BridgeClient as ClientClass
from architectural_mcp.bridge.config import RuntimeInfo
from architectural_mcp.bridge.protocol import MAX_MESSAGE_BYTES
from architectural_mcp.errors import BridgeError, ErrorCode, OutcomeUnknownError

REQUEST_TIMEOUT_S = 0.2
WRONG_TOKEN = "cd" * 32


def make_client(loader: Any, **kwargs: Any) -> BridgeClient:
    return BridgeClient(
        runtime_loader=loader,
        request_timeout_s=REQUEST_TIMEOUT_S,
        connect_timeout_s=2.0,
        **kwargs,
    )


def file_loader(path: Path) -> Any:
    return lambda: read_runtime_file(path)


def test_client_is_exported_from_package() -> None:
    assert BridgeClient is ClientClass


def test_handshake_stores_server_info_and_ping_succeeds(tmp_path: Path) -> None:
    async def scenario() -> tuple[dict[str, Any], dict[str, Any] | None, int]:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            async with make_client(file_loader(runtime)) as client:
                pong = await client.ping()
                return pong, client.server_info, fake.hello_attempts

    pong, server_info, hellos = asyncio.run(scenario())

    assert pong == {"pong": True, "time": "2026-12-06T12:00:00Z"}
    assert server_info is not None
    assert "fake.echo" in server_info["methods"]
    assert server_info["eval_ruby_enabled"] is False
    assert hellos == 1


def test_echo_round_trip_uses_string_ids_and_sends_timeout(tmp_path: Path) -> None:
    async def scenario() -> tuple[dict[str, Any], list[dict[str, Any]]]:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            async with make_client(file_loader(runtime)) as client:
                result = await client.request("fake.echo", {"x": 1}, idempotent=True)
            return result, fake.requests

    result, requests = asyncio.run(scenario())

    assert result == {"x": 1}
    assert len(requests) == 1
    assert isinstance(requests[0]["id"], str)
    assert requests[0]["id"].startswith("r-")
    assert requests[0]["timeout_ms"] == 200


def test_concurrent_requests_are_serialized_and_correlated(tmp_path: Path) -> None:
    async def scenario() -> list[dict[str, Any]]:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            async with make_client(file_loader(runtime)) as client:
                calls = [client.request("fake.echo", {"n": n}, idempotent=True) for n in range(5)]
                return list(await asyncio.gather(*calls))

    results = asyncio.run(scenario())

    assert results == [{"n": n} for n in range(5)]


def test_connection_is_reused_across_requests(tmp_path: Path) -> None:
    async def scenario() -> tuple[int, int]:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            async with make_client(file_loader(runtime)) as client:
                await client.ping()
                await client.ping()
            return fake.hello_attempts, fake.connections

    assert asyncio.run(scenario()) == (1, 1)


def test_auth_failure_is_raised_once_and_not_retried(tmp_path: Path) -> None:
    async def scenario() -> tuple[BridgeError, int, int, bool]:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path, token=WRONG_TOKEN)
            calls = 0

            def loader() -> RuntimeInfo:
                nonlocal calls
                calls += 1
                return read_runtime_file(runtime)

            client = make_client(loader)
            try:
                await client.ping()
            except BridgeError as exc:
                error = exc
            else:
                raise AssertionError("expected auth_failed")
            finally:
                await client.close()
            return error, fake.hello_attempts, calls, client.connected

    error, hellos, loader_calls, connected = asyncio.run(scenario())

    assert error.code == ErrorCode.AUTH_FAILED
    assert not isinstance(error, OutcomeUnknownError)
    assert hellos == 1
    assert loader_calls == 1
    assert connected is False


def test_non_idempotent_timeout_is_outcome_unknown(tmp_path: Path) -> None:
    async def scenario() -> BridgeError:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            async with make_client(file_loader(runtime)) as client:
                try:
                    await client.request("fake.hang", {}, idempotent=False)
                except BridgeError as exc:
                    return exc
                raise AssertionError("expected timeout")

    error = asyncio.run(scenario())

    assert isinstance(error, OutcomeUnknownError)
    assert error.code == ErrorCode.TIMEOUT
    assert error.data["outcome"] == "unknown"


def test_idempotent_timeout_is_plain_timeout(tmp_path: Path) -> None:
    async def scenario() -> BridgeError:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            async with make_client(file_loader(runtime)) as client:
                try:
                    await client.request("fake.hang", {}, idempotent=True)
                except BridgeError as exc:
                    return exc
                raise AssertionError("expected timeout")

    error = asyncio.run(scenario())

    assert not isinstance(error, OutcomeUnknownError)
    assert error.code == ErrorCode.TIMEOUT
    assert "outcome" not in error.data


def test_timed_out_non_idempotent_request_is_not_resent(tmp_path: Path) -> None:
    async def scenario() -> tuple[int, int, int]:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            async with make_client(file_loader(runtime)) as client:
                with pytest.raises(OutcomeUnknownError):
                    await client.request("fake.hang", {}, idempotent=False)
                # The next call reconnects (new handshake) and must not replay the hang.
                await client.ping()
                # Also check that an idempotent timeout is not retried automatically.
                with pytest.raises(BridgeError):
                    await client.request("fake.hang", {}, idempotent=True)
                await client.ping()
            return fake.method_counts["fake.hang"], fake.hello_attempts, fake.connections

    hangs, hellos, connections = asyncio.run(scenario())

    assert hangs == 2  # One for the non-idempotent call, one for the idempotent call.
    assert hellos == 3
    assert connections == 3


def test_non_idempotent_request_is_sent_exactly_once_after_timeout(tmp_path: Path) -> None:
    async def scenario() -> int:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            async with make_client(file_loader(runtime)) as client:
                with pytest.raises(OutcomeUnknownError):
                    await client.request("fake.hang", {}, idempotent=False)
                await client.ping()  # Reconnects, which is the trigger for a re-send bug.
                await client.ping()
            return fake.method_counts["fake.hang"]

    assert asyncio.run(scenario()) == 1


@pytest.mark.parametrize("method", ["fake.drop", "fake.partial"])
@pytest.mark.parametrize("idempotent", [True, False])
def test_connection_lost_mid_request(tmp_path: Path, method: str, idempotent: bool) -> None:
    async def scenario() -> BridgeError:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            async with make_client(file_loader(runtime)) as client:
                try:
                    await client.request(method, {}, idempotent=idempotent)
                except BridgeError as exc:
                    return exc
                raise AssertionError("expected connection_lost")

    error = asyncio.run(scenario())

    if idempotent:
        assert not isinstance(error, OutcomeUnknownError)
        assert error.code == ErrorCode.CONNECTION_LOST
    else:
        assert isinstance(error, OutcomeUnknownError)
        assert error.code == ErrorCode.CONNECTION_LOST
        assert error.data["outcome"] == "unknown"


@pytest.mark.parametrize("idempotent", [True, False])
def test_malformed_response_is_a_protocol_error(tmp_path: Path, idempotent: bool) -> None:
    async def scenario() -> BridgeError:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            async with make_client(file_loader(runtime)) as client:
                try:
                    await client.request("fake.malformed", {}, idempotent=idempotent)
                except BridgeError as exc:
                    return exc
                raise AssertionError("expected a protocol error")

    error = asyncio.run(scenario())

    if idempotent:
        assert not isinstance(error, OutcomeUnknownError)
        assert error.code == ErrorCode.PARSE_ERROR
    else:
        assert isinstance(error, OutcomeUnknownError)
        assert error.code == ErrorCode.CONNECTION_LOST
        assert error.data["cause"] == ErrorCode.PARSE_ERROR
        assert "malformed" in error.message


def test_response_with_wrong_id_closes_connection(tmp_path: Path) -> None:
    async def scenario() -> tuple[BridgeError, bool]:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            client = make_client(file_loader(runtime))
            try:
                await client.request("fake.wrong_id", {}, idempotent=True)
            except BridgeError as exc:
                return exc, client.connected
            finally:
                await client.close()
            raise AssertionError("expected a protocol error")

    error, connected = asyncio.run(scenario())

    assert error.code == ErrorCode.INTERNAL_ERROR
    assert connected is False


def test_error_response_maps_to_bridge_error_with_data(tmp_path: Path) -> None:
    params = {
        "code": "confirmation_required",
        "message": "confirm: true is needed",
        "data": {"operation": "Erase"},
    }

    async def scenario() -> BridgeError:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            async with make_client(file_loader(runtime)) as client:
                try:
                    await client.request("fake.error", params, idempotent=False)
                except BridgeError as exc:
                    return exc
                raise AssertionError("expected an error response")

    error = asyncio.run(scenario())

    assert error.code == ErrorCode.CONFIRMATION_REQUIRED
    assert error.data == {"operation": "Erase"}
    # The extension answered, so the outcome is known even for a non-idempotent method.
    assert not isinstance(error, OutcomeUnknownError)


def test_unknown_error_code_is_kept_as_plain_string(tmp_path: Path) -> None:
    async def scenario() -> BridgeError:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            async with make_client(file_loader(runtime)) as client:
                try:
                    await client.request(
                        "fake.error", {"code": "future_code", "message": "m"}, idempotent=True
                    )
                except BridgeError as exc:
                    return exc
                raise AssertionError("expected an error response")

    error = asyncio.run(scenario())

    assert error.code == "future_code"
    assert type(error.code) is str


def test_oversize_request_is_refused_before_sending(tmp_path: Path) -> None:
    async def scenario() -> tuple[BridgeError, int]:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            async with make_client(file_loader(runtime)) as client:
                blob = "x" * MAX_MESSAGE_BYTES
                try:
                    await client.request("fake.echo", {"blob": blob}, idempotent=False)
                except BridgeError as exc:
                    return exc, fake.method_counts["fake.echo"]
                raise AssertionError("expected message_too_large")

    error, sent = asyncio.run(scenario())

    assert error.code == ErrorCode.MESSAGE_TOO_LARGE
    assert not isinstance(error, OutcomeUnknownError)
    assert sent == 0


def test_missing_runtime_file_is_bridge_unavailable(tmp_path: Path) -> None:
    async def scenario() -> BridgeError:
        client = make_client(file_loader(tmp_path / "missing.json"))
        try:
            await client.ping()
        except BridgeError as exc:
            return exc
        finally:
            await client.close()
        raise AssertionError("expected bridge_unavailable")

    assert asyncio.run(scenario()).code == ErrorCode.BRIDGE_UNAVAILABLE


def test_setup_failure_is_retried_once_then_succeeds(tmp_path: Path) -> None:
    async def scenario() -> tuple[dict[str, Any], int]:
        async with FakeBridge() as fake:
            runtime = fake.write_runtime_file(tmp_path)
            calls = 0

            def loader() -> RuntimeInfo:
                nonlocal calls
                calls += 1
                if calls == 1:
                    raise BridgeError(ErrorCode.BRIDGE_UNAVAILABLE, "not yet")
                return read_runtime_file(runtime)

            async with make_client(loader) as client:
                pong = await client.ping()
            return pong, calls

    pong, calls = asyncio.run(scenario())

    assert pong["pong"] is True
    assert calls == 2


def test_refused_connection_is_retried_once_then_reported(tmp_path: Path) -> None:
    with socket.socket() as probe:
        probe.bind(("127.0.0.1", 0))
        closed_port = probe.getsockname()[1]
    runtime_path = tmp_path / "bridge.json"
    payload = {
        "protocol_version": 1,
        "port": closed_port,
        "token": WRONG_TOKEN,
        "pid": os.getpid(),
        "started_at": "2026-12-06T12:00:00Z",
    }
    runtime_path.write_text(json.dumps(payload), encoding="utf-8")

    async def scenario() -> tuple[BridgeError, int]:
        calls = 0

        def loader() -> RuntimeInfo:
            nonlocal calls
            calls += 1
            return read_runtime_file(runtime_path)

        client = make_client(loader)
        try:
            await client.ping()
        except BridgeError as exc:
            return exc, calls
        finally:
            await client.close()
        raise AssertionError("expected bridge_unavailable")

    error, calls = asyncio.run(scenario())

    assert error.code == ErrorCode.BRIDGE_UNAVAILABLE
    assert calls == 2
