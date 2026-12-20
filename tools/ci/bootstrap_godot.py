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


VERSION = "4.7.2"
STATUS = "stable"
TAG = f"{VERSION}-{STATUS}"
RELEASE_BASE = f"https://github.com/godotengine/godot-builds/releases/download/{TAG}"
TEMPLATE_ARCHIVE = f"Godot_v{TAG}_export_templates.tpz"
EDITOR_ARCHIVES = {
    "windows": f"Godot_v{TAG}_win64.exe.zip",
    "linux": f"Godot_v{TAG}_linux.x86_64.zip",
    "macos": f"Godot_v{TAG}_macos.universal.zip",
}
# SHA-512 of each archive, from the release's SHA512-SUMS.txt (2026-11-13), kept here: a sums
# file fetched from the same page as the archives proves nothing if that page is altered.
# A new Godot version pins its own.
PINNED_SHA512 = {
    TEMPLATE_ARCHIVE: "ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079",
    EDITOR_ARCHIVES["windows"]: "83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993",
    EDITOR_ARCHIVES["linux"]: "9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65",
    EDITOR_ARCHIVES["macos"]: "38aa16e5bba2083941fc5b3e54be0089bd4cc35e32415f5b9fd9a8a6a7b9818255d44532ea8ef94b5aef56c4b407c2d634fa4f657e4ebe681ebbf59b7bac69ca",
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
    version_dir = destination / "4.7.2.stable"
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
    if version_text != "4.7.2.stable":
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
