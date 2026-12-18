#!/usr/bin/env python3
"""Canonical local/CI verification entrypoint for Phase 10A."""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from dataclasses import dataclass, field
from pathlib import Path
from typing import BinaryIO, Callable


REPOSITORY = Path(__file__).resolve().parents[2]
BUILD_SCRIPT_DIR = REPOSITORY / "tools/build"
sys.path.insert(0, str(BUILD_SCRIPT_DIR))

from build import BuildError, _godot_environment, resolve_godot, validate_godot_version  # noqa: E402
from prepare_release_project import prepare_release_project, validate_release_project  # noqa: E402

sys.path.insert(0, str(REPOSITORY / "tools/ci"))
from start_smoke import ERROR_LINE, run_start  # noqa: E402
import change_scope  # noqa: E402


# A step that outlives its budget has hung (e.g. a GDScript error that stops a SceneTree
# script before it can quit); fail it instead of waiting forever. CI's job limits bound
# each job's run. Gameplay suites run one Godot process each, so their budget is per suite;
# the slowest takes a few minutes.
TOOLING_TIMEOUT_SECONDS = 10 * 60
IMPORT_TIMEOUT_SECONDS = 10 * 60
SUITE_TIMEOUT_SECONDS = 10 * 60
# Suites that are long by design get a limit of their own. The world soak walks every region
# for hours of world time (28 stays: about 230 s alone on a desktop, more with many suites
# beside it on a runner); it was cut from 36 stays once to fit the 600 s every suite had.
# The strength suites fight each must-win fight about 45 times, and once more as often when the first
# sample falls outside its band (boss_strength_test.gd, 成长曲线 A): up to twice their recorded time
# (on PR #441's run the slowest took 466 s with some re-measures, against 600).
BOSS_STRENGTH_TIMEOUT_SECONDS = 20 * 60
SUITE_TIMEOUT_OVERRIDES: dict[str, float] = {
    "res://tests/runtime/world_soak_test.gd": 25 * 60,
    # Six money scenarios each start a fresh writer and reader. The twelve cold
    # launches took 393 s on the retry of #612 and exceeded 600 s on a busy runner.
    "res://tests/runtime/snow_finance_test.gd": 15 * 60,
    "res://tests/runtime/boss_strength_bearer_fist_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
    "res://tests/runtime/boss_strength_bearer_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
    "res://tests/runtime/boss_strength_demon_fist_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
    "res://tests/runtime/boss_strength_demon_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
    "res://tests/runtime/boss_strength_faction_easy_fist_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
    "res://tests/runtime/boss_strength_faction_easy_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
    "res://tests/runtime/boss_strength_faction_fist_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
    "res://tests/runtime/boss_strength_faction_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
    "res://tests/runtime/boss_strength_finale_fist_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
    "res://tests/runtime/boss_strength_finale_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
    "res://tests/runtime/boss_strength_fist_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
    "res://tests/runtime/boss_strength_guanbei_fist_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
    "res://tests/runtime/boss_strength_guanbei_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
    "res://tests/runtime/boss_strength_test.gd": BOSS_STRENGTH_TIMEOUT_SECONDS,
}
SCRIPT_ERROR_MARKER = "SCRIPT ERROR"
SUITE_RUNNER = "res://tests/run_suite.gd"
# run_suite.gd hears every error line between this line and its summary, and fails a suite on
# any it did not declare (tests/support/suite_errors.gd). An ERROR or SHADER ERROR line before
# it (start-up) or after the summary (exit) is verify's to catch.
SUITE_GATE_OPEN = "[gate] listening"
# Every frame steps the game by 1/60 s and the next starts at once. Without it a headless
# Godot paces physics frames by the wall clock, so a suite awaiting physics frames waits
# 1/60 s for each (60 of them: 1000 ms against 48 ms). The game's own delta is 1/60 s either
# way; only the waiting between frames goes. Cold-process children await a frame or two and
# start without it.
SUITE_ENGINE_ARGUMENTS = ("--headless", "--fixed-fps", "60")
# Each suite's time on a CI runner: the order suites start in and the split into shards both
# come from it. A new suite needs no entry (it counts as default_seconds). When the shards
# drift apart, refresh it: python tools/ci/refresh_suite_seconds.py --run <a green CI run>.
SUITE_TIMES = REPOSITORY / "tools/ci/suite_seconds.json"
# How many suites run at once by default: one per CPU, as many as the free memory holds. A
# heavy suite (a world build, a cold-process child) peaks near 1.7 GB; the reserve is what the
# desktop and the editor keep. Before each start the free memory is checked again, so a box
# that filled up meanwhile (another session's suites, a browser) waits instead of paging.
GIB = 1024 ** 3
MEMORY_PER_SUITE = int(1.8 * GIB)
MEMORY_RESERVE = 6 * GIB
# A CI runner has no desktop to keep.
MEMORY_RESERVE_ON_CI = 1 * GIB
MEMORY_TO_START = 3 * GIB
# Godot processes run below normal priority: the desktop stays responsive while every core is
# busy, and nothing else on the box is slower for it when it is idle.
LOW_PRIORITY_NICENESS = 10
TOOLING_TESTS = ["-m", "unittest", "discover", "-s", "tools/tests", "-p", "test_*.py", "-v"]
SUITE_SUMMARY = re.compile(r"^(PASS|FAIL): (\d+) suite\(s\), (\d+) assertions, (\d+) failure\(s\)$")


