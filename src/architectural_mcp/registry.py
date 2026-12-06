"""Tool module registration, error mapping and safety checks.

Tool modules (server, sketchup, layout, eval, ...) register their MCP tools through a
`ToolRegistry`, never directly on the `MCPServer`. The registry:

- prefixes nothing but checks that each tool name starts with `<module>_`, so modules cannot
  collide;
- turns each tool's safety flags into MCP tool annotations;
- checks signatures when a tool is registered: a destructive tool must take `confirm: bool`
  and a file-writing tool must take `overwrite: bool` (ADR 0002 section 4);
- skips opt-in tools (for example `eval_ruby`) unless the opt-in is enabled in settings;
- maps `ArchitecturalMcpError` raised by a tool to an MCP result with `isError: true` and a
  structured error (docs/architecture/error-model.md).
"""

from __future__ import annotations

import functools
import inspect
import json
from collections.abc import Callable
from dataclasses import dataclass, field
from typing import Any, Protocol

from mcp.server import MCPServer
from mcp.types import CallToolResult, TextContent, ToolAnnotations

from architectural_mcp.errors import ArchitecturalMcpError


class BridgeLike(Protocol):
    """The part of the bridge client that tool modules use (see bridge/client.py)."""

    async def request(
        self,
        method: str,
        params: dict[str, Any] | None = None,
        *,
        idempotent: bool,
        timeout_s: float | None = None,
    ) -> dict[str, Any]: ...


@dataclass(frozen=True)
class Settings:
    """Server settings that affect which tools exist."""

    enabled_opt_ins: frozenset[str] = frozenset()

    @classmethod
    def from_flags(cls, *, eval_ruby_enabled: bool = False) -> Settings:
        return cls(enabled_opt_ins=frozenset({"eval_ruby"} if eval_ruby_enabled else set()))


@dataclass(frozen=True)
class ToolSpec:
    """Safety-relevant description of one tool."""

    name: str
    description: str
    read_only: bool = False
    destructive: bool = False
    writes_files: bool = False
    idempotent: bool = False
    opt_in: str | None = None
    # True when the extension asks a human in SketchUp before running the call (eval_ruby).
    # Such a destructive tool does not need a `confirm` parameter: the modal is the confirm.
    confirmed_in_extension: bool = False

    def __post_init__(self) -> None:
        if self.read_only and (self.destructive or self.writes_files):
            raise ValueError(f"tool {self.name!r}: read_only excludes destructive/writes_files")

    def annotations(self) -> ToolAnnotations:
        return ToolAnnotations(
            read_only_hint=self.read_only,
            destructive_hint=self.destructive,
            idempotent_hint=self.idempotent or self.read_only,
            open_world_hint=False,
        )


class ToolModule(Protocol):
    """A group of related tools, registered as a unit."""

    name: str

    def register(self, registry: ToolRegistry) -> None: ...


@dataclass
class ToolRegistry:
    """Registers tools of one module on the server, enforcing the rules in this module."""

    server: MCPServer
    module_name: str
    settings: Settings = field(default_factory=Settings)
    bridge: BridgeLike | None = None
    registered: list[str] = field(default_factory=list)
    skipped: list[str] = field(default_factory=list)

    def tool(self, spec: ToolSpec) -> Callable[[Callable[..., Any]], Callable[..., Any]]:
        """Decorator: register `fn` as the MCP tool described by `spec`."""

        def decorator(fn: Callable[..., Any]) -> Callable[..., Any]:
            self._check(spec, fn)
            if spec.opt_in is not None and spec.opt_in not in self.settings.enabled_opt_ins:
                self.skipped.append(spec.name)
                return fn
            self.server.add_tool(
                _map_errors(fn),
                name=spec.name,
                description=spec.description,
                annotations=spec.annotations(),
            )
            self.registered.append(spec.name)
            return fn

        return decorator

    def _check(self, spec: ToolSpec, fn: Callable[..., Any]) -> None:
        prefix = f"{self.module_name}_"
        if not spec.name.startswith(prefix):
            raise ValueError(f"tool {spec.name!r} must start with {prefix!r}")
        params = inspect.signature(fn).parameters
        if spec.destructive and not spec.confirmed_in_extension:
            _require_bool_param(spec.name, params, "confirm")
        if spec.writes_files:
            _require_bool_param(spec.name, params, "overwrite")


def _require_bool_param(tool: str, params: Any, name: str) -> None:
    param = params.get(name)
    if param is None or param.annotation not in (bool, "bool"):
        raise ValueError(f"tool {tool!r} must declare a `{name}: bool` parameter")
    if param.default is not False:
        raise ValueError(f"tool {tool!r}: `{name}` must default to False")


def error_result(error: ArchitecturalMcpError) -> CallToolResult:
    """MCP result for an anticipated tool failure (docs/architecture/error-model.md)."""
    payload = {"error": error.to_dict()}
    return CallToolResult(
        content=[TextContent(type="text", text=json.dumps(payload, ensure_ascii=False))],
        structured_content=payload,
        is_error=True,
    )


def _map_errors(fn: Callable[..., Any]) -> Callable[..., Any]:
    """Wrap a tool so `ArchitecturalMcpError` becomes an `isError` result.

    `functools.wraps` keeps the signature and annotations (via `__wrapped__`), so the SDK
    derives the same input and output schemas as for the bare function.
    """
    if inspect.iscoroutinefunction(fn):

        @functools.wraps(fn)
        async def async_wrapper(*args: Any, **kwargs: Any) -> Any:
            try:
                return await fn(*args, **kwargs)
            except ArchitecturalMcpError as error:
                return error_result(error)

        return async_wrapper

    @functools.wraps(fn)
    def sync_wrapper(*args: Any, **kwargs: Any) -> Any:
        try:
            return fn(*args, **kwargs)
        except ArchitecturalMcpError as error:
            return error_result(error)

    return sync_wrapper
