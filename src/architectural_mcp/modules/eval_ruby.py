"""Opt-in `eval` module: run arbitrary Ruby inside SketchUp (ADR 0002 section 4).

Registered only when `eval_ruby.enabled` is true in the local configuration. Even then, the
SketchUp extension shows a modal dialog with the code and runs it only if the user answers
Yes. The MCP client's own permission prompt is the first confirmation; the modal is the
second and cannot be disabled.

Risk: Ruby `eval` inside SketchUp has the full access of the SketchUp process (files, shell,
network). Client-side approval can be bypassed with allowlists or permission-bypass modes,
which is why the extension-side modal is mandatory.
"""

from __future__ import annotations

from typing import Any

from architectural_mcp.errors import ErrorCode, ToolInputError
from architectural_mcp.registry import ToolRegistry, ToolSpec

# The modal blocks until the user answers (bridge-protocol.md section 11.1).
EVAL_TIMEOUT_S = 300.0


class EvalModule:
    name = "eval"

    def register(self, registry: ToolRegistry) -> None:
        @registry.tool(
            ToolSpec(
                name="eval_ruby",
                description=(
                    "Run Ruby code inside SketchUp and return its result as text. Disabled by "
                    "default. Every call shows the code in a SketchUp dialog and runs only if "
                    "the user answers Yes. Prefer the typed tools; use this only when none fits."
                ),
                destructive=True,
                opt_in="eval_ruby",
                confirmed_in_extension=True,
            )
        )
        async def eval_ruby(code: str) -> dict[str, Any]:
            if registry.bridge is None:
                raise ToolInputError(
                    ErrorCode.BRIDGE_UNAVAILABLE, "The SketchUp bridge is not configured."
                )
            return await registry.bridge.request(
                "eval.ruby", {"code": code}, idempotent=False, timeout_s=EVAL_TIMEOUT_S
            )
