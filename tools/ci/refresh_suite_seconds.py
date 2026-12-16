#!/usr/bin/env python3
"""Refreshes tools/ci/suite_seconds.json from CI shard logs.

verify.py splits the gameplay suites into CI shards by these times and starts the slowest
first. When shards finish minutes apart, refresh from recent green runs of the current suites:

    python tools/ci/refresh_suite_seconds.py --run <id> [<id> ...] [--note "<what the runs were>"]

Takes each suite's median PASS time across runs so one slow runner has less influence.
A suite missing from all runs keeps its old time. A deleted suite is dropped.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path
from statistics import median


REPOSITORY = Path(__file__).resolve().parents[2]
SUITE_TIMES = REPOSITORY / "tools/ci/suite_seconds.json"
SHARD_JOB = re.compile(r"^Godot Verify \(suites \d+/\d+\)$")
PASS_LINE = re.compile(r"\[\d+/\d+\] PASS (res://\S+_test\.gd)\s+\d+ assertions, ([\d.]+) s")


def passed_seconds(log: str) -> dict[str, float]:
    """Each suite a shard log passed, with its seconds."""
    return {match.group(1): float(match.group(2)) for match in PASS_LINE.finditer(log)}


def measured_seconds(run_ids: list[str]) -> dict[str, float]:
    """Read each run once. The first tab-separated field of gh run view --log is the job name."""
    samples: dict[str, list[float]] = {}
    for run_id in run_ids:
        log = _gh("run", "view", run_id, "--log")
        lines = (line for line in log.splitlines() if SHARD_JOB.fullmatch(line.partition("\t")[0]))
        times = passed_seconds("\n".join(lines))
        if not times:
            raise RuntimeError(f"run {run_id} has no passed gameplay suites in shard logs")
        for suite, seconds in times.items():
            samples.setdefault(suite, []).append(seconds)
    return {suite: median(seconds) for suite, seconds in samples.items()}


def refreshed(old: dict, measured: dict[str, float], existing: list[str], source: str) -> dict:
    """The new file: measured times over the old ones, for the suites that exist."""
    suites = dict(old.get("suites", {}))
    suites.update(measured)
    kept = {suite: round(seconds, 1) for suite, seconds in sorted(suites.items()) if suite in existing}
    return {"source": source, "default_seconds": old.get("default_seconds", 60), "suites": kept}


def _gh(*arguments: str) -> str:
    result = subprocess.run(["gh", *arguments], cwd=REPOSITORY, capture_output=True, check=False)
    if result.returncode != 0:
        raise RuntimeError(f"gh {' '.join(arguments)} failed: {result.stderr.decode('utf-8', 'replace').strip()}")
    return result.stdout.decode("utf-8", "replace")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--run", required=True, nargs="+", help="green CI run IDs (gh run list --workflow ci.yml)")
    parser.add_argument("--note", default="", help="what the run was, for the file's source line (PR, date)")
    args = parser.parse_args(argv)

    sys.path.insert(0, str(REPOSITORY / "tools/ci"))
    from verify import discover_suites  # noqa: E402

    try:
        measured = measured_seconds(args.run)
    except RuntimeError as error:
        print(error, file=sys.stderr)
        return 1
    existing = discover_suites(REPOSITORY / "game")
    old = json.loads(SUITE_TIMES.read_text(encoding="utf-8"))
    note = f" ({args.note})" if args.note else ""
    runs = "CI run " if len(args.run) == 1 else "median across CI runs "
    source = (
        f"Shard PASS times, {runs}{', '.join(args.run)}{note}, ubuntu-24.04, one suite per "
        "CPU, --fixed-fps 60 (tools/ci/refresh_suite_seconds.py)"
    )
    data = refreshed(old, measured, existing, source)
    SUITE_TIMES.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
    missing = [suite for suite in existing if suite not in measured]
    total = sum(data["suites"].values())
    print(
        f"{len(measured)} suites measured over {len(args.run)} run(s), {total / 60:.0f} suite-minutes; "
        f"{len(missing)} kept their old time" + (": " + ", ".join(missing[:10]) if missing else "")
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
