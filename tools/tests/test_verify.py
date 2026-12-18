#!/usr/bin/env python3
"""Tests for the verification entrypoint's step runner."""

from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import os
import random
import sys
import tempfile
import unittest
from pathlib import Path


REPOSITORY = Path(__file__).resolve().parents[2]
MODULE_PATH = REPOSITORY / "tools/ci/verify.py"
SPEC = importlib.util.spec_from_file_location("verify", MODULE_PATH)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError(f"cannot load {MODULE_PATH}")
verify = importlib.util.module_from_spec(SPEC)
# dataclasses look their module up in sys.modules while the module executes.
sys.modules[SPEC.name] = verify
SPEC.loader.exec_module(verify)


class StepRunnerTests(unittest.TestCase):
    def test_successful_step_returns(self) -> None:
        verify._run([sys.executable, "-c", "pass"], timeout=30)

    def test_failing_step_raises(self) -> None:
        with self.assertRaisesRegex(RuntimeError, "exit code 3"):
            verify._run([sys.executable, "-c", "raise SystemExit(3)"], timeout=30)

    def test_hung_step_is_stopped_and_fails(self) -> None:
        with self.assertRaisesRegex(RuntimeError, "timed out"):
            verify._run([sys.executable, "-c", "import time; time.sleep(30)"], timeout=0.5)

    def test_script_error_fails_a_godot_step(self) -> None:
        script = "print('SCRIPT ERROR: Invalid call.'); print('   at: helper (res://tests/x.gd:7)'); print('PASS')"
        with self.assertRaisesRegex(RuntimeError, r"1 SCRIPT ERROR line\(s\)[\s\S]*res://tests/x.gd:7"):
            verify._run([sys.executable, "-c", script], timeout=30, fail_on_script_errors=True)

    def test_script_error_on_the_last_line_fails(self) -> None:
        with self.assertRaisesRegex(RuntimeError, "1 SCRIPT ERROR line"):
            verify._run([sys.executable, "-c", "print('PASS'); print('SCRIPT ERROR: at the end')"], timeout=30, fail_on_script_errors=True)

    def test_exit_code_is_reported_before_script_errors(self) -> None:
        with self.assertRaisesRegex(RuntimeError, "exit code 4"):
            verify._run([sys.executable, "-c", "print('SCRIPT ERROR: x'); raise SystemExit(4)"], timeout=30, fail_on_script_errors=True)

    def test_relayed_bytes_that_are_not_utf8_do_not_break_the_step(self) -> None:
        script = "import sys; sys.stdout.buffer.write(bytes([0xff, 0xfe, 10])); print('PASS')"
        verify._run([sys.executable, "-c", script], timeout=30, fail_on_script_errors=True)

    def test_hung_godot_step_is_stopped_and_fails(self) -> None:
        with self.assertRaisesRegex(RuntimeError, "timed out"):
            verify._run([sys.executable, "-c", "import time; time.sleep(30)"], timeout=0.5, fail_on_script_errors=True)

    def test_script_error_is_only_checked_in_godot_steps(self) -> None:
        verify._run([sys.executable, "-c", "print('SCRIPT ERROR: quoted by a tooling test')"], timeout=30)


