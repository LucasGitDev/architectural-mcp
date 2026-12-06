"""Error types shared by the bridge client and the tool modules.

Codes are the stable strings defined in docs/architecture/bridge-protocol.md, section 6.
Wire codes come from the SketchUp extension; client-side codes are raised locally and never
sent on the wire.
"""

from __future__ import annotations

from enum import StrEnum
from typing import Any


class ErrorCode(StrEnum):
    # Wire codes (sent by the extension).
    AUTH_REQUIRED = "auth_required"
    AUTH_FAILED = "auth_failed"
    PROTOCOL_VERSION_UNSUPPORTED = "protocol_version_unsupported"
    BUSY = "busy"
    PARSE_ERROR = "parse_error"
    INVALID_REQUEST = "invalid_request"
    MESSAGE_TOO_LARGE = "message_too_large"
    UNKNOWN_METHOD = "unknown_method"
    INVALID_PARAMS = "invalid_params"
    NOT_FOUND = "not_found"
    CONFIRMATION_REQUIRED = "confirmation_required"
    FILE_EXISTS = "file_exists"
    EVAL_DISABLED = "eval_disabled"
    EVAL_REJECTED = "eval_rejected"
    DEADLINE_EXCEEDED = "deadline_exceeded"
    OPERATION_FAILED = "operation_failed"
    INTERNAL_ERROR = "internal_error"
    # Client-side codes (never on the wire).
    TIMEOUT = "timeout"
    CONNECTION_LOST = "connection_lost"
    BRIDGE_UNAVAILABLE = "bridge_unavailable"


CLIENT_SIDE_CODES = frozenset(
    {ErrorCode.TIMEOUT, ErrorCode.CONNECTION_LOST, ErrorCode.BRIDGE_UNAVAILABLE}
)


class ArchitecturalMcpError(Exception):
    """Base error with a stable code, a human message and optional structured data."""

    def __init__(self, code: ErrorCode | str, message: str, data: dict[str, Any] | None = None):
        super().__init__(message)
        self.code = ErrorCode(code) if code in ErrorCode._value2member_map_ else code
        self.message = message
        self.data = dict(data or {})

    def to_dict(self) -> dict[str, Any]:
        return {"code": str(self.code), "message": self.message, "data": self.data}


class BridgeError(ArchitecturalMcpError):
    """An error reported by the extension, or a bridge transport failure on the client."""


class OutcomeUnknownError(BridgeError):
    """A request may have reached the extension but no response arrived.

    Raised for `timeout` and `connection_lost` after a non-idempotent request was sent.
    The agent must check state before retrying (bridge-protocol.md section 9).
    """

    def __init__(self, code: ErrorCode | str, message: str, data: dict[str, Any] | None = None):
        merged = {"outcome": "unknown", **(data or {})}
        super().__init__(code, message, merged)


class ToolInputError(ArchitecturalMcpError):
    """A tool call was refused before reaching the extension (validation or safety flags)."""
