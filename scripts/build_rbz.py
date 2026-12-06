"""Build the SketchUp extension package (.rbz) from the extension/ directory.

A .rbz is a zip whose root holds the loader (architectural_mcp.rb) and the
architectural_mcp/ folder. This script zips the contents of extension/ with paths
relative to that directory, so the loader and the folder land at the archive root.

Standard library only. Entries are sorted and carry a fixed timestamp.

The archive also contains a generated architectural_mcp/build_info.json with the version,
the git commit, a dirty flag and the build time. The build time is the only moving part, so
for reproducible output pin it with `--built-at` or the ARCHMCP_BUILT_AT environment variable
(and the commit with `--commit` or ARCHMCP_COMMIT). Two builds with the same pins, from the
same sources, are byte-identical. Without pins the build time is the current UTC time.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import zipfile
from datetime import UTC, datetime
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_SOURCE_DIR = REPO_ROOT / "extension"
DEFAULT_VERSION_FILE = DEFAULT_SOURCE_DIR / "architectural_mcp" / "version.rb"
DEFAULT_OUTPUT_DIR = REPO_ROOT / "build"

VERSION_PATTERN = re.compile(r"VERSION\s*=\s*['\"]([0-9A-Za-z][0-9A-Za-z.+-]*)['\"]")
FIXED_TIMESTAMP = (1980, 1, 1, 0, 0, 0)
EXCLUDED_NAMES = frozenset({"__pycache__", ".DS_Store", "Thumbs.db"})
EXCLUDED_SUFFIXES = frozenset({".pyc", ".tmp"})
# Regular files are stored with 0644 permissions so the archive does not depend on
# the permissions of the checkout.
FILE_MODE = 0o644
BUILD_INFO_NAME = "architectural_mcp/build_info.json"
UNKNOWN = "unknown"
UNIX_CREATE_SYSTEM = 3


class BuildError(Exception):
    """A build failure that should be reported to the user without a traceback."""


def read_version(version_file: Path) -> str:
    """Return the VERSION string declared in the Ruby version file."""
    try:
        text = version_file.read_text(encoding="utf-8")
    except OSError as error:
        raise BuildError(f"cannot read version file {version_file}: {error}") from error
    match = VERSION_PATTERN.search(text)
    if match is None:
        raise BuildError(f"no VERSION = '...' declaration found in {version_file}")
    return match.group(1)


def git_output(*args: str) -> str | None:
    try:
        completed = subprocess.run(
            ["git", *args],
            cwd=REPO_ROOT,
            capture_output=True,
            text=True,
            timeout=10,
            check=False,
        )
    except (OSError, subprocess.SubprocessError):
        return None
    return completed.stdout.strip() if completed.returncode == 0 else None


def make_build_info(
    version: str, commit: str | None = None, built_at: str | None = None
) -> dict[str, object]:
    """Return the build_info.json content. Unpinned values come from git and the clock."""
    dirty = False
    if commit is None:
        commit = git_output("rev-parse", "--short=7", "HEAD") or UNKNOWN
        dirty = bool(git_output("status", "--porcelain", "--", "extension"))
    if built_at is None:
        built_at = datetime.now(UTC).strftime("%Y-%m-%dT%H:%M:%SZ")
    return {"version": version, "commit": commit, "dirty": dirty, "built_at": built_at}


def is_excluded(relative: Path) -> bool:
    """Return True for caches, OS metadata, temporary files and dotfiles."""
    if any(part.startswith(".") or part in EXCLUDED_NAMES for part in relative.parts):
        return True
    return relative.suffix in EXCLUDED_SUFFIXES


def collect_files(source_dir: Path) -> list[Path]:
    """Return the files under source_dir to package, relative to source_dir, sorted."""
    if not source_dir.is_dir():
        raise BuildError(f"source directory does not exist: {source_dir}")
    files = []
    for path in source_dir.rglob("*"):
        relative = path.relative_to(source_dir)
        if path.is_file() and not is_excluded(relative) and relative.as_posix() != BUILD_INFO_NAME:
            files.append(relative)
    return sorted(files, key=lambda item: item.as_posix())


def build_archive(
    source_dir: Path, output_path: Path, build_info: dict[str, object] | None = None
) -> list[str]:
    """Write the .rbz to output_path and return the archive entry names.

    A stale build_info.json in source_dir is never packaged. When `build_info` is given it is
    added as architectural_mcp/build_info.json.
    """
    relatives = collect_files(source_dir)
    if not relatives:
        raise BuildError(f"no files to package under {source_dir}")
    generated = {}
    if build_info is not None:
        payload = json.dumps(build_info, indent=2, sort_keys=True) + "\n"
        generated[BUILD_INFO_NAME] = payload.encode("utf-8")
    output_path.parent.mkdir(parents=True, exist_ok=True)
    names = []
    try:
        with zipfile.ZipFile(output_path, "w", compression=zipfile.ZIP_DEFLATED) as archive:
            entries = {relative.as_posix(): (source_dir / relative) for relative in relatives}
            for name in sorted([*entries, *generated]):
                info = zipfile.ZipInfo(name, date_time=FIXED_TIMESTAMP)
                info.compress_type = zipfile.ZIP_DEFLATED
                info.create_system = UNIX_CREATE_SYSTEM
                info.external_attr = FILE_MODE << 16
                data = generated[name] if name in generated else entries[name].read_bytes()
                archive.writestr(info, data)
                names.append(name)
    except OSError as error:
        output_path.unlink(missing_ok=True)
        raise BuildError(f"cannot write {output_path}: {error}") from error
    return names


def parse_args(argv: list[str] | None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Build the SketchUp extension .rbz package.")
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=DEFAULT_OUTPUT_DIR,
        help="directory for the .rbz (default: build/ at the repository root)",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="overwrite the output file if it already exists",
    )
    parser.add_argument(
        "--commit",
        default=os.environ.get("ARCHMCP_COMMIT"),
        help="commit to record in build_info.json (default: git HEAD; env ARCHMCP_COMMIT)",
    )
    parser.add_argument(
        "--built-at",
        default=os.environ.get("ARCHMCP_BUILT_AT"),
        help="build time to record, ISO 8601 (default: now; env ARCHMCP_BUILT_AT)",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    try:
        version = read_version(DEFAULT_VERSION_FILE)
        output_path = args.output_dir / f"architectural_mcp-{version}.rbz"
        if output_path.exists() and not args.force:
            raise BuildError(f"{output_path} already exists; pass --force to overwrite it")
        build_info = make_build_info(version, args.commit, args.built_at)
        names = build_archive(DEFAULT_SOURCE_DIR, output_path, build_info)
    except BuildError as error:
        print(f"build_rbz: error: {error}", file=sys.stderr)
        return 1
    print(f"Built {output_path}")
    for name in names:
        print(f"  {name}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