def _run(
    command: list[str],
    cwd: Path = REPOSITORY,
    env: dict[str, str] | None = None,
    timeout: float = TOOLING_TIMEOUT_SECONDS,
    fail_on_script_errors: bool = False,
    echo: BinaryIO | None = None,
) -> None:
    """Runs one step. A Godot step (fail_on_script_errors) has its output relayed (to `echo`
    when given, else the console) and fails on a SCRIPT ERROR line: a crashed import still
    exits 0. Other steps write straight to the console as before."""
    print(f"+ {' '.join(command)}", flush=True)
    if not fail_on_script_errors:
        try:
            result = subprocess.run(command, cwd=cwd, env=env, check=False, timeout=timeout)
        except subprocess.TimeoutExpired:
            raise RuntimeError(f"verification command timed out after {timeout:g} s and was stopped") from None
        if result.returncode != 0:
            raise RuntimeError(f"verification command failed with exit code {result.returncode}")
        return
    process = _popen_low_priority(command, cwd=cwd, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    script_errors: list[str] = []
    relay = threading.Thread(target=_relay_output, args=(process.stdout, script_errors, echo), daemon=True)
    relay.start()
    try:
        returncode = process.wait(timeout=timeout)
    except subprocess.TimeoutExpired:
        process.kill()
        process.wait()
        relay.join(timeout=5)
        raise RuntimeError(f"verification command timed out after {timeout:g} s and was stopped") from None
    # A grandchild still holding the pipe must not hang the step.
    relay.join(timeout=30)
    # A crash after a SCRIPT ERROR fails on the error (no second run that might not print it).
    if _crashed(returncode) and not script_errors:
        raise StepCrashed(f"verification command failed with exit code {returncode} (crashed)")
    if returncode != 0:
        raise RuntimeError(f"verification command failed with exit code {returncode}")
    if script_errors:
        shown = "\n".join(script_errors[:20])
        raise RuntimeError(f"{len(script_errors)} {SCRIPT_ERROR_MARKER} line(s) in the output:\n{shown}")


def _popen_low_priority(command: list[str], **kwargs: object) -> subprocess.Popen[bytes]:
    """Popen below normal priority (LOW_PRIORITY_NICENESS); the processes it starts inherit it."""
    if os.name == "nt":
        kwargs["creationflags"] = subprocess.BELOW_NORMAL_PRIORITY_CLASS
    process = subprocess.Popen(command, **kwargs)  # type: ignore[call-overload]
    if os.name != "nt":
        try:
            os.setpriority(os.PRIO_PROCESS, process.pid, LOW_PRIORITY_NICENESS)
        except OSError:
            pass
    return process


def available_memory() -> int | None:
    """The physical memory free for new processes, in bytes; None where it cannot be read."""
    if os.name == "nt":
        import ctypes

        class MemoryStatus(ctypes.Structure):
            _fields_ = [
                ("length", ctypes.c_ulong),
                ("memory_load", ctypes.c_ulong),
                ("total_physical", ctypes.c_ulonglong),
                ("available_physical", ctypes.c_ulonglong),
                ("total_page_file", ctypes.c_ulonglong),
                ("available_page_file", ctypes.c_ulonglong),
                ("total_virtual", ctypes.c_ulonglong),
                ("available_virtual", ctypes.c_ulonglong),
                ("available_extended_virtual", ctypes.c_ulonglong),
            ]

        status = MemoryStatus()
        status.length = ctypes.sizeof(MemoryStatus)
        if not ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(status)):  # type: ignore[attr-defined]
            return None
        return int(status.available_physical)
    try:
        with open("/proc/meminfo", encoding="ascii") as meminfo:
            for line in meminfo:
                if line.startswith("MemAvailable:"):
                    return int(line.split()[1]) * 1024
    except (OSError, ValueError, IndexError):
        pass
    return None