class ImportRetryTests(unittest.TestCase):
    """The headless import runs once more when the process crashed, and only then."""

    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.marker = Path(self.temp.name) / "ran"

    def tearDown(self) -> None:
        self.temp.cleanup()

    def _step(self, first: str, second: str = "pass") -> list[str]:
        # The first run leaves a marker and does `first`; a run that finds it does `second`.
        script = Path(self.temp.name) / "step.py"
        script.write_text(
            "import os, signal, sys\n"
            f"marker = {str(self.marker)!r}\n"
            "again = os.path.exists(marker)\n"
            "open(marker, 'a').write('x')\n"
            f"if again:\n    {second}\nelse:\n    {first}\n",
            encoding="utf-8",
        )
        return [sys.executable, str(script)]

    def _runs(self) -> int:
        return len(self.marker.read_text()) if self.marker.exists() else 0

    def _crash(self) -> str:
        return "os.kill(os.getpid(), signal.SIGSEGV)" if os.name != "nt" else "import ctypes; ctypes.windll.kernel32.ExitProcess(0xC0000005)"

    def test_a_crash_is_run_once_more_and_then_passes(self) -> None:
        with contextlib.redirect_stdout(io.StringIO()) as out:
            verify._run_import(self._step(self._crash()), None, timeout=30)
        self.assertEqual(self._runs(), 2)
        self.assertIn("run once more", out.getvalue())

    def test_a_second_crash_fails(self) -> None:
        with contextlib.redirect_stdout(io.StringIO()), self.assertRaisesRegex(RuntimeError, "crashed"):
            verify._run_import(self._step(self._crash(), self._crash()), None, timeout=30)
        self.assertEqual(self._runs(), 2)

    def test_an_exit_code_is_not_run_again(self) -> None:
        with self.assertRaisesRegex(RuntimeError, "exit code 3"):
            verify._run_import(self._step("sys.exit(3)"), None, timeout=30)
        self.assertEqual(self._runs(), 1)

    def test_a_script_error_is_not_run_again(self) -> None:
        with contextlib.redirect_stdout(io.StringIO()), self.assertRaisesRegex(RuntimeError, "SCRIPT ERROR"):
            verify._run_import(self._step("print('SCRIPT ERROR: Parse error.')"), None, timeout=30)
        self.assertEqual(self._runs(), 1)

    def test_a_crash_after_a_script_error_is_not_run_again(self) -> None:
        first = "print('SCRIPT ERROR: Parse error.', flush=True); " + self._crash()
        with contextlib.redirect_stdout(io.StringIO()), self.assertRaises(RuntimeError) as raised:
            verify._run_import(self._step(first), None, timeout=30)
        self.assertNotIsInstance(raised.exception, verify.StepCrashed)
        self.assertEqual(self._runs(), 1)

    def test_what_counts_as_a_crash(self) -> None:
        self.assertTrue(verify._crashed(-6))
        self.assertTrue(verify._crashed(-11))
        self.assertTrue(verify._crashed(0xC0000005))
        self.assertFalse(verify._crashed(0))
        self.assertFalse(verify._crashed(1))
        self.assertFalse(verify._crashed(255))


