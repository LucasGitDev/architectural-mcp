"""Tool modules. Each module registers its tools through a `ToolRegistry`."""

from architectural_mcp.modules.eval_ruby import EvalModule
from architectural_mcp.modules.server_info import ServerModule

DEFAULT_MODULES = (ServerModule(), EvalModule())

__all__ = ["DEFAULT_MODULES", "EvalModule", "ServerModule"]