class _BackgroundStep:
    """A step that runs beside the next ones, its output kept in a log: printed only when it
    fails, so it does not interleave with theirs."""

    def __init__(self, title: str, command: list[str], log: Path, timeout: float = TOOLING_TIMEOUT_SECONDS) -> None:
        self.title = title
        self.log = log
        self.timeout = timeout
        self._started = time.monotonic()
        log.parent.mkdir(parents=True, exist_ok=True)
        print(f"+ {' '.join(command)} (beside the next steps; log: {_shown(log)})", flush=True)
        with log.open("wb") as output:
            self._process = _popen_low_priority(
                command, cwd=REPOSITORY, stdin=subprocess.DEVNULL, stdout=output, stderr=subprocess.STDOUT
            )

    def finish(self) -> None:
        """Waits for the step; fails with the end of its log on a nonzero exit or a hang."""
        remaining = max(1.0, self.timeout - (time.monotonic() - self._started))
        try:
            returncode = self._process.wait(timeout=remaining)
        except subprocess.TimeoutExpired:
            self.stop()
            raise RuntimeError(f"{self.title} timed out after {self.timeout:g} s and was stopped (log: {_shown(self.log)})") from None
        lines = [_console_line(raw) for raw in self.log.read_bytes().splitlines()]
        if returncode != 0:
            tail = "\n".join(f"  | {line}" for line in lines[-60:])
            raise RuntimeError(f"{self.title} failed with exit code {returncode} (log: {_shown(self.log)}):\n{tail}")
        summary = next((line for line in reversed(lines) if line.startswith("Ran ")), "done")
        print(f"{self.title} PASS ({summary})", flush=True)

    def stop(self) -> None:
        if self._process.poll() is None:
            _kill_tree(self._process)


class _ReleaseCheck:
    """Step 5's import of the cleaned copy and its start, on a thread beside step 4. The copy
    is made before the suites start (preparing it hashes game/ before and after, which a suite
    writing beside it would upset); its import and start touch only the copy."""

    def __init__(self, godot: Path, godot_env: dict[str, str], release_project: Path) -> None:
        self.log = REPOSITORY / "build/verify-release-import.log"
        self._error: BaseException | None = None
        self._thread = threading.Thread(target=self._check, args=(godot, godot_env, release_project), daemon=True)
        self._thread.start()

    def _check(self, godot: Path, godot_env: dict[str, str], release_project: Path) -> None:
        try:
            self.log.parent.mkdir(parents=True, exist_ok=True)
            with self.log.open("wb") as echo:
                try:
                    _run_import([str(godot), "--headless", "--path", str(release_project), "--editor", "--quit"], godot_env, echo=echo)
                except RuntimeError as error:
                    raise RuntimeError(f"release project import: {error} (log: {_shown(self.log)})") from None
            # The cleaned copy started as a player starts it: main menu, 新的旅程, a few hundred
            # frames, one save. Any error line fails it (the import above logs missing-import
            # errors of its own on a cold cache, so only its SCRIPT ERROR lines count).
            problems = run_start(godot, release_project, REPOSITORY / "build/verify-start-smoke")
            if problems:
                raise RuntimeError("release start-up smoke failed (log: build/verify-start-smoke/start.log):\n" + "\n".join(problems[:30]))
        except BaseException as error:  # noqa: BLE001 - judged on the main thread
            self._error = error

    def wait(self) -> None:
        self._thread.join()

    def finish(self) -> None:
        self.wait()
        if self._error is not None:
            raise self._error
        print("Release start-up smoke PASS", flush=True)


def _shown(path: Path) -> str:
    try:
        return path.relative_to(REPOSITORY).as_posix()
    except ValueError:
        return str(path)


class StepCrashed(RuntimeError):
    """A Godot step the process itself crashed out of (a signal, or a Windows fault code)."""


def _crashed(returncode: int) -> bool:
    """Killed by a signal (POSIX: negative) or ended by an unhandled fault (Windows: an NTSTATUS
    error, 0xC0000000 and above, e.g. 0xC0000005 for an access violation)."""
    return returncode < 0 or returncode >= 0xC0000000


