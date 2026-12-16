"""Acceptance test for spec 226, R8: the bench grows behind the four.

A player who buys, spends, follows the areas on winding stages and recruits each waiting class as
it can, after 900 game minutes on seed 1, has a benched hero above level 10 and below the lowest
hero going down: the Drill Yard teaches the bench, never past the four.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest

from test_sim_command import run_sim

PLAYER = (
    "--seed=1",
    "--minutes=900",
    "--travel",
    "--buy-upgrades",
    "--spend-talents",
    "--winding",
    "--recruit",
)
BENCH_ABOVE = 10


class BenchGrowsTest(unittest.TestCase):
    def test_r8_the_bench_grows_behind_the_four(self) -> None:
        summary = run_sim(*PLAYER)
        bench: list[dict] = summary["bench"]
        self.assertTrue(bench, f"someone is benched: {summary['heroes']}")
        lowest = min(hero["level"] for hero in summary["heroes"])
        highest_benched = max(hero["level"] for hero in bench)
        self.assertGreater(highest_benched, BENCH_ABOVE, f"the bench has grown: {bench}")
        self.assertLess(highest_benched, lowest, f"below the four (lowest {lowest}): {bench}")
        self.assertGreater(summary["upgrades"]["drill_yard"], 0, "the Drill Yard was bought")


if __name__ == "__main__":
    unittest.main()
