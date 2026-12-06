import importlib.util
import json
import subprocess
import sys
import zipfile
from pathlib import Path
from types import ModuleType

import pytest

REPO_ROOT = Path(__file__).resolve().parents[2]
SCRIPT = REPO_ROOT / "scripts" / "build_rbz.py"
VERSION_FILE = REPO_ROOT / "extension" / "architectural_mcp" / "version.rb"


def load_script() -> ModuleType:
    spec = importlib.util.spec_from_file_location("build_rbz", SCRIPT)
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


build_rbz = load_script()


PINS = ["--commit", "abc1234", "--built-at", "2026-12-06T12:00:00Z"]


def expected_version() -> str:
    text = VERSION_FILE.read_text(encoding="utf-8")
    return text.split("VERSION = '", 1)[1].split("'", 1)[0]


def test_build_writes_versioned_rbz_with_expected_entries(tmp_path: Path, capsys) -> None:
    assert build_rbz.main(["--output-dir", str(tmp_path), *PINS]) == 0

    output = tmp_path / f"architectural_mcp-{expected_version()}.rbz"
    assert output.is_file()
    assert str(output) in capsys.readouterr().out

    with zipfile.ZipFile(output) as archive:
        names = archive.namelist()
    assert "architectural_mcp.rb" in names
    assert "architectural_mcp/main.rb" in names
    assert "architectural_mcp/bridge_server.rb" in names
    assert all(not name.startswith("extension/") for name in names)
    assert names == sorted(names)


def test_archive_contains_build_info_and_ignores_a_stale_source_copy(tmp_path: Path) -> None:
    source = tmp_path / "src"
    (source / "architectural_mcp").mkdir(parents=True)
    (source / "architectural_mcp" / "build_info.json").write_text("stale", encoding="utf-8")
    (source / "architectural_mcp" / "main.rb").write_text("x", encoding="utf-8")
    (source / "loader.rb").write_text("x", encoding="utf-8")

    info = build_rbz.make_build_info("1.2.3", "abc1234", "2026-12-06T12:00:00Z")
    output = tmp_path / "out.rbz"
    names = build_rbz.build_archive(source, output, info)

    assert names == sorted(names)
    assert names.count("architectural_mcp/build_info.json") == 1
    with zipfile.ZipFile(output) as archive:
        content = json.loads(archive.read("architectural_mcp/build_info.json"))
    assert content == {
        "version": "1.2.3",
        "commit": "abc1234",
        "dirty": False,
        "built_at": "2026-12-06T12:00:00Z",
    }


def test_real_build_includes_build_info_with_pinned_values(tmp_path: Path) -> None:
    assert build_rbz.main(["--output-dir", str(tmp_path), *PINS]) == 0
    with zipfile.ZipFile(tmp_path / f"architectural_mcp-{expected_version()}.rbz") as archive:
        content = json.loads(archive.read("architectural_mcp/build_info.json"))
    assert content["version"] == expected_version()
    assert content["commit"] == "abc1234"
    assert content["built_at"] == "2026-12-06T12:00:00Z"


def test_archive_excludes_caches_junk_and_dotfiles(tmp_path: Path) -> None:
    source = tmp_path / "src"
    (source / "pkg" / "__pycache__").mkdir(parents=True)
    (source / "pkg" / "__pycache__" / "x.cpython-311.pyc").write_bytes(b"cache")
    (source / "pkg" / "stale.pyc").write_bytes(b"cache")
    (source / "pkg" / "ok.rb").write_text("ok", encoding="utf-8")
    (source / "pkg" / "scratch.tmp").write_text("tmp", encoding="utf-8")
    (source / ".DS_Store").write_bytes(b"junk")
    (source / "pkg" / "Thumbs.db").write_bytes(b"junk")
    (source / ".hidden.rb").write_text("hidden", encoding="utf-8")
    (source / "pkg" / ".git-keep").write_text("", encoding="utf-8")
    (source / "loader.rb").write_text("loader", encoding="utf-8")

    output = tmp_path / "out.rbz"
    names = build_rbz.build_archive(source, output)

    assert names == ["loader.rb", "pkg/ok.rb"]
    with zipfile.ZipFile(output) as archive:
        assert archive.namelist() == names


def test_two_builds_are_byte_identical(tmp_path: Path) -> None:
    first = tmp_path / "first"
    second = tmp_path / "second"
    assert build_rbz.main(["--output-dir", str(first), *PINS]) == 0
    assert build_rbz.main(["--output-dir", str(second), *PINS]) == 0

    name = f"architectural_mcp-{expected_version()}.rbz"
    assert (first / name).read_bytes() == (second / name).read_bytes()


def test_existing_output_is_refused_without_force(tmp_path: Path, capsys) -> None:
    assert build_rbz.main(["--output-dir", str(tmp_path), *PINS]) == 0
    output = tmp_path / f"architectural_mcp-{expected_version()}.rbz"
    before = output.read_bytes()
    capsys.readouterr()

    assert build_rbz.main(["--output-dir", str(tmp_path), *PINS]) == 1
    assert "--force" in capsys.readouterr().err
    assert output.read_bytes() == before

    assert build_rbz.main(["--output-dir", str(tmp_path), "--force"]) == 0


def test_missing_version_declaration_is_an_error(tmp_path: Path) -> None:
    version_file = tmp_path / "version.rb"
    version_file.write_text("module ArchitecturalMcp\nend\n", encoding="utf-8")
    with pytest.raises(build_rbz.BuildError, match="no VERSION"):
        build_rbz.read_version(version_file)


def test_script_exits_non_zero_on_error(tmp_path: Path) -> None:
    result = subprocess.run(
        [sys.executable, str(SCRIPT), "--output-dir", str(tmp_path), *PINS],
        capture_output=True,
        text=True,
        check=False,
    )
    assert result.returncode == 0

    result = subprocess.run(
        [sys.executable, str(SCRIPT), "--output-dir", str(tmp_path), *PINS],
        capture_output=True,
        text=True,
        check=False,
    )
    assert result.returncode == 1
    assert "error" in result.stderr
