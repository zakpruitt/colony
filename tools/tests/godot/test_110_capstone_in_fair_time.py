"""Acceptance tests for spec 110, R7 and R10, as spec 139 has them: the headless run's spending
fills each hero's whole tree in a fair stretch of play, never sooner than the window the first
capstone was once held to and within three hours, never leaves a point waiting while a node is
open, and names when.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest
from concurrent.futures import ThreadPoolExecutor

from test_sim_command import run_sim

SEEDS = (1, 2, 3)
# The earliest a whole tree may be held, in game seconds: 25 minutes.
FULL_FROM = 1500
# Every node within three hours.
FULL_BY = 180 * 60
NODES = 23


def _run(seed: int, minutes: int) -> dict:
    return run_sim(
        f"--seed={seed}",
        f"--minutes={minutes}",
        "--spend-talents",
        "--buy-upgrades",
        "--winding",
    )


class CapstoneInFairTimeTest(unittest.TestCase):
    runs: dict[int, dict] = {}

    @classmethod
    def setUpClass(cls) -> None:
        with ThreadPoolExecutor(len(SEEDS)) as pool:
            cls.runs = dict(zip(SEEDS, pool.map(lambda seed: _run(seed, 180), SEEDS)))

    def test_r7_whole_tree_in_fair_time(self) -> None:
        for seed, summary in self.runs.items():
            for hero in summary["heroes"]:
                where = f"seed {seed}, {hero['class']}"
                at = hero["full_at"]
                self.assertIsNotNone(at, f"{where}: not every node in 180 minutes")
                self.assertGreaterEqual(at, FULL_FROM, f"{where}: whole tree too soon, {at} s")
                self.assertLessEqual(at, FULL_BY, f"{where}: whole tree too late, {at} s")
                self.assertEqual(len(hero["talents"]), NODES, where)

    def test_r10_spender_and_summary(self) -> None:
        for seed, summary in self.runs.items():
            for hero in summary["heroes"]:
                self.assertIsInstance(hero["full_at"], (int, float), f"seed {seed}, {hero['class']}")
        # Twenty minutes in, no point waits while a node is open.
        early = _run(1, 20)
        for hero in early["heroes"]:
            where = f"20 minutes, {hero['class']}"
            earned = min(hero["level"] - 1, NODES)
            # Points are spent before each step, so one earned on the last step is still unspent.
            self.assertIn(len(hero["talents"]), (earned, earned - 1), where)
            self.assertIsNone(hero["full_at"], where)
        bare = run_sim("--seed=1", "--minutes=2")
        for hero in bare["heroes"]:
            self.assertEqual(hero["talents"], [], "a run that takes no talents holds no node")
            self.assertIsNone(hero["full_at"])


if __name__ == "__main__":
    unittest.main()
