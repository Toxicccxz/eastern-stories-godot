#!/usr/bin/env python3
"""What a change needs verified, from the paths it touches (owner, 2026-11-29).

Most changes touch game code, and nearly every gameplay suite builds the whole world, so they run
everything. A change that touches no game code runs less:

    docs     only documentation: steps 1 and 2 (Python tooling tests, repository checks)
    tooling  tools outside the game's build, maps and CI (and docs): steps 1 and 2
    locale   translations and their tools (and the above): steps 1, 2, 3, the suites that switch
             language (LOCALE_SUITE), and step 5 (the cleaned copy started)
    full     anything else, or a path no rule names: every step, every suite

A path is judged by the first rule that names it; a change's scope is the widest of its paths'.

    python tools/ci/change_scope.py (--base <ref> | --all) [--github-output]

prints the scope of what changed since `ref` (the merge base with it, plus uncommitted work; on
CI, a PR's merge commit against its first parent, the base), and with --github-output also writes
`scope=` and `godot=` to $GITHUB_OUTPUT for the CI jobs. --all is everything (a manual run).
"""

from __future__ import annotations

import argparse
import fnmatch
import os
import re
import subprocess
import sys
from pathlib import Path


REPOSITORY = Path(__file__).resolve().parents[2]

DOCS = "docs"
TOOLING = "tooling"
LOCALE = "locale"
FULL = "full"
# Narrowest first: a change is as wide as its widest path.
SCOPES = (DOCS, TOOLING, LOCALE, FULL)
# The scopes that start Godot at all.
GODOT_SCOPES = (LOCALE, FULL)

# (pattern, scope), first match wins. `fnmatch` patterns on repository-relative POSIX paths, where
# `*` crosses folders. What builds, paints or checks the game, and the CI itself, is the game.
RULES: tuple[tuple[str, str], ...] = (
    ("game/locale/*", LOCALE),
    ("tools/l10n/*", LOCALE),
    ("game/*", FULL),
    ("tools/ci/*", FULL),
    ("tools/build/*", FULL),
    ("tools/maps/*", FULL),
    (".github/*", FULL),
    ("docs/*", DOCS),
    ("tools/*.md", DOCS),
    ("tools/*", TOOLING),
    ("*.md", DOCS),
)

# A suite that switches the language (directly, through tests/support/pseudo_locale.gd, or by the
# language setting) is what a translation can break; the rest run in the source language.
LOCALE_SUITE = re.compile(r"locale|language|translat", re.IGNORECASE)


def path_scope(path: str) -> str:
    for pattern, scope in RULES:
        if fnmatch.fnmatchcase(path, pattern):
            return scope
    return FULL


def change_scope(paths: list[str]) -> str:
    """The widest scope among `paths`; a change touching nothing needs only the cheap steps."""
    if not paths:
        return DOCS
    return max((path_scope(path) for path in paths), key=SCOPES.index)


def locale_suites(game: Path, suites: list[str]) -> list[str]:
    """The suites of `suites` whose source mentions the language."""
    picked: list[str] = []
    for suite in suites:
        source = game / suite.removeprefix("res://")
        try:
            text = source.read_text(encoding="utf-8")
        except OSError:
            picked.append(suite)
            continue
        if LOCALE_SUITE.search(text):
            picked.append(suite)
    return picked


def _git(*arguments: str) -> list[str]:
    result = subprocess.run(["git", *arguments], cwd=REPOSITORY, capture_output=True, check=False)
    if result.returncode != 0:
        raise RuntimeError(f"git {' '.join(arguments)} failed: {result.stderr.decode('utf-8', 'replace').strip()}")
    return [line for line in result.stdout.decode("utf-8", "replace").splitlines() if line.strip()]


def changed_paths(base: str) -> list[str]:
    """What changed since the merge base with `base`, committed or not (untracked files too)."""
    merge_base = _git("merge-base", base, "HEAD")[0]
    paths = set(_git("diff", "--name-only", merge_base))
    paths.update(_git("ls-files", "--others", "--exclude-standard"))
    return sorted(paths)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    which = parser.add_mutually_exclusive_group(required=True)
    which.add_argument("--base", help="the ref the change is measured from (e.g. origin/main, HEAD^1)")
    which.add_argument("--all", action="store_true", help="check everything (a manual CI run)")
    parser.add_argument("--github-output", action="store_true", help="also write scope= and godot= to $GITHUB_OUTPUT")
    args = parser.parse_args(argv)
    try:
        paths = ["<everything>"] if args.all else changed_paths(args.base)
    except RuntimeError as error:
        print(f"{error}; checking everything", file=sys.stderr)
        paths = ["<unknown>"]
    scope = change_scope(paths)
    widest = [path for path in paths if path_scope(path) == scope][:5]
    print(f"Change scope: {scope} ({len(paths)} path(s) changed" + (f"; e.g. {', '.join(widest)}" if widest else "") + ")")
    if args.github_output:
        output = os.environ.get("GITHUB_OUTPUT")
        if not output:
            print("--github-output: GITHUB_OUTPUT is not set", file=sys.stderr)
            return 1
        with open(output, "a", encoding="utf-8") as stream:
            stream.write(f"scope={scope}\ngodot={'true' if scope in GODOT_SCOPES else 'false'}\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
