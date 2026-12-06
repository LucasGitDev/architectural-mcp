import sys


def test_interpreter_is_python_311_or_newer() -> None:
    assert sys.version_info >= (3, 11)
