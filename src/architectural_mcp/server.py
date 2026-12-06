"""MCP server object for Architectural MCP.

The server is built by `create_server()` so that tests can construct an isolated instance.
Tools come from tool modules registered through a `ToolRegistry` (see registry.py).
Transport selection happens in `__main__.py`.
"""

from __future__ import annotations

from collections.abc import Iterable

from mcp.server import MCPServer

from architectural_mcp import __version__
from architectural_mcp.modules import DEFAULT_MODULES
from architectural_mcp.modules.server_info import SERVER_NAME
from architectural_mcp.registry import BridgeLike, Settings, ToolModule, ToolRegistry

__all__ = ["SERVER_NAME", "create_server"]


def create_server(
    settings: Settings | None = None,
    bridge: BridgeLike | None = None,
    modules: Iterable[ToolModule] = DEFAULT_MODULES,
) -> MCPServer:
    """Build the MCP server and register every module's tools."""
    server = MCPServer(name=SERVER_NAME, version=__version__)
    effective = settings or Settings()
    names: set[str] = set()
    for module in modules:
        if module.name in names:
            raise ValueError(f"duplicate tool module {module.name!r}")
        names.add(module.name)
        module.register(
            ToolRegistry(server=server, module_name=module.name, settings=effective, bridge=bridge)
        )
    return server
