#!/usr/bin/env python3
"""Tests for what a change needs verified (tools/ci/change_scope.py) and how verify.py runs it."""

from __future__ import annotations

import contextlib
import importlib.util
import io
import sys
import unittest
from pathlib import Path
from unittest import mock


REPOSITORY = Path(__file__).resolve().parents[2]


def _load(name: str, path: Path):
    spec = importlib.util.spec_from_file_location(name, path)
    if spec is None or spec.loader is None:
        raise RuntimeError(f"cannot load {path}")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


scope = _load("change_scope", REPOSITORY / "tools/ci/change_scope.py")
verify = _load("verify", REPOSITORY / "tools/ci/verify.py")


class PathScopeTest(unittest.TestCase):
    def test_each_path_falls_in_its_scope(self) -> None:
        expected = {
            "docs/production/STATUS.md": "docs",
            "docs/design/map.png": "docs",
            "AGENTS.md": "docs",
            "tools/README.md": "docs",
            "tools/tests/test_x.py": "tooling",
            "tools/migration/importer.py": "tooling",
            "tools/audio/make.py": "tooling",
            "game/locale/ko.po": "locale",
            "game/locale/eastern_stories.pot": "locale",
            "tools/l10n/zh_hant.py": "locale",
            "game/data/snow/npcs.json": "full",
            "game/tests/runtime/lake_test.gd": "full",
            "game/README.md": "full",
            "tools/ci/verify.py": "full",
            "tools/build/build.py": "full",
            "tools/maps/layouts/snow.json": "full",
            ".github/workflows/ci.yml": "full",
            # Named by no rule: the game, to be safe.
            ".gitattributes": "full",
            "reference/es2/d/snow/inn.c": "full",
        }
        self.assertEqual(expected, {path: scope.path_scope(path) for path in expected})

    def test_a_change_is_as_wide_as_its_widest_path(self) -> None:
        self.assertEqual("docs", scope.change_scope(["docs/a.md", "README.md"]))
        self.assertEqual("tooling", scope.change_scope(["docs/a.md", "tools/tests/test_a.py"]))
        self.assertEqual("locale", scope.change_scope(["tools/tests/test_a.py", "game/locale/en.po"]))
        self.assertEqual("full", scope.change_scope(["game/locale/en.po", "game/core/x.gd"]))
        self.assertEqual("docs", scope.change_scope([]))

    def test_only_locale_and_full_start_godot(self) -> None:
        self.assertEqual(("locale", "full"), scope.GODOT_SCOPES)


class LocaleSuitesTest(unittest.TestCase):
    def test_suites_that_switch_language_are_picked(self) -> None:
        suites = verify.discover_suites(REPOSITORY / "game")
        picked = scope.locale_suites(REPOSITORY / "game", suites)
        for suite in ("res://tests/application/localization_test.gd", "res://tests/core/korean_text_test.gd",
                      "res://tests/application/language_switch_refresh_test.gd"):
            self.assertIn(suite, picked)
        self.assertNotIn("res://tests/runtime/world_soak_test.gd", picked)
        self.assertLess(len(picked), len(suites) / 4)


class SuiteSelectionTest(unittest.TestCase):
    DISCOVERED = ["res://tests/core/a_test.gd", "res://tests/core/b_test.gd", "res://tests/runtime/c_test.gd"]

    def test_suites_and_folders_are_named_as_the_command_line_names_them(self) -> None:
        self.assertEqual(["res://tests/core/a_test.gd", "res://tests/core/b_test.gd"],
                         verify.selected_suites(self.DISCOVERED, ["game/tests/core/"]))
        self.assertEqual(["res://tests/runtime/c_test.gd"], verify.selected_suites(self.DISCOVERED, ["tests\\runtime\\c_test.gd"]))
        self.assertEqual(["res://tests/core/a_test.gd", "res://tests/runtime/c_test.gd"],
                         verify.selected_suites(self.DISCOVERED, ["res://tests/runtime/c_test.gd", "tests/core/a_test.gd"]))

    def test_a_name_matching_nothing_fails(self) -> None:
        with self.assertRaisesRegex(RuntimeError, "no suite matches: res://tests/core/a"):
            verify.selected_suites(self.DISCOVERED, ["tests/core/a"])


class _Stand:
    def finish(self) -> None:
        pass

    def stop(self) -> None:
        pass


class NarrowScopeRunTest(unittest.TestCase):
    """A docs or tooling change runs steps 1 and 2 and never looks for Godot."""

    def _main(self, arguments: list[str]) -> tuple[int, str]:
        shown = io.StringIO()
        with mock.patch.object(verify, "_run"), \
                mock.patch.object(verify, "_start_tooling_tests", return_value=_Stand()), \
                mock.patch.object(verify, "resolve_godot", side_effect=AssertionError("Godot looked for")), \
                contextlib.redirect_stdout(shown), contextlib.redirect_stderr(io.StringIO()):
            code = verify.main(arguments)
        return code, shown.getvalue()

    def test_a_tooling_change_starts_no_godot_step(self) -> None:
        code, shown = self._main(["--scope", "tooling", "--no-git"])
        self.assertEqual(0, code)
        self.assertIn("PASS for a tooling change", shown)

    def test_a_shard_of_a_docs_change_passes_at_once(self) -> None:
        code, shown = self._main(["--scope", "docs", "--suite-shard", "3/10"])
        self.assertEqual(0, code)
        self.assertIn("Suite shard 3/10 PASS (nothing to run", shown)

    def test_scope_options_do_not_combine(self) -> None:
        for arguments in (["--scope", "docs", "--changed-since", "origin/main"],
                          ["--suites", "tests/core", "--skip-gameplay-tests"],
                          ["--suites", "tests/core", "--suite-shard", "1/2"]):
            with self.subTest(arguments), self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
                verify._arguments(arguments)


if __name__ == "__main__":
    unittest.main()