def _run_import(
    command: list[str], env: dict[str, str] | None, timeout: float = IMPORT_TIMEOUT_SECONDS, echo: BinaryIO | None = None
) -> None:
    """The editor's headless import, run once more if the process crashed. Godot 4.7.2 now and
    then segfaults on the main thread at exit, after the import has finished and every worker
    thread has ended (CI 2026-11-20: exit -6 or -11, no message, in about one cold import in
    twenty). A second run is warm and short; a crash again, an exit code or a SCRIPT ERROR line
    still fails the step."""
    try:
        _run(command, env=env, timeout=timeout, fail_on_script_errors=True, echo=echo)
    except StepCrashed as crash:
        print(f"{crash}; the import is run once more", flush=True)
        _run(command, env=env, timeout=timeout, fail_on_script_errors=True, echo=echo)


class _ScriptErrorCollector:
    """Remembers each SCRIPT ERROR line with the `at:` line Godot prints after it."""

    def __init__(self, script_errors: list[str]) -> None:
        self.script_errors = script_errors
        self._pending: str | None = None

    def feed(self, line: str) -> None:
        if self._pending is not None:
            at = line.strip()
            self.script_errors.append(f"{self._pending} {at}" if at.startswith("at:") else self._pending)
            self._pending = None
        if SCRIPT_ERROR_MARKER in line:
            self._pending = line

    def finish(self) -> None:
        if self._pending is not None:
            self.script_errors.append(self._pending)
            self._pending = None


def _console_line(raw: bytes) -> str:
    return raw.decode("utf-8", "replace").rstrip().encode("ascii", "backslashreplace").decode("ascii")


def _relay_output(stream: BinaryIO, script_errors: list[str], echo: BinaryIO | None = None) -> None:
    """Copies the child's output bytes unchanged (to `echo`, else the console) and collects its
    SCRIPT ERROR lines. Keeps draining if the console fails."""
    collector = _ScriptErrorCollector(script_errors)
    for raw in iter(stream.readline, b""):
        try:
            target = echo if echo is not None else sys.stdout.buffer
            target.write(raw)
            target.flush()
        except (AttributeError, OSError, ValueError):
            pass
        collector.feed(_console_line(raw))
    collector.finish()
    stream.close()


@dataclass
class SuiteRun:
    """One suite, run in its own Godot process through run_suite.gd."""

    path: str
    log: Path
    seconds: float = 0.0
    assertions: int = 0
    problems: list[str] = field(default_factory=list)
    failures: list[str] = field(default_factory=list)
    script_errors: list[str] = field(default_factory=list)

    @property
    def passed(self) -> bool:
        return not (self.problems or self.failures or self.script_errors)


def discover_suites(game: Path) -> list[str]:
    """Every *_test.gd under game/tests as a res:// path: a new suite needs no registration."""
    return sorted("res://" + path.relative_to(game).as_posix() for path in (game / "tests").rglob("*_test.gd"))


@dataclass(frozen=True)
class SuiteTimes:
    """Measured seconds per suite; default_seconds stands in for one not yet measured."""

    recorded: dict[str, float]
    default_seconds: float

    def of(self, suite: str) -> float:
        return self.recorded.get(suite, self.default_seconds)


def load_suite_times(path: Path = SUITE_TIMES) -> SuiteTimes:
    data = json.loads(path.read_text(encoding="utf-8"))
    return SuiteTimes(data["suites"], data["default_seconds"])


def suite_order(suites: list[str], times: SuiteTimes) -> list[str]:
    """The order suites start in: slowest first, so no slow suite runs alone at the end.
    The path breaks ties, so every shard job computes the same order."""
    return sorted(suites, key=lambda suite: (-times.of(suite), suite))


def parse_shard(value: str) -> tuple[int, int]:
    """--suite-shard K/N, with 1 <= K <= N."""
    match = re.fullmatch(r"(\d+)/(\d+)", value)
    if match is None or not 1 <= int(match.group(1)) <= int(match.group(2)):
        raise argparse.ArgumentTypeError(f"expected K/N with 1 <= K <= N, got {value!r}")
    return int(match.group(1)), int(match.group(2))


def shard_suites(ordered: list[str], times: SuiteTimes, shard: tuple[int, int] | None) -> list[str]:
    """Shard K of N of the start order: each suite in turn goes to the lightest shard so far
    (the first of equals), so the N shards run every suite once and take about as long.
    Every shard job computes the whole split and keeps its own part, in start order."""
    if shard is None:
        return ordered
    index, count = shard
    loads = [0.0] * count
    shards: list[list[str]] = [[] for _ in range(count)]
    for suite in ordered:
        lightest = loads.index(min(loads))
        shards[lightest].append(suite)
        loads[lightest] += times.of(suite)
    return shards[index - 1]


