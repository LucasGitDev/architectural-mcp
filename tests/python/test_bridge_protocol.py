"""Framing and envelope rules from bridge-protocol.md sections 2, 5 and 6."""

from __future__ import annotations

import pytest

from architectural_mcp.bridge.protocol import MAX_MESSAGE_BYTES, decode, encode, error_from_wire
from architectural_mcp.errors import BridgeError, ErrorCode


def test_encode_is_compact_utf8_with_trailing_lf() -> None:
    data = encode({"id": "r-1", "method": "fake.echo", "params": {"name": "é"}})

    assert data == '{"id":"r-1","method":"fake.echo","params":{"name":"é"}}\n'.encode()


def test_encode_refuses_messages_over_the_limit() -> None:
    with pytest.raises(BridgeError) as info:
        encode({"blob": "x" * MAX_MESSAGE_BYTES})

    assert info.value.code == ErrorCode.MESSAGE_TOO_LARGE


def test_decode_strips_lf_and_crlf() -> None:
    expected = {"id": "r-1", "result": {}}

    assert decode(b'{"id":"r-1","result":{}}\n') == expected
    assert decode(b'{"id":"r-1","result":{}}\r\n') == expected


def test_decode_accepts_error_response_with_null_id() -> None:
    message = decode(b'{"id":null,"error":{"code":"busy","message":"m"}}\n')

    assert message["id"] is None


@pytest.mark.parametrize(
    ("line", "code"),
    [
        (b"not json\n", ErrorCode.PARSE_ERROR),
        (b"\xff\xfe\n", ErrorCode.PARSE_ERROR),
        (b"[1,2]\n", ErrorCode.INVALID_REQUEST),
        (b'{"result":{}}\n', ErrorCode.INVALID_REQUEST),
        (b'{"id":"r-1"}\n', ErrorCode.INVALID_REQUEST),
        (b'{"id":"r-1","result":{},"error":{"code":"x"}}\n', ErrorCode.INVALID_REQUEST),
        (b'{"id":"r-1","result":[]}\n', ErrorCode.INVALID_REQUEST),
        (b'{"id":"r-1","error":"boom"}\n', ErrorCode.INVALID_REQUEST),
        (b'{"id":"r-1","error":{"message":"no code"}}\n', ErrorCode.INVALID_REQUEST),
    ],
)
def test_decode_rejects_malformed_envelopes(line: bytes, code: ErrorCode) -> None:
    with pytest.raises(BridgeError) as info:
        decode(line)

    assert info.value.code == code


def test_decode_refuses_lines_over_the_limit() -> None:
    with pytest.raises(BridgeError) as info:
        decode(b"x" * (MAX_MESSAGE_BYTES + 1))

    assert info.value.code == ErrorCode.MESSAGE_TOO_LARGE


def test_error_from_wire_maps_known_codes_to_enum_members() -> None:
    error = error_from_wire({"code": "not_found", "message": "no scene", "data": {"name": "A"}})

    assert error.code is ErrorCode.NOT_FOUND
    assert error.message == "no scene"
    assert error.data == {"name": "A"}


def test_error_from_wire_keeps_unknown_codes_as_strings() -> None:
    error = error_from_wire({"code": "something_new", "message": "m"})

    assert error.code == "something_new"
    assert type(error.code) is str
    assert error.data == {}
