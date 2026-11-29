#!/usr/bin/env python3
"""Refreshes tools/ci/suite_seconds.json from a CI run's shard logs.

verify.py splits the gameplay suites into CI shards by these times and starts the slowest
first; when they drift (a suite grew, the shards end minutes apart), refresh them from a green
run of the current suites:

    python tools/ci/refresh_suite_seconds.py --run <run id> [--note "<what the run was>"]

Reads each `Godot Verify (suites K/N)` job's log through the GitHub CLI (`gh`) and takes the
`[n/N] PASS <suite>  <k> assertions, <s> s` lines. A suite the run did not pass keeps its old
time; a suite that no longer exists is dropped.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path


REPOSITORY = Path(__file__).resolve().parents[2]
SUITE_TIMES = REPOSITORY / "tools/ci/suite_seconds.json"
SHARD_JOB = re.compile(r"^Godot Verify \(suites \d+/\d+\)$")
PASS_LINE = re.compile(r"\[\d+/\d+\] PASS (res://\S+_test\.gd)\s+\d+ assertions, ([\d.]+) s")


def passed_seconds(log: str) -> dict[str, float]:
    """Each suite a shard log passed, with its seconds."""
    return {match.group(1): float(match.group(2)) for match in PASS_LINE.finditer(log)}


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
    parser.add_argument("--run", required=True, help="the CI run's id (gh run list --workflow ci.yml)")
    parser.add_argument("--note", default="", help="what the run was, for the file's source line (PR, date)")
    args = parser.parse_args(argv)

    sys.path.insert(0, str(REPOSITORY / "tools/ci"))
    from verify import discover_suites  # noqa: E402

    jobs = json.loads(_gh("run", "view", args.run, "--json", "jobs"))["jobs"]
    shards = [job for job in jobs if SHARD_JOB.match(job["name"])]
    if not shards:
        print(f"run {args.run} has no suite shard jobs", file=sys.stderr)
        return 1
    measured: dict[str, float] = {}
    for job in shards:
        # `gh api .../jobs/<id>/logs` refuses these logs (escape sequences); `run view --log` does not.
        measured.update(passed_seconds(_gh("run", "view", args.run, "--log", "--job", str(job["databaseId"]))))
    existing = discover_suites(REPOSITORY / "game")
    old = json.loads(SUITE_TIMES.read_text(encoding="utf-8"))
    note = f" ({args.note})" if args.note else ""
    source = (
        f"The [n/N] PASS lines in the shard logs of CI run {args.run}{note}, ubuntu-24.04, one suite per "
        "CPU, --fixed-fps 60 (tools/ci/refresh_suite_seconds.py)"
    )
    data = refreshed(old, measured, existing, source)
    SUITE_TIMES.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
    missing = [suite for suite in existing if suite not in measured]
    total = sum(data["suites"].values())
    print(
        f"{len(measured)} suites measured over {len(shards)} shards, {total / 60:.0f} suite-minutes; "
        f"{len(missing)} kept their old time" + (": " + ", ".join(missing[:10]) if missing else "")
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
