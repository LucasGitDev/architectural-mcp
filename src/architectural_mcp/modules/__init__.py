"""Tool modules. Each module registers its tools through a `ToolRegistry`."""

from architectural_mcp.modules.eval_ruby import EvalModule
from architectural_mcp.modules.server_info import ServerModule
from architectural_mcp.modules.sketchup import SketchUpModule

DEFAULT_MODULES = (ServerModule(), SketchUpModule(), EvalModule())

__all__ = ["DEFAULT_MODULES", "EvalModule", "ServerModule", "SketchUpModule"]
