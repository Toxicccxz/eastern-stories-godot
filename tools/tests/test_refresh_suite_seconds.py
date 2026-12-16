#!/usr/bin/env python3
"""Tests for refreshing the recorded suite times from CI shard logs."""

from __future__ import annotations

import importlib.util
import sys
import unittest
from pathlib import Path
from unittest.mock import patch


REPOSITORY = Path(__file__).resolve().parents[2]
MODULE_PATH = REPOSITORY / "tools/ci/refresh_suite_seconds.py"
SPEC = importlib.util.spec_from_file_location("refresh_suite_seconds", MODULE_PATH)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError(f"cannot load {MODULE_PATH}")
refresh = importlib.util.module_from_spec(SPEC)
sys.modules[SPEC.name] = refresh
SPEC.loader.exec_module(refresh)


class RefreshSuiteSecondsTest(unittest.TestCase):
    LOG = (
        "Godot Verify (suites 2/6)\tUNKNOWN STEP\t2026-11-29T03:51:05Z 71 of 426 suites (shard 2/6), 4 at a time\n"
        "Godot Verify (suites 2/6)\tUNKNOWN STEP\t2026-11-29T03:52:05Z [1/71] PASS res://tests/runtime/a_test.gd  "
        "120 assertions, 307.4 s\n"
        "Godot Verify (suites 2/6)\tUNKNOWN STEP\t2026-11-29T03:52:06Z [2/71] FAIL res://tests/runtime/b_test.gd  "
        "3 assertions, 12.0 s\n"
        "Godot Verify (suites 2/6)\tUNKNOWN STEP\t2026-11-29T03:52:07Z [3/71] PASS res://tests/core/c_test.gd  "
        "9 assertions, 6.25 s\n"
    )

    def test_only_passed_suites_are_measured(self) -> None:
        self.assertEqual(
            {"res://tests/runtime/a_test.gd": 307.4, "res://tests/core/c_test.gd": 6.25},
            refresh.passed_seconds(self.LOG),
        )

    def test_each_suite_uses_its_median_across_the_shards_that_passed_it(self) -> None:
        one = self.LOG.splitlines()[1]
        other_job = one.replace("Godot Verify (suites 2/6)", "Godot Verify (checks)").replace("307.4", "1.0")
        logs = [self.LOG + other_job, one.replace("307.4", "600.0"), one.replace("307.4", "300.0")]
        with patch.object(refresh, "_gh", side_effect=logs):
            self.assertEqual(
                {"res://tests/runtime/a_test.gd": 307.4, "res://tests/core/c_test.gd": 6.25},
                refresh.measured_seconds(["1", "2", "3"]),
            )

    def test_a_run_without_measurements_is_rejected(self) -> None:
        with patch.object(refresh, "_gh", side_effect=[self.LOG, ""]), self.assertRaisesRegex(RuntimeError, "run 2"):
            refresh.measured_seconds(["1", "2"])

    def test_measured_times_replace_old_ones_for_suites_that_exist(self) -> None:
        old = {
            "source": "old",
            "default_seconds": 45,
            "suites": {"res://tests/runtime/a_test.gd": 200.0, "res://tests/runtime/b_test.gd": 30.0, "res://tests/gone_test.gd": 9.0},
        }
        existing = ["res://tests/core/c_test.gd", "res://tests/runtime/a_test.gd", "res://tests/runtime/b_test.gd"]
        data = refresh.refreshed(old, refresh.passed_seconds(self.LOG), existing, "run 1")
        self.assertEqual("run 1", data["source"])
        self.assertEqual(45, data["default_seconds"])
        # b failed in the run: it keeps its old time; the suite that is gone is dropped.
        self.assertEqual(
            {"res://tests/core/c_test.gd": 6.2, "res://tests/runtime/a_test.gd": 307.4, "res://tests/runtime/b_test.gd": 30.0},
            data["suites"],
        )

    def test_shard_jobs_are_told_from_the_others(self) -> None:
        names = ["Godot Verify (suites 3/10)", "Godot Verify (checks)", "Godot Verify", "Windows Release Build"]
        self.assertEqual(["Godot Verify (suites 3/10)"], [name for name in names if refresh.SHARD_JOB.match(name)])


if __name__ == "__main__":
    unittest.main()
