"""Core `sketchup` module: read-only tools that inspect the SketchUp model through the bridge.

Every tool here uses `_bridge()`. Each tool declares its safety flags in a `ToolSpec`.
"""

from __future__ import annotations

from typing import Any

from architectural_mcp.errors import ErrorCode, ToolInputError
from architectural_mcp.registry import BridgeLike, ToolRegistry, ToolSpec

MODEL_INFO_METHOD = "sketchup.get_model_info"

MODEL_INFO_DESCRIPTION = (
    "Return a read-only summary of the active SketchUp model. Result fields: "
    "`path` (string, empty if the model was never saved), `title` (string), "
    "`modified` (bool, true when there are unsaved changes), `length_unit` (name such as "
    "'meters' or 'millimeters'), `length_precision` (int), `bounds_m` (object with `min` and "
    "`max`, each {x, y, z} in metres, or null for an empty model), `entities` (count of "
    "top-level entities), `scenes` (count of scenes), `tags` (count of tags) and "
    "`sketchup_version` (string). The server never saves the model. If `path` is empty or "
    "`modified` is true, ask the user to save the model in SketchUp before creating LayOut "
    "viewports, because LayOut references the saved .skp file."
)


LIST_SCENES_METHOD = "sketchup.list_scenes"

LIST_SCENES_DESCRIPTION = (
    "Return a read-only list of the scenes (SketchUp pages) of the active model, in model order. "
    "Result fields: `scenes` (array) and `selected_index` (int, the `index` of the scene selected "
    "in SketchUp, or null when none is selected). Each scene has: `index` (int, 1-based: index 0 "
    "is LayOut's default 'Last saved SketchUp View', which is not in this list; these numbers "
    "match LayOut's SketchUpModel#current_scene=, so use them as `scene` indices in "
    "layout_create_sheets); `name` and `description` (strings); `stores_camera` (bool, the scene "
    "stores a camera); `perspective` (bool); `camera` (object: `eye` and `target` as {x, y, z} in "
    "metres, `direction` as a unit vector {x, y, z} rounded to 6 decimals; UNVERIFIED what a scene "
    "that does not store a camera reports); `section_planes_saved` (bool, the scene stores section "
    "planes); `section_active` (bool, an active section plane is reported for the scene; "
    "UNVERIFIED whether this reflects the saved state); `hidden_tags` (array of tag names from the "
    "scene's layer overrides; UNVERIFIED that these are the hidden tags); and `kind`, a heuristic "
    "that is "
    "one of 'plan', 'elevation', 'section' or 'other'. Rules for `kind`, applied in this order: "
    "'plan' = orthographic and direction z <= -0.99 (looking down; a downward view with a section "
    "plane is still 'plan'); 'elevation' = orthographic, |direction z| <= 0.01 and no section "
    "planes saved; 'section' = orthographic with section planes saved or active; 'other' = "
    "anything else, including perspective and oblique orthographic views. `kind` is a heuristic: "
    "when it is ambiguous or does not match the scene name, confirm the kind with the user before "
    "relying on it. The server never changes the model."
)


LIST_TAGS_METHOD = "sketchup.list_tags"

LIST_TAGS_DESCRIPTION = (
    "Return a read-only list of the tags (SketchUp layers) of the active model, in model order. "
    "Result field: `tags` (array). Each tag has: `name` (string), `visible` (bool, the tag is "
    "visible in the model's default state) and `folder` (string, the tag folder path with folder "
    "names joined by '/' from the outermost folder down, or null when the tag is directly under "
    "the model; tag folders need SketchUp 2021.0 or later). The server never changes the model."
)

GET_SELECTION_METHOD = "sketchup.get_selection"

GET_SELECTION_DESCRIPTION = (
    "Return a read-only summary of the entities selected in the active model. Result fields: "
    "`count` (int, the number of selected entities), `truncated` (bool, true when more than 500 "
    "entities are selected and only the first 500 are returned) and `entities` (array of entity "
    "summaries, at most 500). Each entity summary has: `persistent_id` (int, identifies the entity "
    "across save and reopen; use it with sketchup_get_entity), `type` (string, the SketchUp "
    "typename such as 'Group' or 'ComponentInstance'), `name` (string or null), `tag` (string, the "
    "name of the entity's tag, or null), and `bounds_m` (object with `min` and `max`, each "
    "{x, y, z} in metres, or null when the entity has no bounds). The server never changes the "
    "model."
)

GET_ENTITY_METHOD = "sketchup.get_entity"

GET_ENTITY_DESCRIPTION = (
    "Return a read-only summary of one entity of the active model, found by `persistent_id` (an "
    "integer of 1 or more, as returned by sketchup_get_selection). Result fields: `persistent_id`, "
    "`type`, `name`, `tag` and `bounds_m`, with the same meaning as in sketchup_get_selection, "
    "plus "
    "`definition_name` (string, the component or group definition name for a component instance "
    "or a group, otherwise null) and `material` (string, the material name, or null when none is "
    "applied). A persistent_id that matches no entity returns the error code `not_found` with "
    "`data.persistent_id`. The server never changes the model."
)


def _bridge(registry: ToolRegistry) -> BridgeLike:
    """Return the bridge for a tool call, or refuse the call when no bridge is configured."""
    if registry.bridge is None:
        raise ToolInputError(ErrorCode.BRIDGE_UNAVAILABLE, "The SketchUp bridge is not configured.")
    return registry.bridge


class SketchUpModule:
    name = "sketchup"

    def register(self, registry: ToolRegistry) -> None:
        @registry.tool(
            ToolSpec(
                name="sketchup_get_model_info",
                description=MODEL_INFO_DESCRIPTION,
                read_only=True,
                idempotent=True,
            )
        )
        async def sketchup_get_model_info() -> dict[str, Any]:
            return await _bridge(registry).request(MODEL_INFO_METHOD, {}, idempotent=True)

        @registry.tool(
            ToolSpec(
                name="sketchup_list_scenes",
                description=LIST_SCENES_DESCRIPTION,
                read_only=True,
                idempotent=True,
            )
        )
        async def sketchup_list_scenes() -> dict[str, Any]:
            return await _bridge(registry).request(LIST_SCENES_METHOD, {}, idempotent=True)

        @registry.tool(
            ToolSpec(
                name="sketchup_list_tags",
                description=LIST_TAGS_DESCRIPTION,
                read_only=True,
                idempotent=True,
            )
        )
        async def sketchup_list_tags() -> dict[str, Any]:
            return await _bridge(registry).request(LIST_TAGS_METHOD, {}, idempotent=True)

        @registry.tool(
            ToolSpec(
                name="sketchup_get_selection",
                description=GET_SELECTION_DESCRIPTION,
                read_only=True,
                idempotent=True,
            )
        )
        async def sketchup_get_selection() -> dict[str, Any]:
            return await _bridge(registry).request(GET_SELECTION_METHOD, {}, idempotent=True)

        @registry.tool(
            ToolSpec(
                name="sketchup_get_entity",
                description=GET_ENTITY_DESCRIPTION,
                read_only=True,
                idempotent=True,
            )
        )
        async def sketchup_get_entity(persistent_id: int) -> dict[str, Any]:
            # Refused here, before the bridge is called: persistent ids are positive integers.
            if persistent_id < 1:
                raise ToolInputError(
                    ErrorCode.INVALID_PARAMS,
                    "persistent_id must be a positive integer.",
                    {"persistent_id": persistent_id},
                )
            return await _bridge(registry).request(
                GET_ENTITY_METHOD, {"persistent_id": persistent_id}, idempotent=True
            )
