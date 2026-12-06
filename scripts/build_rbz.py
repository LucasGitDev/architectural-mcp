"""Build the SketchUp extension package (.rbz) from the extension/ directory.

A .rbz is a zip whose root holds the loader (architectural_mcp.rb) and the
architectural_mcp/ folder. This script zips the contents of extension/ with paths
relative to that directory, so the loader and the folder land at the archive root.

Standard library only. Entries are sorted and carry a fixed timestamp so two builds
of the same sources produce byte-identical archives.
"""

from __future__ import annotations

import argparse
import re
import sys
import zipfile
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
        if path.is_file() and not is_excluded(relative):
            files.append(relative)
    return sorted(files, key=lambda item: item.as_posix())


def build_archive(source_dir: Path, output_path: Path) -> list[str]:
    """Write the .rbz to output_path and return the archive entry names."""
    relatives = collect_files(source_dir)
    if not relatives:
        raise BuildError(f"no files to package under {source_dir}")
    output_path.parent.mkdir(parents=True, exist_ok=True)
    names = []
    try:
        with zipfile.ZipFile(output_path, "w", compression=zipfile.ZIP_DEFLATED) as archive:
            for relative in relatives:
                name = relative.as_posix()
                info = zipfile.ZipInfo(name, date_time=FIXED_TIMESTAMP)
                info.compress_type = zipfile.ZIP_DEFLATED
                info.create_system = UNIX_CREATE_SYSTEM
                info.external_attr = FILE_MODE << 16
                archive.writestr(info, (source_dir / relative).read_bytes())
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
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    try:
        version = read_version(DEFAULT_VERSION_FILE)
        output_path = args.output_dir / f"architectural_mcp-{version}.rbz"
        if output_path.exists() and not args.force:
            raise BuildError(f"{output_path} already exists; pass --force to overwrite it")
        names = build_archive(DEFAULT_SOURCE_DIR, output_path)
    except BuildError as error:
        print(f"build_rbz: error: {error}", file=sys.stderr)
        return 1
    print(f"Built {output_path}")
    for name in names:
        print(f"  {name}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
