"""MCP server object for Architectural MCP.

The server is built by `create_server()` so that tests can construct an isolated instance.
Transport selection happens in `__main__.py`.
"""

from mcp.server import MCPServer
from mcp.types import ToolAnnotations

from architectural_mcp import __version__

SERVER_NAME = "architectural-mcp"
PROTOCOL_LABEL = "mcp"


def create_server() -> MCPServer:
    """Build the MCP server with its tools registered."""
    server = MCPServer(name=SERVER_NAME, version=__version__)

    @server.tool(
        name="server_info",
        description="Return the name, version and protocol label of this MCP server.",
        annotations=ToolAnnotations(read_only_hint=True),
    )
    def server_info() -> dict[str, str]:
        return {"name": SERVER_NAME, "version": __version__, "protocol": PROTOCOL_LABEL}

    return server
