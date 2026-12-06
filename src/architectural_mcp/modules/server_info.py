"""Core `server` module: information about this MCP server."""

from __future__ import annotations

from architectural_mcp import __version__
from architectural_mcp.registry import ToolRegistry, ToolSpec

SERVER_NAME = "architectural-mcp"
PROTOCOL_LABEL = "mcp"


class ServerModule:
    name = "server"

    def register(self, registry: ToolRegistry) -> None:
        @registry.tool(
            ToolSpec(
                name="server_info",
                description="Return the name, version and protocol label of this MCP server.",
                read_only=True,
            )
        )
        def server_info() -> dict[str, str]:
            return {"name": SERVER_NAME, "version": __version__, "protocol": PROTOCOL_LABEL}
