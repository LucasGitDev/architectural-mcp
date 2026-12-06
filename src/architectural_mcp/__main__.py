"""Command-line entry point: runs the MCP server over stdio.

stdout carries only JSON-RPC messages. Logging goes to stderr.
"""

from __future__ import annotations

import logging
import sys

from architectural_mcp.bridge import BridgeClient, load_config
from architectural_mcp.bridge.config import Config, ConfigError
from architectural_mcp.registry import Settings
from architectural_mcp.server import create_server

LOGGER = logging.getLogger("architectural_mcp")


def configure_logging(level: str = "info") -> None:
    logging.basicConfig(
        stream=sys.stderr,
        level=getattr(logging, level.upper(), logging.INFO),
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )


def main() -> None:
    try:
        config = load_config()
    except ConfigError as exc:
        configure_logging()
        LOGGER.error("invalid configuration, using defaults: %s", exc)
        config = Config()
    else:
        configure_logging(config.log_level)
    if config.eval_ruby_enabled:
        LOGGER.warning("eval_ruby is ENABLED by local configuration")
    # The bridge connects lazily on the first tool call that needs SketchUp.
    bridge = BridgeClient(request_timeout_s=config.request_timeout_ms / 1000)
    settings = Settings.from_flags(eval_ruby_enabled=config.eval_ruby_enabled)
    create_server(settings=settings, bridge=bridge).run("stdio")


if __name__ == "__main__":
    main()