class GameplaySuiteTests(unittest.TestCase):
    """Step 4 runs each *_test.gd in its own process and judges it by its run_suite.gd log."""

    SUITE = "res://tests/runtime/lake_test.gd"

    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)

    def tearDown(self) -> None:
        self.temp.cleanup()

    def _judge(self, log: str, returncode: int | None = 0):
        path = self.root / "suite.log"
        path.write_bytes(log.encode("utf-8"))
        run = verify.SuiteRun(self.SUITE, path)
        verify._check_suite_log(run, returncode)
        return run

    def test_every_test_file_is_discovered_without_registration(self) -> None:
        game = self.root / "game"
        for relative in ["tests/core/b_test.gd", "tests/runtime/a_test.gd", "tests/support/helper.gd", "tests/run_suite.gd"]:
            (game / relative).parent.mkdir(parents=True, exist_ok=True)
            (game / relative).write_text("extends RefCounted\n", encoding="utf-8")
        self.assertEqual(
            ["res://tests/core/b_test.gd", "res://tests/runtime/a_test.gd"], verify.discover_suites(game)
        )

    def test_suites_run_headless_at_a_fixed_frame_rate(self) -> None:
        command = verify.suite_command(Path("godot"), self.SUITE)
        self.assertEqual("godot", command[0])
        self.assertIn("--headless", command)
        # Frames follow one another at once instead of waiting for the wall clock.
        self.assertEqual("60", command[command.index("--fixed-fps") + 1])
        self.assertEqual(["--script", "res://tests/run_suite.gd", "--", self.SUITE], command[-4:])

    def test_slowest_suites_start_first(self) -> None:
        times = verify.SuiteTimes({"slow": 300.0, "mid": 90.0, "tied_b": 5.0, "tied_a": 5.0}, 60.0)
        self.assertEqual(
            ["slow", "mid", "new", "tied_a", "tied_b"],
            verify.suite_order(["tied_b", "new", "tied_a", "mid", "slow"], times),
        )

    def test_long_suites_have_their_own_limit(self) -> None:
        self.assertEqual(verify.suite_timeout("res://tests/core/anything_test.gd"), verify.SUITE_TIMEOUT_SECONDS)
        for name in ("world_soak", "snow_finance"):
            suite = f"res://tests/runtime/{name}_test.gd"
            self.assertGreater(verify.suite_timeout(suite), verify.SUITE_TIMEOUT_SECONDS, suite)
        # Each override names a suite that exists and leaves room over its recorded time.
        times = verify.load_suite_times()
        for suite, limit in verify.SUITE_TIMEOUT_OVERRIDES.items():
            self.assertTrue((REPOSITORY / "game" / suite.removeprefix("res://")).is_file(), suite)
            self.assertGreaterEqual(limit, 2 * times.of(suite), suite)

    def test_recorded_suite_times_are_usable(self) -> None:
        times = verify.load_suite_times()
        self.assertGreater(times.default_seconds, 0)
        self.assertEqual([], [suite for suite, seconds in times.recorded.items() if seconds <= 0])
        # A new suite may be missing, but a run of the shards rests on most of them being known.
        suites = verify.discover_suites(verify.REPOSITORY / "game")
        self.assertGreater(sum(suite in times.recorded for suite in suites), len(suites) * 0.9)

    def test_each_suite_goes_to_the_lightest_shard(self) -> None:
        times = verify.SuiteTimes({"a": 9.0, "b": 8.0, "c": 7.0, "d": 3.0, "e": 2.0, "f": 1.0}, 60.0)
        ordered = verify.suite_order(list("abcdef"), times)
        self.assertEqual(
            [["a", "f"], ["b", "e"], ["c", "d"]],
            [verify.shard_suites(ordered, times, (index, 3)) for index in (1, 2, 3)],
        )

    def test_shards_run_every_suite_once(self) -> None:
        discovered = verify.discover_suites(verify.REPOSITORY / "game")
        times = verify.load_suite_times()
        # The new suite has no record: it is still assigned, as default_seconds.
        suites = discovered + ["res://tests/runtime/not_measured_yet_test.gd"]
        ordered = verify.suite_order(suites, times)
        # CI passes the job count as N. A gap or duplicate in the matrix would lose suites.
        workflow = (REPOSITORY / ".github/workflows/ci.yml").read_text(encoding="utf-8")
        job = workflow.split("  verify-suites:", 1)[1].split("    steps:", 1)[0]
        matrix = job.split("      matrix:", 1)[1]
        axis, values = matrix.strip().split(":", 1)
        self.assertEqual("shard", axis)
        indices = json.loads(values)
        self.assertTrue(indices)
        self.assertEqual(list(range(1, len(indices) + 1)), indices)
        for count in (1, 3, 6, 7, 10, len(indices)):
            with self.subTest(count):
                shards = [verify.shard_suites(ordered, times, (index, count)) for index in range(1, count + 1)]
                self.assertEqual(sorted(suites), sorted(suite for shard in shards for suite in shard))
        self.assertEqual(ordered, verify.shard_suites(ordered, times, None))

    def test_shards_do_not_depend_on_the_discovery_order(self) -> None:
        suites = verify.discover_suites(verify.REPOSITORY / "game")
        times = verify.load_suite_times()
        ordered = verify.suite_order(suites, times)
        shuffled = list(suites)
        random.Random(7).shuffle(shuffled)
        reordered = verify.suite_order(shuffled, times)
        for index in range(1, 7):
            self.assertEqual(
                verify.shard_suites(ordered, times, (index, 6)), verify.shard_suites(reordered, times, (index, 6))
            )

    def test_shards_take_about_as_long(self) -> None:
        times = verify.load_suite_times()
        ordered = verify.suite_order(list(times.recorded), times)
        loads = [sum(times.of(suite) for suite in verify.shard_suites(ordered, times, (index, 6))) for index in range(1, 7)]
        self.assertLess(max(loads), sum(loads) / 6 * 1.05)

    def test_a_shard_runs_its_suites_slowest_first(self) -> None:
        times = verify.load_suite_times()
        ordered = verify.suite_order(list(times.recorded), times)
        for index in range(1, 7):
            shard = verify.shard_suites(ordered, times, (index, 6))
            self.assertEqual(verify.suite_order(shard, times), shard)

    def test_suite_shard_option_takes_k_of_n(self) -> None:
        self.assertEqual((2, 3), verify._arguments(["--suite-shard", "2/3"]).suite_shard)
        self.assertIsNone(verify._arguments([]).suite_shard)
        for arguments in (["--suite-shard", "0/3"], ["--suite-shard", "4/3"], ["--suite-shard", "3"],
                          ["--suite-shard", "1/3", "--skip-gameplay-tests"]):
            with self.subTest(arguments), self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
                verify._arguments(arguments)

    def test_passing_suite_counts_its_assertions(self) -> None:
        run = self._judge(f"{self.SUITE}  92 assertions, 0 failures, 4116 ms\nPASS: 1 suite(s), 92 assertions, 0 failure(s)\n")
        self.assertTrue(run.passed)
        self.assertEqual(92, run.assertions)

    def test_failed_assertions_are_named(self) -> None:
        run = self._judge(
            "lake_test.gd: existing Fill UI path at Lake\nlake_test.gd: Waterfall Fill regression\n"
            "FAIL: 1 suite(s), 92 assertions, 2 failure(s)\n",
            1,
        )
        self.assertFalse(run.passed)
        self.assertEqual(
            ["lake_test.gd: existing Fill UI path at Lake", "lake_test.gd: Waterfall Fill regression"], run.failures
        )

    def test_script_error_fails_a_suite_that_reports_pass(self) -> None:
        run = self._judge(
            "SCRIPT ERROR: Invalid call.\n   at: helper (res://tests/x.gd:7)\n"
            "PASS: 1 suite(s), 10 assertions, 0 failure(s)\n"
        )
        self.assertFalse(run.passed)
        self.assertEqual(["SCRIPT ERROR: Invalid call. at: helper (res://tests/x.gd:7)"], run.script_errors)

    def test_error_lines_the_runner_heard_are_its_own_to_judge(self) -> None:
        # Between the gate line and the summary run_suite.gd counts them (SuiteErrors).
        run = self._judge(
            "[gate] listening\nERROR: Combat encounter aborted: failure=X\n"
            "PASS: 1 suite(s), 10 assertions, 0 failure(s)\n"
        )
        self.assertTrue(run.passed)

    def test_an_error_line_before_the_gate_fails(self) -> None:
        run = self._judge(
            "ERROR: Failed loading resource: res://x.tres.\n[gate] listening\n"
            "PASS: 1 suite(s), 10 assertions, 0 failure(s)\n"
        )
        self.assertEqual(["error line before the suites ran: ERROR: Failed loading resource: res://x.tres."], run.problems)

    def test_an_error_line_after_the_summary_fails(self) -> None:
        run = self._judge(
            "[gate] listening\nPASS: 1 suite(s), 10 assertions, 0 failure(s)\n"
            "SHADER ERROR: Unknown identifier in expression: 'albedo'.\n"
        )
        self.assertEqual(["error line after the summary: SHADER ERROR: Unknown identifier in expression: 'albedo'."], run.problems)

    def test_an_undeclared_error_the_runner_reports_fails_the_suite(self) -> None:
        run = self._judge(
            "[gate] listening\nERROR: something broke\n"
            "lake_test.gd: undeclared ERROR something broke @ res://runtime/x.gd:3\n"
            "FAIL: 1 suite(s), 10 assertions, 1 failure(s)\n",
            1,
        )
        self.assertFalse(run.passed)
        self.assertEqual(["lake_test.gd: undeclared ERROR something broke @ res://runtime/x.gd:3"], run.failures)

    def test_suite_without_a_summary_returned_no_result(self) -> None:
        run = self._judge("Godot Engine v4.7.2\n", 1)
        self.assertFalse(run.passed)
        self.assertIn("returned no result", run.problems[0])

    def test_suite_that_ran_no_assertions_fails(self) -> None:
        run = self._judge("PASS: 1 suite(s), 0 assertions, 0 failure(s)\n")
        self.assertEqual(["no assertions ran"], run.problems)

    def test_nonzero_exit_fails_a_suite_that_reports_pass(self) -> None:
        run = self._judge("PASS: 1 suite(s), 5 assertions, 0 failure(s)\n", 3)
        self.assertEqual(["exit code 3"], run.problems)

    def test_fail_summary_without_failure_lines_still_fails(self) -> None:
        run = self._judge("FAIL: 1 suite(s), 7 assertions, 2 failure(s)\n", 1)
        self.assertEqual(["suite reported 2 failure(s)"], run.problems)

    def test_unloadable_suite_fails(self) -> None:
        run = self._judge(f"{self.SUITE}: cannot load or instantiate\nFAIL: 1 suite(s), 0 assertions, 1 failure(s)\n", 1)
        self.assertEqual([f"{self.SUITE}: cannot load or instantiate"], run.failures)
        self.assertFalse(run.passed)

    def test_stopped_process_is_gone(self) -> None:
        processes = verify._SuiteProcesses()
        with (self.root / "sleep.log").open("wb") as log:
            process = processes.start([sys.executable, "-c", "import time; time.sleep(60)"], dict(os.environ), log)
            self.assertIsNotNone(process)
            verify._kill_tree(process)
        self.assertIsNotNone(process.poll())
        processes.finish(process)
        processes.stop_all()
        with (self.root / "late.log").open("wb") as log:
            self.assertIsNone(processes.start([sys.executable, "-c", "pass"], dict(os.environ), log))


