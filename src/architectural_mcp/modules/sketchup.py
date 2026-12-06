"""Core `sketchup` module: read-only tools that inspect the SketchUp model through the bridge.

Future SketchUp tools (scene listing, selection, ...) are added here and use `_bridge()`.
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
