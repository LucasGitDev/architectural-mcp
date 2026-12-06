"""Version and commit reporting, and the mismatch warning after bridge.hello."""

from __future__ import annotations

import asyncio
import logging
import subprocess
from pathlib import Path

import pytest
from fake_bridge import FakeBridge

from architectural_mcp import __version__, build_info
from architectural_mcp.bridge import BridgeClient, read_runtime_file
from architectural_mcp.build_info import BuildInfo

OWN = BuildInfo(__version__, "abc1234", False)


@pytest.fixture(autouse=True)
def pinned_build_info(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setattr("architectural_mcp.bridge.client.get_build_info", lambda: OWN)


def connect_with(tmp_path: Path, **hello: object) -> None:
    async def scenario() -> None:
        async with FakeBridge() as fake:
            fake.hello_result.update(hello)
            runtime = fake.write_runtime_file(tmp_path)
            async with BridgeClient(runtime_loader=lambda: read_runtime_file(runtime)) as client:
                await client.connect()

    asyncio.run(scenario())


def warnings(caplog: pytest.LogCaptureFixture) -> list[str]:
    return [r.getMessage() for r in caplog.records if r.levelno == logging.WARNING]


def test_matching_version_and_commit_logs_no_warning(
    tmp_path: Path, caplog: pytest.LogCaptureFixture
) -> None:
    caplog.set_level(logging.INFO, logger="architectural_mcp.bridge")
    connect_with(tmp_path, extension_version=__version__, extension_commit="abc1234")
    assert warnings(caplog) == []


def test_different_commit_logs_warning(tmp_path: Path, caplog: pytest.LogCaptureFixture) -> None:
    caplog.set_level(logging.INFO, logger="architectural_mcp.bridge")
    connect_with(tmp_path, extension_version=__version__, extension_commit="fff9999")
    messages = warnings(caplog)
    assert len(messages) == 1
    assert "fff9999" in messages[0] and "abc1234" in messages[0]


def test_different_version_logs_warning(tmp_path: Path, caplog: pytest.LogCaptureFixture) -> None:
    caplog.set_level(logging.INFO, logger="architectural_mcp.bridge")
    connect_with(tmp_path, extension_version="9.9.9", extension_commit="abc1234")
    messages = warnings(caplog)
    assert len(messages) == 1
    assert "9.9.9" in messages[0]


@pytest.mark.parametrize("commit", ["unknown", None])
def test_unknown_extension_commit_logs_warning(
    tmp_path: Path, caplog: pytest.LogCaptureFixture, commit: str | None
) -> None:
    caplog.set_level(logging.INFO, logger="architectural_mcp.bridge")
    connect_with(tmp_path, extension_version=__version__, extension_commit=commit)
    assert any("cannot be compared" in m for m in warnings(caplog))


def test_read_build_info_without_git_is_unknown(tmp_path: Path) -> None:
    assert build_info.read_build_info(tmp_path) == BuildInfo(__version__, "unknown", False)


def test_read_build_info_in_a_git_repository(tmp_path: Path) -> None:
    def git(*args: str) -> None:
        subprocess.run(["git", *args], cwd=tmp_path, check=True, capture_output=True)

    git("init", "-q")
    git(
        "-c",
        "user.name=t",
        "-c",
        "user.email=t@example.invalid",
        "commit",
        "-q",
        "--allow-empty",
        "-m",
        "x",
    )
    clean = build_info.read_build_info(tmp_path)
    assert clean.commit != "unknown" and clean.dirty is False
    (tmp_path / "new.txt").write_text("x", encoding="utf-8")
    assert build_info.read_build_info(tmp_path).dirty is True
