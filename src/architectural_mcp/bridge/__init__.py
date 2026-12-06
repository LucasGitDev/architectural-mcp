"""Python side of the bridge protocol: client, configuration and runtime file access."""

from architectural_mcp.bridge.client import BridgeClient
from architectural_mcp.bridge.config import load_config, read_runtime_file

__all__ = ["BridgeClient", "load_config", "read_runtime_file"]
