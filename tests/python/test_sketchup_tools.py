"""The `sketchup` module: model info tool, through a fake bridge."""

import asyncio
from typing import Any

import pytest
from mcp import Client

from architectural_mcp.errors import BridgeError, ErrorCode
from architectural_mcp.modules.sketchup import (
    GET_ENTITY_DESCRIPTION,
    GET_SELECTION_DESCRIPTION,
    LIST_SCENES_DESCRIPTION,
    LIST_TAGS_DESCRIPTION,
    MODEL_INFO_DESCRIPTION,
)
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


# --- sketchup_list_scenes ---------------------------------------------------------------------

LIST_SCENES: dict[str, Any] = {
    "scenes": [
        {
            "index": 1,
            "name": "Plan",
            "description": "Ground floor",
            "stores_camera": True,
            "perspective": False,
            "camera": {
                "eye": {"x": 5.0, "y": 4.0, "z": 20.0},
                "target": {"x": 5.0, "y": 4.0, "z": 0.0},
                "direction": {"x": 0.0, "y": 0.0, "z": -1.0},
            },
            "section_planes_saved": False,
            "section_active": False,
            "hidden_tags": ["Furniture"],
            "kind": "plan",
        },
        {
            "index": 2,
            "name": "Perspective",
            "description": "",
            "stores_camera": True,
            "perspective": True,
            "camera": {
                "eye": {"x": 1.0, "y": -10.0, "z": 2.0},
                "target": {"x": 5.0, "y": 4.0, "z": 1.0},
                "direction": {"x": 0.0, "y": 0.894427, "z": -0.447214},
            },
            "section_planes_saved": False,
            "section_active": False,
            "hidden_tags": [],
            "kind": "other",
        },
    ],
    "selected_index": 1,
}


def _list_scenes_call(bridge: FakeBridge):
    return _call(create_server(bridge=bridge), "sketchup_list_scenes")


def test_list_scenes_returns_the_bridge_result_unchanged() -> None:
    result = _list_scenes_call(FakeBridge(result=LIST_SCENES))
    assert result.is_error is False
    assert result.structured_content == LIST_SCENES


def test_list_scenes_calls_the_bridge_as_an_idempotent_request() -> None:
    bridge = FakeBridge(result=LIST_SCENES)
    _list_scenes_call(bridge)
    assert bridge.calls == [("sketchup.list_scenes", {}, True, None)]


def test_list_scenes_empty_model_returns_no_scenes() -> None:
    empty = {"scenes": [], "selected_index": None}
    result = _list_scenes_call(FakeBridge(result=empty))
    assert result.is_error is False
    assert result.structured_content == {"scenes": [], "selected_index": None}


def test_list_scenes_bridge_error_maps_to_is_error() -> None:
    bridge = FakeBridge(error=BridgeError(ErrorCode.OPERATION_FAILED, "failed", {"exception": "X"}))
    result = _list_scenes_call(bridge)
    assert result.is_error is True
    assert result.structured_content["error"]["code"] == "operation_failed"


def test_list_scenes_without_a_bridge_is_refused_as_bridge_unavailable() -> None:
    result = _call(create_server(), "sketchup_list_scenes")
    assert result.is_error is True
    assert result.structured_content["error"]["code"] == "bridge_unavailable"


def test_list_scenes_is_annotated_read_only_and_idempotent() -> None:
    tools = {tool.name: tool for tool in _tools(create_server())}
    annotations = tools["sketchup_list_scenes"].annotations
    assert annotations.read_only_hint is True
    assert annotations.idempotent_hint is True
    assert annotations.destructive_hint is False


def test_list_scenes_description_documents_fields() -> None:
    for field in (
        "scenes",
        "selected_index",
        "index",
        "name",
        "description",
        "stores_camera",
        "perspective",
        "camera",
        "eye",
        "target",
        "direction",
        "section_planes_saved",
        "section_active",
        "hidden_tags",
        "kind",
    ):
        assert f"`{field}`" in LIST_SCENES_DESCRIPTION


def test_list_scenes_description_documents_index_base_and_layout_match() -> None:
    assert "1-based" in LIST_SCENES_DESCRIPTION
    assert "Last saved SketchUp View" in LIST_SCENES_DESCRIPTION
    assert "current_scene=" in LIST_SCENES_DESCRIPTION


def test_list_scenes_description_documents_classification_rules() -> None:
    assert "z <= -0.99" in LIST_SCENES_DESCRIPTION
    assert "|direction z| <= 0.01" in LIST_SCENES_DESCRIPTION
    assert "'section'" in LIST_SCENES_DESCRIPTION
    assert "heuristic" in LIST_SCENES_DESCRIPTION
    assert "confirm the kind with the user" in LIST_SCENES_DESCRIPTION


# --- sketchup_list_tags, sketchup_get_selection, sketchup_get_entity ----------------------------

TAGS: dict[str, Any] = {
    "tags": [
        {"name": "Walls", "visible": True, "folder": None},
        {"name": "Dimensions", "visible": False, "folder": "Annotation/Notes"},
    ]
}

SELECTION: dict[str, Any] = {
    "count": 1,
    "truncated": False,
    "entities": [
        {
            "persistent_id": 12,
            "type": "ComponentInstance",
            "name": "Chair #1",
            "tag": "Furniture",
            "bounds_m": {
                "min": {"x": 0.0, "y": 0.0, "z": 0.0},
                "max": {"x": 0.5, "y": 0.5, "z": 0.9},
            },
        }
    ],
}