def suite_timeout(suite: str, default: float = SUITE_TIMEOUT_SECONDS) -> float:
    """The limit a suite runs under: its own (SUITE_TIMEOUT_OVERRIDES), else `default`."""
    return SUITE_TIMEOUT_OVERRIDES.get(suite, default)


def default_jobs(cpus: int | None = None, available: int | None = None, on_ci: bool | None = None) -> int:
    """One suite per CPU, no more than the free memory holds beside the reserve."""
    cpus = cpus or os.cpu_count() or 1
    if available is None:
        available = available_memory()
    if available is None:
        return cpus
    if on_ci is None:
        on_ci = os.environ.get("CI", "").lower() == "true"
    reserve = MEMORY_RESERVE_ON_CI if on_ci else MEMORY_RESERVE
    return max(1, min(cpus, (available - reserve) // MEMORY_PER_SUITE))


class _SuiteProcesses:
    """The suite processes still running, so an interrupt can stop them together with the
    child Godot processes some suites start (cold-process saves)."""

    def __init__(
        self,
        memory_to_start: int = 0,
        available: Callable[[], int | None] = available_memory,
        poll_seconds: float = 1.0,
    ) -> None:
        self._lock = threading.Lock()
        self._starting = threading.Lock()
        self._running: set[subprocess.Popen[bytes]] = set()
        self._stopping = False
        self._memory_to_start = memory_to_start
        self._available = available
        self._poll_seconds = poll_seconds
        self.memory_waits = 0

    def start(self, command: list[str], env: dict[str, str], log: BinaryIO) -> subprocess.Popen[bytes] | None:
        """Starts a suite once memory_to_start is free; at once when none is running, so a box
        that cannot hold one suite beside the rest still runs them, one at a time."""
        with self._starting:
            waited = False
            while True:
                with self._lock:
                    if self._stopping:
                        return None
                    if not self._running:
                        break
                free = self._available()
                if free is None or free >= self._memory_to_start:
                    break
                waited = True
                time.sleep(self._poll_seconds)
            if waited:
                self.memory_waits += 1
            with self._lock:
                if self._stopping:
                    return None
                process = _popen_low_priority(
                    command,
                    cwd=REPOSITORY,
                    env=env,
                    stdin=subprocess.DEVNULL,
                    stdout=log,
                    stderr=subprocess.STDOUT,
                    start_new_session=os.name != "nt",
                )
                self._running.add(process)
                return process

    def finish(self, process: subprocess.Popen[bytes]) -> None:
        with self._lock:
            self._running.discard(process)

    def stop_all(self) -> None:
        with self._lock:
            self._stopping = True
            running = list(self._running)
        for process in running:
            _kill_tree(process)


def _kill_tree(process: subprocess.Popen[bytes]) -> None:
    """Stops a suite process and every process it started."""
    if process.poll() is not None:
        return
    if os.name == "nt":
        subprocess.run(["taskkill", "/F", "/T", "/PID", str(process.pid)], capture_output=True, check=False)
    else:
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    try:
        process.wait(timeout=30)
    except subprocess.TimeoutExpired:
        process.kill()
        process.wait()


def suite_command(godot: Path, suite: str) -> list[str]:
    """The Godot command line that runs one suite."""
    return [str(godot), *SUITE_ENGINE_ARGUMENTS, "--path", "game", "--script", SUITE_RUNNER, "--", suite]


def _run_suite(
    godot: Path, suite: str, env: dict[str, str], log_path: Path, timeout: float, processes: _SuiteProcesses
) -> SuiteRun:
    run = SuiteRun(suite, log_path)
    command = suite_command(godot, suite)
    started = time.monotonic()
    returncode: int | None = None
    with log_path.open("wb") as log:
        process = processes.start(command, env, log)
        if process is None:
            run.problems.append("not run (verification stopped)")
            return run
        try:
            returncode = process.wait(timeout=timeout)
        except subprocess.TimeoutExpired:
            _kill_tree(process)
            run.problems.append(f"timed out after {timeout:g} s and was stopped")
        finally:
            processes.finish(process)
    run.seconds = time.monotonic() - started
    _check_suite_log(run, returncode)
    return run


def _check_suite_log(run: SuiteRun, returncode: int | None) -> None:
    """A suite fails on a FAIL summary, on any SCRIPT ERROR line (a runtime error inside a
    helper ends only that helper, so the suite can still report PASS), on an ERROR or SHADER
    ERROR line run_suite.gd could not hear (before its gate opened or after its summary; it
    judges those in between itself), on a nonzero exit, and when it printed no summary or no
    assertions (it stopped before reporting)."""
    suite_file = run.path.rsplit("/", 1)[-1]
    collector = _ScriptErrorCollector(run.script_errors)
    summary: re.Match[str] | None = None
    lines = [_console_line(raw) for raw in run.log.read_bytes().splitlines()]
    heard = SUITE_GATE_OPEN not in lines
    for line in lines:
        if line == SUITE_GATE_OPEN:
            heard = True
        # run_suite.gd prints each failed assertion as "<suite file>: <description>".
        if line.startswith((f"{suite_file}: ", f"{run.path}: ")):
            run.failures.append(line)
        else:
            collector.feed(line)
            if (not heard or summary is not None) and ERROR_LINE.match(line) and SCRIPT_ERROR_MARKER not in line:
                run.problems.append(f"error line {'after the summary' if summary is not None else 'before the suites ran'}: {line.strip()}")
        match = SUITE_SUMMARY.match(line)
        if match:
            summary = match
    collector.finish()
    if summary is not None:
        run.assertions = int(summary.group(3))
    if returncode is None:
        return
    if summary is None:
        run.problems.append(f"returned no result (exit code {returncode}, no summary line)")
        return
    if summary.group(1) != "PASS" and not run.failures:
        run.problems.append(f"suite reported {summary.group(4)} failure(s)")
    elif summary.group(1) == "PASS" and returncode != 0:
        run.problems.append(f"exit code {returncode}")
    if run.assertions == 0:
        run.problems.append("no assertions ran")


def as_suite_path(argument: str) -> str:
    """A suite or folder as the command line names it (game/tests/x, tests/x, res://tests/x) as a
    res:// path."""
    relative = argument.replace("\\", "/").removeprefix("res://").removeprefix("./").removeprefix("game/")
    return "res://" + relative.rstrip("/")


def selected_suites(discovered: list[str], chosen: list[str]) -> list[str]:
    """The suites of `discovered` that `chosen` names: a suite itself, or a folder holding it.
    A name that matches nothing is an error (a typo would otherwise run nothing and pass)."""
    wanted = [as_suite_path(argument) for argument in chosen]
    unmatched = [name for name in wanted if not any(suite == name or suite.startswith(name + "/") for suite in discovered)]
    if unmatched:
        raise RuntimeError("no suite matches: " + ", ".join(unmatched))
    return [suite for suite in discovered if any(suite == name or suite.startswith(name + "/") for name in wanted)]


def run_gameplay_suites(
    godot: Path,
    jobs: int,
    timeout: float = SUITE_TIMEOUT_SECONDS,
    shard: tuple[int, int] | None = None,
    only: list[str] | None = None,
) -> None:
    """Runs every suite (or those of `only`, or one shard of them) in its own Godot process,
    `jobs` at a time. Each process gets its own user data directory, so no two suites share
    save files."""
    discovered = discover_suites(REPOSITORY / "game")
    if not discovered:
        raise RuntimeError("no *_test.gd suites found under game/tests")
    if only is not None:
        discovered = [suite for suite in discovered if suite in only]
    times = load_suite_times()
    suites = shard_suites(suite_order(discovered, times), times, shard)
    if not suites:
        if only is not None:
            print("No suite of this selection falls in this shard", flush=True)
            return
        raise RuntimeError(f"suite shard {shard[0]}/{shard[1]} has no suites")
    work_root = REPOSITORY / "build/verify-suites"
    if work_root.exists():
        shutil.rmtree(work_root)
    (work_root / "logs").mkdir(parents=True)
    jobs = max(1, min(jobs, len(suites)))
    share = f"{len(suites)} suites" if shard is None else f"{len(suites)} of {len(discovered)} suites (shard {shard[0]}/{shard[1]})"
    print(f"{share}, {jobs} at a time; logs in build/verify-suites/logs", flush=True)
    processes = _SuiteProcesses(MEMORY_TO_START)
    runs: list[SuiteRun] = []
    started = time.monotonic()
    pool = ThreadPoolExecutor(max_workers=jobs)
    try:
        futures = []
        for suite in suites:
            name = suite.removeprefix("res://tests/").removesuffix(".gd").replace("/", "__")
            env = _godot_environment(work_root / "env" / name)
            log = work_root / "logs" / f"{name}.log"
            futures.append(pool.submit(_run_suite, godot, suite, env, log, suite_timeout(suite, timeout), processes))
        for future in as_completed(futures):
            run = future.result()
            runs.append(run)
            print(
                f"[{len(runs)}/{len(suites)}] {'PASS' if run.passed else 'FAIL'} {run.path}  "
                f"{run.assertions} assertions, {run.seconds:.1f} s",
                flush=True,
            )
    except BaseException:
        processes.stop_all()
        pool.shutdown(wait=True, cancel_futures=True)
        raise
    pool.shutdown(wait=True)
    elapsed = time.monotonic() - started

    slowest = sorted(runs, key=lambda run: run.seconds, reverse=True)[:5]
    print("Slowest: " + ", ".join(f"{run.path.rsplit('/', 1)[-1]} {run.seconds:.0f} s" for run in slowest), flush=True)
    failed = sorted((run for run in runs if not run.passed), key=lambda run: run.path)
    for run in failed:
        print(f"\nFAIL {run.path} (log: {run.log.relative_to(REPOSITORY).as_posix()})", flush=True)
        for line in run.problems + run.failures[:20] + run.script_errors[:20]:
            print(f"  {line}", flush=True)
        print("  --- last lines of the log ---", flush=True)
        for raw in run.log.read_bytes().splitlines()[-40:]:
            print(f"  | {_console_line(raw)}", flush=True)
    assertions = sum(run.assertions for run in runs)
    print(
        f"{'PASS' if not failed else 'FAIL'}: {len(runs)} suites, {assertions} assertions, "
        f"{len(failed)} failed, {elapsed / 60:.1f} min with {jobs} at a time"
        + (f" ({processes.memory_waits} start(s) waited for free memory)" if processes.memory_waits else ""),
        flush=True,
    )
    if failed:
        raise RuntimeError(f"{len(failed)} gameplay suite(s) failed: " + ", ".join(run.path for run in failed))


def _parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot")
    parser.add_argument("--no-git", action="store_true")
    parser.add_argument("--skip-gameplay-tests", action="store_true")
    parser.add_argument(
        "--suite-shard",
        type=parse_shard,
        metavar="K/N",
        help="run only shard K of N of the gameplay suites (steps 3 and 4); the other steps run "
        "with --skip-gameplay-tests. CI splits the suites this way; locally run everything",
    )
    parser.add_argument(
        "--scope",
        choices=change_scope.SCOPES,
        help="run only what a change of this scope needs (tools/ci/change_scope.py): docs and "
        "tooling run steps 1 and 2, locale runs every step with the suites that switch language; "
        "default full",
    )
    parser.add_argument(
        "--changed-since",
        metavar="REF",
        help="the scope of what changed since REF (its merge base, plus uncommitted work), e.g. origin/main",
    )
    parser.add_argument(
        "--suites",
        nargs="+",
        metavar="PATH",
        help="step 4 runs only these suites or folders of them (game/tests/..., tests/... or res://tests/...); "
        "the other steps run as ever. For checking a change locally; CI runs every suite",
    )
    parser.add_argument(
        "--jobs",
        type=int,
        default=default_jobs(),
        help="gameplay suites run at the same time (default: the CPU count, fewer when the free "
        "memory holds fewer)",
    )
    return parser


def _arguments(argv: list[str] | None) -> argparse.Namespace:
    parser = _parser()
    args = parser.parse_args(argv)
    if args.suite_shard is not None and args.skip_gameplay_tests:
        parser.error("--suite-shard runs gameplay suites; it cannot be combined with --skip-gameplay-tests")
    if args.scope is not None and args.changed_since is not None:
        parser.error("--scope and --changed-since both say what to run; give one")
    if args.suites is not None and (args.skip_gameplay_tests or args.suite_shard is not None):
        parser.error("--suites picks the suites to run; it cannot be combined with --skip-gameplay-tests or --suite-shard")
    return args


def _scope(args: argparse.Namespace) -> str:
    if args.changed_since is not None:
        try:
            paths = change_scope.changed_paths(args.changed_since)
        except RuntimeError as error:
            print(f"{error}; checking everything", flush=True)
            return change_scope.FULL
        scope = change_scope.change_scope(paths)
        print(f"Change scope since {args.changed_since}: {scope} ({len(paths)} path(s) changed)", flush=True)
        return scope
    return args.scope or change_scope.FULL


def main(argv: list[str] | None = None) -> int:
    args = _arguments(argv)
    shard = args.suite_shard
    scope = _scope(args)
    python = sys.executable
    release_project = REPOSITORY / "build/verify-release-project"
    tooling_tests: _BackgroundStep | None = None
    release_check: _ReleaseCheck | None = None
    try:
        if shard is None:
            print("[2/5] Repository/static checks", flush=True)
            command = [python, "tools/ci/repository_checks.py"]
            if args.no_git:
                command.append("--no-git")
            _run(command)

            # A minute of single-core work: it runs beside the import and the suites and is
            # judged once they are done.
            print("[1/5] Python tooling unit tests, beside steps 3 and 4", flush=True)
            tooling_tests = _start_tooling_tests(python)
        else:
            print(f"Suite shard {shard[0]}/{shard[1]}: steps 3 and 4 only (steps 1, 2 and 5 run with --skip-gameplay-tests)", flush=True)

        if scope not in change_scope.GODOT_SCOPES:
            print(f"[3/5], [4/5], [5/5] SKIPPED: a {scope} change starts no Godot step (tools/ci/change_scope.py)", flush=True)
            if shard is not None:
                print(f"Suite shard {shard[0]}/{shard[1]} PASS (nothing to run for a {scope} change)", flush=True)
                return 0
            if tooling_tests is not None:
                tooling_tests.finish()
            print(f"Phase 10A verification PASS for a {scope} change (steps 1 and 2)", flush=True)
            return 0

        godot = resolve_godot(args.godot)
        validate_godot_version(godot)
        godot_env = _godot_environment(REPOSITORY / "build/verify-godot-environment")
        print("[3/5] Development Godot headless editor validation", flush=True)
        _run_import([str(godot), "--headless", "--path", "game", "--editor", "--quit"], godot_env)

        if shard is None:
            print("[5/5] Actual release sanitizer and sanitized-project validation; its import and start beside step 4", flush=True)
            prepare_release_project(REPOSITORY / "game", release_project)
            errors = validate_release_project(release_project)
            if errors:
                raise RuntimeError("\n".join(errors))
            release_check = _start_release_check(godot, godot_env, release_project)

        print("[4/5] Complete gameplay test suites, one process each", flush=True)
        only: list[str] | None = None
        if args.suites is not None:
            only = selected_suites(discover_suites(REPOSITORY / "game"), args.suites)
            print(f"Only the {len(only)} suite(s) --suites names", flush=True)
        elif scope == change_scope.LOCALE:
            only = change_scope.locale_suites(REPOSITORY / "game", discover_suites(REPOSITORY / "game"))
            print(f"A locale change: only the {len(only)} suites that switch language", flush=True)
        if args.skip_gameplay_tests:
            print("SKIPPED (--skip-gameplay-tests)", flush=True)
        else:
            run_gameplay_suites(godot, args.jobs, shard=shard, only=only)
        if shard is not None:
            print(f"Suite shard {shard[0]}/{shard[1]} PASS", flush=True)
            return 0
        if tooling_tests is not None:
            tooling_tests.finish()
        if release_check is not None:
            finishing, release_check = release_check, None
            finishing.finish()
        if args.skip_gameplay_tests:
            print("Phase 10A verification PASS without the gameplay suites", flush=True)
        elif only is not None:
            print(f"Phase 10A verification PASS with {len(only)} of the gameplay suites", flush=True)
        else:
            print("Phase 10A verification PASS", flush=True)
        return 0
    except (BuildError, OSError, RuntimeError) as error:
        # A failed step 4 lets the release check end first: its Godot processes write into the
        # copy the next run deletes.
        if release_check is not None:
            release_check.wait()
        print(f"Phase 10A verification failed: {error}", file=sys.stderr)
        return 1
    finally:
        if tooling_tests is not None:
            tooling_tests.stop()


# Set for step 1's process: a tooling test that calls main() without standing in for step 1
# would otherwise start the tooling tests again inside themselves, without end.
INSIDE_TOOLING_TESTS = "ES_VERIFY_INSIDE_TOOLING_TESTS"


def _start_tooling_tests(python: str) -> _BackgroundStep:
    """Step 1, started beside the next steps (a function of its own for the tests to stand in)."""
    if os.environ.get(INSIDE_TOOLING_TESTS):
        raise RuntimeError("verify.py's main() ran inside its own tooling tests without standing in for step 1")
    os.environ[INSIDE_TOOLING_TESTS] = "1"
    try:
        return _BackgroundStep("Python tooling unit tests", [python, *TOOLING_TESTS], REPOSITORY / "build/verify-tooling-tests.log")
    finally:
        del os.environ[INSIDE_TOOLING_TESTS]


def _start_release_check(godot: Path, godot_env: dict[str, str], release_project: Path) -> _ReleaseCheck:
    return _ReleaseCheck(godot, godot_env, release_project)


if __name__ == "__main__":
    raise SystemExit(main())
