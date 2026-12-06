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
