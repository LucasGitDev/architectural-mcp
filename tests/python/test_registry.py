"""Tool registration rules, error mapping, safety flags and the eval_ruby opt-in."""

import asyncio
from typing import Any

import pytest
from mcp import Client
from mcp.server import MCPServer

from architectural_mcp.errors import BridgeError, ErrorCode, OutcomeUnknownError
from architectural_mcp.modules import EvalModule, ServerModule
from architectural_mcp.registry import Settings, ToolRegistry, ToolSpec
from architectural_mcp.safety import ensure_writable, require_confirm
from architectural_mcp.server import create_server


class FakeBridge:
    def __init__(self, result: dict[str, Any] | None = None, error: Exception | None = None):
        self.calls: list[tuple[str, dict[str, Any], bool, float | None]] = []
        self.result = result or {"value": "2"}
        self.error = error

    async def request(self, method, params=None, *, idempotent, timeout_s=None):
        self.calls.append((method, params or {}, idempotent, timeout_s))
        if self.error:
            raise self.error
        return self.result


class SampleModule:
    """A module exercising the safety flags, standing in for future sketchup/layout tools."""

    name = "sample"

    def register(self, registry: ToolRegistry) -> None:
        @registry.tool(ToolSpec(name="sample_delete", description="Delete.", destructive=True))
        def sample_delete(entity_id: int, confirm: bool = False) -> dict[str, int]:
            require_confirm(confirm, f"Deleting entity {entity_id}")
            return {"deleted": entity_id}

        @registry.tool(ToolSpec(name="sample_write", description="Write.", writes_files=True))
        def sample_write(path: str, overwrite: bool = False) -> dict[str, str]:
            return {"path": str(ensure_writable(path, overwrite))}

        @registry.tool(ToolSpec(name="sample_fail", description="Fail.", read_only=True))
        async def sample_fail() -> dict[str, str]:
            raise BridgeError(ErrorCode.NOT_FOUND, "No such scene.", {"scene": "Plan"})


def _call(server: MCPServer, name: str, args: dict[str, Any]):
    async def run():
        async with Client(server) as client:
            return await client.call_tool(name, args)

    return asyncio.run(run())


def _tools(server: MCPServer):
    async def run():
        async with Client(server) as client:
            return (await client.list_tools()).tools

    return asyncio.run(run())


def _server(**kwargs) -> MCPServer:
    return create_server(modules=[ServerModule(), EvalModule(), SampleModule()], **kwargs)


# --- registration rules -------------------------------------------------------------------


def _registry() -> ToolRegistry:
    return ToolRegistry(server=MCPServer(name="t"), module_name="mod")


def test_tool_name_must_carry_module_prefix() -> None:
    with pytest.raises(ValueError, match="must start with 'mod_'"):
        _registry().tool(ToolSpec(name="other_x", description="x", read_only=True))(lambda: {})


def test_destructive_tool_must_declare_confirm_defaulting_to_false() -> None:
    def no_confirm(entity_id: int) -> dict:
        return {}

    def confirm_true(confirm: bool = True) -> dict:
        return {}

    spec = ToolSpec(name="mod_delete", description="x", destructive=True)
    with pytest.raises(ValueError, match="confirm: bool"):
        _registry().tool(spec)(no_confirm)
    with pytest.raises(ValueError, match="default to False"):
        _registry().tool(spec)(confirm_true)


def test_file_writing_tool_must_declare_overwrite() -> None:
    def no_overwrite(path: str) -> dict:
        return {}

    spec = ToolSpec(name="mod_write", description="x", writes_files=True)
    with pytest.raises(ValueError, match="overwrite: bool"):
        _registry().tool(spec)(no_overwrite)


def test_read_only_cannot_be_destructive() -> None:
    with pytest.raises(ValueError, match="read_only excludes"):
        ToolSpec(name="mod_x", description="x", read_only=True, destructive=True)


