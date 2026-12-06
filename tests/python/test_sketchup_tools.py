"""The `sketchup` module: model info tool, through a fake bridge."""

import asyncio
from typing import Any

from mcp import Client

from architectural_mcp.errors import BridgeError, ErrorCode
from architectural_mcp.modules.sketchup import MODEL_INFO_DESCRIPTION
from architectural_mcp.server import create_server

MODEL_INFO: dict[str, Any] = {
    "path": "C:/Projects/house.skp",
    "title": "house",
    "modified": False,
    "length_unit": "meters",
    "length_precision": 3,
    "bounds_m": {"min": {"x": 0.0, "y": 0.0, "z": 0.0}, "max": {"x": 10.0, "y": 8.0, "z": 3.0}},
    "entities": 42,
    "scenes": 3,
    "tags": 5,
    "sketchup_version": "25.0.0",
}


class FakeBridge:
    def __init__(self, result: dict[str, Any] | None = None, error: Exception | None = None):
        self.calls: list[tuple[str, dict[str, Any], bool, float | None]] = []
        self.result = MODEL_INFO if result is None else result
        self.error = error

    async def request(self, method, params=None, *, idempotent, timeout_s=None):
        self.calls.append((method, params or {}, idempotent, timeout_s))
        if self.error is not None:
            raise self.error
        return self.result


def _call(server, name: str):
    async def run():
        async with Client(server) as client:
            return await client.call_tool(name, {})

    return asyncio.run(run())


def _tools(server):
    async def run():
        async with Client(server) as client:
            return (await client.list_tools()).tools

    return asyncio.run(run())


def test_model_info_returns_the_bridge_result_unchanged() -> None:
    bridge = FakeBridge()
    result = _call(create_server(bridge=bridge), "sketchup_get_model_info")
    assert result.is_error is False
    assert result.structured_content == MODEL_INFO


def test_model_info_calls_the_bridge_as_an_idempotent_request() -> None:
    bridge = FakeBridge()
    _call(create_server(bridge=bridge), "sketchup_get_model_info")
    assert bridge.calls == [("sketchup.get_model_info", {}, True, None)]


def test_unsaved_model_is_reported_with_empty_path_and_no_bounds() -> None:
    unsaved = {**MODEL_INFO, "path": "", "title": "", "modified": True, "bounds_m": None}
    result = _call(create_server(bridge=FakeBridge(result=unsaved)), "sketchup_get_model_info")
    assert result.is_error is False
    assert result.structured_content["path"] == ""
    assert result.structured_content["modified"] is True
    assert result.structured_content["bounds_m"] is None


def test_modified_saved_model_is_reported_as_modified() -> None:
    modified = {**MODEL_INFO, "modified": True}
    result = _call(create_server(bridge=FakeBridge(result=modified)), "sketchup_get_model_info")
    assert result.structured_content["path"] == "C:/Projects/house.skp"
    assert result.structured_content["modified"] is True


def test_not_found_from_the_bridge_maps_to_is_error() -> None:
    bridge = FakeBridge(error=BridgeError(ErrorCode.NOT_FOUND, "No model."))
    result = _call(create_server(bridge=bridge), "sketchup_get_model_info")
    assert result.is_error is True
    assert result.structured_content == {
        "error": {"code": "not_found", "message": "No model.", "data": {}}
    }


def test_operation_failed_from_the_bridge_maps_to_is_error() -> None:
    error = BridgeError(ErrorCode.OPERATION_FAILED, "failed", {"exception": "NoMethodError"})
    result = _call(create_server(bridge=FakeBridge(error=error)), "sketchup_get_model_info")
    assert result.is_error is True
    assert result.structured_content["error"]["code"] == "operation_failed"
    assert result.structured_content["error"]["data"] == {"exception": "NoMethodError"}


def test_without_a_bridge_the_call_is_refused_as_bridge_unavailable() -> None:
    result = _call(create_server(), "sketchup_get_model_info")
    assert result.is_error is True
    assert result.structured_content["error"]["code"] == "bridge_unavailable"


def test_tool_is_annotated_read_only_and_idempotent() -> None:
    tools = {tool.name: tool for tool in _tools(create_server())}
    annotations = tools["sketchup_get_model_info"].annotations
    assert annotations.read_only_hint is True
    assert annotations.idempotent_hint is True
    assert annotations.destructive_hint is False


def test_description_documents_fields_and_asks_to_save() -> None:
    for field in (
        "path",
        "title",
        "modified",
        "length_unit",
        "length_precision",
        "bounds_m",
        "entities",
        "scenes",
        "tags",
        "sketchup_version",
    ):
        assert f"`{field}`" in MODEL_INFO_DESCRIPTION
    assert "ask the user to save" in MODEL_INFO_DESCRIPTION