class ParallelismTests(unittest.TestCase):
    """How many suites run at once, and how they leave the desktop usable."""

    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)

    def tearDown(self) -> None:
        self.temp.cleanup()

    def test_jobs_follow_the_cpus_and_the_free_memory(self) -> None:
        gib = verify.GIB
        self.assertEqual(28, verify.default_jobs(cpus=28, available=64 * gib, on_ci=False))
        # 20 GiB free: 6 kept for the desktop, the rest at 1.8 GiB a suite.
        self.assertEqual(7, verify.default_jobs(cpus=28, available=20 * gib, on_ci=False))
        self.assertEqual(1, verify.default_jobs(cpus=8, available=2 * gib, on_ci=False))
        # A CI runner (4 CPUs, 16 GB, some of it taken) keeps no desktop: one suite per CPU.
        self.assertEqual(4, verify.default_jobs(cpus=4, available=12 * gib, on_ci=True))
        from unittest import mock

        with mock.patch.object(verify, "available_memory", return_value=None):
            self.assertEqual(8, verify.default_jobs(cpus=8))

    def test_free_memory_can_be_read_here(self) -> None:
        free = verify.available_memory()
        if sys.platform == "darwin":
            self.skipTest("not read on macOS")
        self.assertIsNotNone(free)
        self.assertGreater(free, 0)

    def _start(self, processes: verify._SuiteProcesses, name: str, seconds: float = 30) -> object:
        with (self.root / f"{name}.log").open("wb") as log:
            return processes.start([sys.executable, "-c", f"import time; time.sleep({seconds})"], dict(os.environ), log)

    def test_a_start_waits_for_free_memory(self) -> None:
        free = iter([10, 10, 200])
        processes = verify._SuiteProcesses(100, available=lambda: next(free), poll_seconds=0)
        # Nothing runs yet: the first suite starts without reading the free memory.
        first = self._start(processes, "first")
        second = self._start(processes, "second")
        try:
            self.assertIsNotNone(first)
            self.assertIsNotNone(second)
            self.assertEqual(1, processes.memory_waits)
            self.assertIsNone(next(free, None))
        finally:
            processes.stop_all()

    def test_a_stopped_run_starts_nothing_while_waiting(self) -> None:
        processes = verify._SuiteProcesses(100, available=lambda: (processes.stop_all(), 0)[1], poll_seconds=0)
        running = self._start(processes, "running")
        self.assertIsNotNone(running)
        self.assertIsNone(self._start(processes, "waiting"))
        verify._kill_tree(running)

    def test_godot_processes_run_below_normal_priority(self) -> None:
        with (self.root / "priority.log").open("wb") as log:
            process = verify._popen_low_priority([sys.executable, "-c", "import time; time.sleep(30)"], stdout=log)
        try:
            if os.name == "nt":
                import ctypes

                below_normal = 0x4000
                self.assertEqual(below_normal, ctypes.windll.kernel32.GetPriorityClass(int(process._handle)))
            else:
                self.assertGreaterEqual(os.getpriority(os.PRIO_PROCESS, process.pid), os.getpriority(os.PRIO_PROCESS, 0))
        finally:
            verify._kill_tree(process)


