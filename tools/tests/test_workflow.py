"""CI's jobs, the rows of .github/workflows/check.yml, run what `check` runs: all of it, once."""

from __future__ import annotations

import re
import unittest

import dev
from devkit import shell, steps, tool_tests

WORKFLOW = (shell.ROOT / ".github" / "workflows" / "check.yml").read_text(encoding="utf-8")
# The step each command shares out in shards.
SHARED = {"runs": "runs", "test": "tests"}


def rows() -> list[str]:
    """The commands of the jobs."""
    listed = re.search(r"^ +command:\n((?: +- .+\n)+)", WORKFLOW, re.MULTILINE)[1]
    return re.findall(r"^ +- (.+)$", listed, re.MULTILINE)


class TheJobs(unittest.TestCase):
    def test_they_run_every_step_once_and_every_shard(self) -> None:
        ran: list[str] = []
        shards: dict[str, list[tuple[int, int]]] = {}
        for row in rows():
            told = dev.build_parser().parse_args(row.split())
            if told.command == "check":
                ran += [name for name in told.only or steps.STEPS if name not in told.skip]
            else:
                self.assertIsNone(told.only, row)
                shards.setdefault(told.command, []).append(told.shard)
        for command, held in shards.items():
            ran.append(SHARED[command])
            count = held[0][1]
            self.assertEqual(sorted(held), [(i, count) for i in range(1, count + 1)], command)
        self.assertEqual(sorted(ran), sorted(steps.STEPS))

    def test_a_job_outlasts_the_runs_it_stops(self) -> None:
        minutes = int(re.search(r"^ +timeout-minutes: (\d+)$", WORKFLOW, re.MULTILINE)[1])
        self.assertGreater(minutes * 60, tool_tests.RUNS_SHARD_SECONDS, "it says what took so long")
