"""Framing and envelope handling for the bridge protocol (bridge-protocol.md, sections 2, 5, 6)."""

from __future__ import annotations

import json
from collections.abc import Mapping
from typing import Any

from architectural_mcp.errors import BridgeError, ErrorCode

PROTOCOL_VERSION = 1
MAX_MESSAGE_BYTES = 4 * 1024 * 1024  # Includes the terminating newline.


def encode(message: Mapping[str, Any]) -> bytes:
    """Serialize one message as compact UTF-8 JSON followed by LF.

    Raises `BridgeError(message_too_large)` before anything is sent when the line is over the
    limit.
    """
    text = json.dumps(message, separators=(",", ":"), ensure_ascii=False)
    data = text.encode("utf-8") + b"\n"
    if len(data) > MAX_MESSAGE_BYTES:
        raise BridgeError(
            ErrorCode.MESSAGE_TOO_LARGE,
            f"message is {len(data)} bytes; the limit is {MAX_MESSAGE_BYTES}",
        )
    return data


def decode(line: bytes) -> dict[str, Any]:
    """Parse one received line into a response or request envelope.

    A trailing LF, or CRLF, is stripped. Raises `BridgeError`:

    - `message_too_large` when the line is over the limit;
    - `parse_error` when the line is not UTF-8 JSON;
    - `invalid_request` when the JSON is not an object, has no `id`, does not have exactly one
      of `result` or `error`, or has a malformed `result` or `error` object.
    """
    if len(line) > MAX_MESSAGE_BYTES:
        raise BridgeError(
            ErrorCode.MESSAGE_TOO_LARGE,
            f"line is {len(line)} bytes; the limit is {MAX_MESSAGE_BYTES}",
        )
    body = line[:-1] if line.endswith(b"\n") else line
    body = body[:-1] if body.endswith(b"\r") else body
    try:
        obj = json.loads(body.decode("utf-8"))
    except (UnicodeDecodeError, ValueError) as exc:
        raise BridgeError(ErrorCode.PARSE_ERROR, f"line is not valid UTF-8 JSON: {exc}") from exc
    if not isinstance(obj, dict):
        raise BridgeError(ErrorCode.INVALID_REQUEST, "message must be a JSON object")
    if "id" not in obj:
        raise BridgeError(ErrorCode.INVALID_REQUEST, "message has no 'id'")
    has_result = "result" in obj
    has_error = "error" in obj
    if has_result == has_error:
        raise BridgeError(
            ErrorCode.INVALID_REQUEST, "message must have exactly one of 'result' or 'error'"
        )
    if has_result and not isinstance(obj["result"], dict):
        raise BridgeError(ErrorCode.INVALID_REQUEST, "'result' must be a JSON object")
    if has_error:
        error = obj["error"]
        if not isinstance(error, dict) or not isinstance(error.get("code"), str):
            raise BridgeError(ErrorCode.INVALID_REQUEST, "'error' must be an object with a 'code'")
    return obj


def error_from_wire(error: Mapping[str, Any]) -> BridgeError:
    """Map a wire `error` object to a `BridgeError`.

    Known codes become `ErrorCode` members. Unknown codes are kept as plain strings, so newer
    extensions can add codes without breaking this client (section 10).
    """
    code = error.get("code")
    message = error.get("message")
    data = error.get("data")
    return BridgeError(
        code if isinstance(code, str) else ErrorCode.INVALID_REQUEST,
        message if isinstance(message, str) else "",
        dict(data) if isinstance(data, Mapping) else {},
    )
