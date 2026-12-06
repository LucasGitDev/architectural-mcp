"""In-process tests: list tools and call server_info through the SDK's in-memory client."""

import asyncio
import json

from mcp import Client

from architectural_mcp import __version__
from architectural_mcp.build_info import get_build_info
from architectural_mcp.server import create_server


def test_lists_server_info_tool() -> None:
    async def run() -> list[str]:
        async with Client(create_server()) as client:
            result = await client.list_tools()
            return [tool.name for tool in result.tools]

    assert asyncio.run(run()) == [
        "server_info",
        "sketchup_get_model_info",
        "sketchup_list_scenes",
        "sketchup_list_tags",
        "sketchup_get_selection",
        "sketchup_get_entity",
    ]


def test_server_info_returns_structured_metadata() -> None:
    async def run():
        async with Client(create_server()) as client:
            return await client.call_tool("server_info", {})

    result = asyncio.run(run())

    info = get_build_info()
    expected = {
        "name": "architectural-mcp",
        "version": __version__,
        "commit": info.commit,
        "dirty": info.dirty,
        "protocol": "mcp",
    }
    assert result.is_error is False
    assert result.structured_content == expected
    assert len(result.content) == 1
    assert json.loads(result.content[0].text) == expected
