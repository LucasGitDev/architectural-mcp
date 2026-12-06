"""Command-line entry point: runs the MCP server over stdio.

stdout carries only JSON-RPC messages. Logging goes to stderr.
"""

import logging
import sys

from architectural_mcp.server import create_server


def configure_logging() -> None:
    logging.basicConfig(
        stream=sys.stderr,
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )


def main() -> None:
    configure_logging()
    create_server().run("stdio")


if __name__ == "__main__":
    main()
