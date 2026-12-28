#!/usr/bin/env python3
"""Download the official pinned Godot editor and export templates for CI."""

from __future__ import annotations

import argparse
import hashlib
import os
import platform
import shutil
import stat
import subprocess
import sys
import time
import urllib.error
import urllib.request
import zipfile
from pathlib import Path


VERSION = "4.8"
STATUS = "stable"
TAG = f"{VERSION}-{STATUS}"
# What the templates' version.txt says, and the name of their folder.
TEMPLATE_VERSION = f"{VERSION}.{STATUS}"
RELEASE_BASE = f"https://github.com/godotengine/godot-builds/releases/download/{TAG}"
TEMPLATE_ARCHIVE = f"Godot_v{TAG}_export_templates.tpz"
EDITOR_ARCHIVES = {
    "windows": f"Godot_v{TAG}_win64.exe.zip",
    "linux": f"Godot_v{TAG}_linux.x86_64.zip",
    # 4.8 has no universal archive any more; the CI's macOS machines are Apple silicon.
    "macos": f"Godot_v{TAG}_macos.arm64.zip",
}
# SHA-512 of each archive, from the release's SHA512-SUMS.txt (2026-12-28), kept here: a sums
# file fetched from the same page as the archives proves nothing if that page is altered.
# A new Godot version pins its own.
PINNED_SHA512 = {
    TEMPLATE_ARCHIVE: "1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307",
    EDITOR_ARCHIVES["windows"]: "77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a",
    EDITOR_ARCHIVES["linux"]: "3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b",
    EDITOR_ARCHIVES["macos"]: "3df1db4f3b3ecfaf9d759166e3129881a3cf88e3c2ad9190cbd6d7831c42826aa13aa468e71d83c27368c6fabd0f5689b6902ce3ce350e60a04ac081ae8991b5",
}


class BootstrapError(RuntimeError):
    """Raised when the pinned toolchain cannot be prepared safely."""


# A release download can end early even without an HTTP error. Transport failures
# and bad payloads share one retry budget. Never cache an unverified download.
RETRY_PAUSES = (5, 15, 30, 60, 90)


def _download(url: str, destination: Path, expected: str, pause=time.sleep) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    temporary = destination.with_suffix(destination.suffix + ".part")
    for attempt, wait in enumerate((0,) + RETRY_PAUSES):
        if wait:
            print(f"Retrying {url} in {wait} s (attempt {attempt + 1})")
            pause(wait)
        if temporary.exists():
            temporary.unlink()
        print(f"Downloading {url}")
        try:
            with urllib.request.urlopen(url, timeout=120) as response, temporary.open("wb") as output:
                shutil.copyfileobj(response, output)
        except urllib.error.HTTPError as error:
            if error.code < 500 and error.code != 429 or attempt == len(RETRY_PAUSES):
                raise
            print(f"Download failed: {error}")
            continue
        except (urllib.error.URLError, TimeoutError, ConnectionError) as error:
            if attempt == len(RETRY_PAUSES):
                raise
            print(f"Download failed: {error}")
            continue
        if _sha512(temporary) != expected:
            temporary.unlink()
            message = f"SHA-512 mismatch for {destination.name}"
            if attempt == len(RETRY_PAUSES):
                raise BootstrapError(message)
            print(f"Download failed: {message}")
            continue
        temporary.replace(destination)
        return


def _sha512(path: Path) -> str:
    digest = hashlib.sha512()
    with path.open("rb") as handle:
        while chunk := handle.read(1024 * 1024):
            digest.update(chunk)
    return digest.hexdigest()


def _verified_download(filename: str, downloads: Path, checksums: dict[str, str] = PINNED_SHA512) -> Path:
    expected = checksums.get(filename)
    if expected is None:
        raise BootstrapError(f"no pinned checksum for {filename}")
    destination = downloads / filename
    if not destination.is_file() or _sha512(destination) != expected:
        if destination.exists():
            destination.unlink()
        _download(f"{RELEASE_BASE}/{filename}", destination, expected)
    print(f"SHA-512 PASS: {filename}")
    return destination


def _detect_platform() -> str:
    value = platform.system()
    return {"Windows": "windows", "Linux": "linux", "Darwin": "macos"}.get(value, value.lower())


def _extract_editor(archive: Path, destination: Path, target: str) -> Path:
    if destination.exists():
        shutil.rmtree(destination)
    destination.mkdir(parents=True)
    if target == "macos":
        result = subprocess.run(
            ["ditto", "-x", "-k", str(archive), str(destination)],
            check=False,
        )
        if result.returncode != 0:
            raise BootstrapError(f"ditto could not extract the macOS editor archive: {archive}")
    else:
        with zipfile.ZipFile(archive) as package:
            package.extractall(destination)
    if target == "windows":
        console = sorted(destination.rglob("*_console.exe"))
        regular = sorted(destination.rglob("*.exe"))
        candidates = console or regular
    elif target == "linux":
        candidates = [
            path
            for path in sorted(destination.rglob("Godot*"))
            if path.is_file() and ".zip" not in path.name
        ]
    else:
        candidates = sorted(destination.rglob("Godot.app/Contents/MacOS/Godot"))
    if not candidates:
        raise BootstrapError(f"could not find the Godot editor in {archive}")
    executable = candidates[0]
    if target != "windows":
        executable.chmod(executable.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
    return executable


def _extract_templates(archive: Path, destination: Path) -> Path:
    version_dir = destination / TEMPLATE_VERSION
    if destination.exists():
        shutil.rmtree(destination)
    destination.mkdir(parents=True)
    with zipfile.ZipFile(archive) as package:
        package.extractall(destination)
    nested = destination / "templates"
    if nested.is_dir():
        if version_dir.exists():
            shutil.rmtree(version_dir)
        nested.rename(version_dir)
    if not version_dir.is_dir():
        version_files = list(destination.rglob("version.txt"))
        if len(version_files) != 1:
            raise BootstrapError("export template archive has an unexpected layout")
        source_dir = version_files[0].parent
        if source_dir != version_dir:
            source_dir.rename(version_dir)
    version_text = (version_dir / "version.txt").read_text(encoding="utf-8").strip()
    if version_text != TEMPLATE_VERSION:
        raise BootstrapError(f"unexpected template version: {version_text!r}")
    return version_dir


def _parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--platform", choices=tuple(EDITOR_ARCHIVES), default=_detect_platform())
    parser.add_argument("--output", type=Path, default=Path("build/toolchain"))
    parser.add_argument("--skip-editor", action="store_true")
    parser.add_argument("--skip-templates", action="store_true")
    return parser


def main(argv: list[str] | None = None) -> int:
    args = _parser().parse_args(argv)
    output = args.output.resolve()
    downloads = output / "downloads"
    try:
        result: dict[str, str] = {}
        if not args.skip_editor:
            archive = _verified_download(EDITOR_ARCHIVES[args.platform], downloads)
            result["godot"] = str(_extract_editor(archive, output / "editor", args.platform))
        if not args.skip_templates:
            archive = _verified_download(TEMPLATE_ARCHIVE, downloads)
            result["templates"] = str(_extract_templates(archive, output / "templates"))
        env_file = os.environ.get("GITHUB_OUTPUT")
        if env_file:
            with Path(env_file).open("a", encoding="utf-8") as handle:
                for key, value in result.items():
                    handle.write(f"{key}={value}\n")
        for key, value in result.items():
            print(f"{key}={value}")
        return 0
    except (BootstrapError, OSError, zipfile.BadZipFile) as error:
        print(f"Godot bootstrap failed: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