ENTITY: dict[str, Any] = {
    **SELECTION["entities"][0],
    "definition_name": "Chair",
    "material": None,
}


def _call_with(server, name: str, arguments: dict[str, Any]):
    async def run():
        async with Client(server) as client:
            return await client.call_tool(name, arguments)

    return asyncio.run(run())


def test_list_tags_returns_the_bridge_result_unchanged() -> None:
    result = _call(create_server(bridge=FakeBridge(result=TAGS)), "sketchup_list_tags")
    assert result.is_error is False
    assert result.structured_content == TAGS


def test_list_tags_calls_the_bridge_as_an_idempotent_request() -> None:
    bridge = FakeBridge(result=TAGS)
    _call(create_server(bridge=bridge), "sketchup_list_tags")
    assert bridge.calls == [("sketchup.list_tags", {}, True, None)]


def test_get_selection_returns_the_bridge_result_unchanged() -> None:
    result = _call(create_server(bridge=FakeBridge(result=SELECTION)), "sketchup_get_selection")
    assert result.is_error is False
    assert result.structured_content == SELECTION


def test_get_selection_passes_truncation_through() -> None:
    truncated = {"count": 501, "truncated": True, "entities": SELECTION["entities"]}
    result = _call(create_server(bridge=FakeBridge(result=truncated)), "sketchup_get_selection")
    assert result.structured_content["count"] == 501
    assert result.structured_content["truncated"] is True


def test_get_selection_calls_the_bridge_as_an_idempotent_request() -> None:
    bridge = FakeBridge(result=SELECTION)
    _call(create_server(bridge=bridge), "sketchup_get_selection")
    assert bridge.calls == [("sketchup.get_selection", {}, True, None)]


def test_get_entity_returns_the_bridge_result_unchanged() -> None:
    result = _call_with(
        create_server(bridge=FakeBridge(result=ENTITY)),
        "sketchup_get_entity",
        {"persistent_id": 12},
    )
    assert result.is_error is False
    assert result.structured_content == ENTITY


def test_get_entity_sends_the_persistent_id_as_params() -> None:
    bridge = FakeBridge(result=ENTITY)
    _call_with(create_server(bridge=bridge), "sketchup_get_entity", {"persistent_id": 12})
    assert bridge.calls == [("sketchup.get_entity", {"persistent_id": 12}, True, None)]


def test_get_entity_not_found_from_the_bridge_maps_to_is_error() -> None:
    error = BridgeError(
        ErrorCode.NOT_FOUND, "No entity has persistent_id 99.", {"persistent_id": 99}
    )
    result = _call_with(
        create_server(bridge=FakeBridge(error=error)), "sketchup_get_entity", {"persistent_id": 99}
    )
    assert result.is_error is True
    assert result.structured_content == {
        "error": {
            "code": "not_found",
            "message": "No entity has persistent_id 99.",
            "data": {"persistent_id": 99},
        }
    }


@pytest.mark.parametrize("bad_id", [0, -1, -42])
def test_get_entity_refuses_a_non_positive_id_before_the_bridge(bad_id: int) -> None:
    bridge = FakeBridge()
    result = _call_with(
        create_server(bridge=bridge), "sketchup_get_entity", {"persistent_id": bad_id}
    )
    assert result.is_error is True
    assert result.structured_content["error"]["code"] == "invalid_params"
    assert result.structured_content["error"]["data"] == {"persistent_id": bad_id}
    assert bridge.calls == []


def test_get_entity_refuses_a_non_numeric_id_before_the_bridge() -> None:
    bridge = FakeBridge()
    result = _call_with(
        create_server(bridge=bridge), "sketchup_get_entity", {"persistent_id": "abc"}
    )
    assert result.is_error is True
    assert bridge.calls == []


def test_get_entity_without_a_bridge_is_refused_as_bridge_unavailable() -> None:
    result = _call_with(create_server(), "sketchup_get_entity", {"persistent_id": 12})
    assert result.is_error is True
    assert result.structured_content["error"]["code"] == "bridge_unavailable"


def test_new_sketchup_tools_are_annotated_read_only_and_idempotent() -> None:
    tools = {tool.name: tool for tool in _tools(create_server())}
    for name in ("sketchup_list_tags", "sketchup_get_selection", "sketchup_get_entity"):
        annotations = tools[name].annotations
        assert annotations.read_only_hint is True, name
        assert annotations.idempotent_hint is True, name
        assert annotations.destructive_hint is False, name


def test_tags_description_documents_fields() -> None:
    for field in ("tags", "name", "visible", "folder", "2021.0"):
        assert field in LIST_TAGS_DESCRIPTION


def test_selection_description_documents_fields_and_cap() -> None:
    for field in (
        "count",
        "truncated",
        "entities",
        "persistent_id",
        "type",
        "name",
        "tag",
        "bounds_m",
    ):
        assert f"`{field}`" in GET_SELECTION_DESCRIPTION
    assert "500" in GET_SELECTION_DESCRIPTION


def test_entity_description_documents_fields_and_not_found() -> None:
    for field in ("persistent_id", "definition_name", "material", "bounds_m"):
        assert f"`{field}`" in GET_ENTITY_DESCRIPTION
    assert "not_found" in GET_ENTITY_DESCRIPTION
