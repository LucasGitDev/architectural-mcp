"""Core `server` module: information about this MCP server."""

from __future__ import annotations

from architectural_mcp import __version__
from architectural_mcp.build_info import get_build_info
from architectural_mcp.registry import ToolRegistry, ToolSpec

SERVER_NAME = "architectural-mcp"
PROTOCOL_LABEL = "mcp"


class ServerModule:
    name = "server"

    def register(self, registry: ToolRegistry) -> None:
        @registry.tool(
            ToolSpec(
                name="server_info",
                description="Return the name, version, git commit and protocol of this MCP server.",
                read_only=True,
            )
        )
        def server_info() -> dict[str, str | bool]:
            info = get_build_info()
            return {
                "name": SERVER_NAME,
                "version": __version__,
                "commit": info.commit,
                "dirty": info.dirty,
                "protocol": PROTOCOL_LABEL,
            }