class BackgroundStepTests(unittest.TestCase):
    """Step 1 runs beside the next steps, its output in a log shown only when it fails."""

    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.log = Path(self.temp.name) / "step.log"

    def tearDown(self) -> None:
        self.temp.cleanup()

    def _step(self, code: str, timeout: float = 30) -> object:
        with contextlib.redirect_stdout(io.StringIO()):
            return verify._BackgroundStep("tooling", [sys.executable, "-c", code], self.log, timeout=timeout)

    def test_a_passing_step_names_its_summary(self) -> None:
        step = self._step("print('Ran 3 tests in 0.1s')")
        shown = io.StringIO()
        with contextlib.redirect_stdout(shown):
            step.finish()
        self.assertIn("tooling PASS (Ran 3 tests in 0.1s", shown.getvalue())

    def test_a_failing_step_fails_with_the_end_of_its_log(self) -> None:
        step = self._step("print('FAIL: test_x'); raise SystemExit(1)")
        with self.assertRaisesRegex(RuntimeError, "exit code 1(.|\n)*FAIL: test_x"):
            step.finish()

    def test_a_hung_step_is_stopped(self) -> None:
        step = self._step("import time; time.sleep(60)", timeout=0.5)
        with self.assertRaisesRegex(RuntimeError, "timed out"):
            step.finish()
        self.assertIsNotNone(step._process.poll())

    def test_the_tooling_tests_never_start_inside_themselves(self) -> None:
        from unittest import mock

        with mock.patch.dict(os.environ, {verify.INSIDE_TOOLING_TESTS: "1"}):
            with self.assertRaisesRegex(RuntimeError, "inside its own tooling tests"):
                verify._start_tooling_tests(sys.executable)