def test_duplicate_module_names_are_rejected() -> None:
    with pytest.raises(ValueError, match="duplicate tool module"):
        create_server(modules=[ServerModule(), ServerModule()])


def test_annotations_reflect_safety_flags() -> None:
    tools = {tool.name: tool for tool in _tools(_server())}
    assert tools["server_info"].annotations.read_only_hint is True
    assert tools["sample_delete"].annotations.destructive_hint is True
    assert tools["sample_delete"].annotations.read_only_hint is False
    assert tools["sample_write"].annotations.destructive_hint is False


# --- refusal paths and error mapping ----------------------------------------------------------


def test_destructive_tool_refuses_without_confirm() -> None:
    result = _call(_server(), "sample_delete", {"entity_id": 7})
    assert result.is_error is True
    assert result.structured_content["error"]["code"] == "confirmation_required"


def test_destructive_tool_runs_with_confirm() -> None:
    result = _call(_server(), "sample_delete", {"entity_id": 7, "confirm": True})
    assert result.is_error is False
    assert result.structured_content == {"deleted": 7}


def test_file_writing_tool_refuses_existing_file(tmp_path) -> None:
    existing = tmp_path / "sheet.layout"
    existing.write_text("x")
    refused = _call(_server(), "sample_write", {"path": str(existing)})
    assert refused.is_error is True
    assert refused.structured_content["error"]["code"] == "file_exists"
    allowed = _call(_server(), "sample_write", {"path": str(existing), "overwrite": True})
    assert allowed.is_error is False


def test_bridge_error_maps_to_structured_is_error_result() -> None:
    result = _call(_server(), "sample_fail", {})
    assert result.is_error is True
    assert result.structured_content == {
        "error": {"code": "not_found", "message": "No such scene.", "data": {"scene": "Plan"}}
    }
    assert '"code": "not_found"' in result.content[0].text


# --- eval_ruby opt-in -------------------------------------------------------------------------


def test_eval_ruby_absent_by_default() -> None:
    names = [tool.name for tool in _tools(create_server())]
    assert "eval_ruby" not in names
    assert names == [
        "server_info",
        "sketchup_get_model_info",
        "sketchup_list_scenes",
        "sketchup_list_tags",
        "sketchup_get_selection",
        "sketchup_get_entity",
    ]


def test_eval_ruby_present_only_when_enabled() -> None:
    enabled = Settings.from_flags(eval_ruby_enabled=True)
    names = [tool.name for tool in _tools(create_server(settings=enabled))]
    assert "eval_ruby" in names


def test_eval_ruby_calls_bridge_non_idempotently_with_long_timeout() -> None:
    bridge = FakeBridge(result={"value": "2"})
    server = create_server(settings=Settings.from_flags(eval_ruby_enabled=True), bridge=bridge)
    result = _call(server, "eval_ruby", {"code": "1 + 1"})
    assert result.is_error is False
    assert result.structured_content == {"value": "2"}
    assert bridge.calls == [("eval.ruby", {"code": "1 + 1"}, False, 300.0)]


def test_eval_ruby_reports_unknown_outcome_from_bridge() -> None:
    bridge = FakeBridge(error=OutcomeUnknownError(ErrorCode.TIMEOUT, "No response."))
    server = create_server(settings=Settings.from_flags(eval_ruby_enabled=True), bridge=bridge)
    result = _call(server, "eval_ruby", {"code": "1 + 1"})
    assert result.is_error is True
    error = result.structured_content["error"]
    assert error["code"] == "timeout"
    assert error["data"]["outcome"] == "unknown"


def test_eval_ruby_without_bridge_reports_bridge_unavailable() -> None:
    server = create_server(settings=Settings.from_flags(eval_ruby_enabled=True))
    result = _call(server, "eval_ruby", {"code": "1"})
    assert result.structured_content["error"]["code"] == "bridge_unavailable"