class _ToolingTestsStandIn:
    def __init__(self, error: str | None = None) -> None:
        self.error = error

    def finish(self) -> None:
        if self.error:
            raise RuntimeError(self.error)

    def stop(self) -> None:
        pass


class ReleaseStepTests(unittest.TestCase):
    """Step 5: the cleaned copy is imported, then started as a player starts it."""

    def _main(self, smoke_problems: list[str], tooling_error: str | None = None) -> tuple[int, list[str], str]:
        steps: list[str] = []
        from unittest import mock

        def record_run(command: list[str], **_kwargs: object) -> None:
            steps.append(" ".join(command))

        def record_start(godot: Path, project: Path, work: Path) -> list[str]:
            steps.append(f"start smoke on {project.name}")
            return smoke_problems

        errors = io.StringIO()
        with mock.patch.object(verify, "_run", side_effect=record_run), \
                mock.patch.object(verify, "resolve_godot", return_value=Path("godot")), \
                mock.patch.object(verify, "validate_godot_version", return_value="4.7.2"), \
                mock.patch.object(verify, "_godot_environment", return_value={}), \
                mock.patch.object(verify, "prepare_release_project"), \
                mock.patch.object(verify, "validate_release_project", return_value=[]), \
                mock.patch.object(verify, "run_start", side_effect=record_start), \
                mock.patch.object(verify, "_start_tooling_tests", return_value=_ToolingTestsStandIn(tooling_error)), \
                contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(errors):
            code = verify.main(["--skip-gameplay-tests", "--no-git"])
        return code, steps, errors.getvalue()

    def test_the_cleaned_copy_is_started_after_its_import(self) -> None:
        code, steps, _ = self._main([])
        self.assertEqual(0, code)
        self.assertEqual("start smoke on verify-release-project", steps[-1])
        self.assertIn("verify-release-project --editor --quit", steps[-2])

    def test_a_failed_tooling_test_fails_the_gate(self) -> None:
        code, _, errors = self._main([], tooling_error="Python tooling unit tests failed with exit code 1")
        self.assertEqual(1, code)
        self.assertIn("Python tooling unit tests failed", errors)

    def test_an_error_line_in_the_start_fails_the_gate(self) -> None:
        code, _, errors = self._main(["error line: SHADER ERROR: Unknown identifier"])
        self.assertEqual(1, code)
        self.assertIn("release start-up smoke failed", errors)
        self.assertIn("SHADER ERROR: Unknown identifier", errors)


if __name__ == "__main__":
    unittest.main()
