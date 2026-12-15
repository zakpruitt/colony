"""Acceptance tests for spec 110, R7 and R10, as spec 139 has them: the headless run's spending
fills each hero's whole tree in a fair stretch of play, never sooner than 25 minutes and within
325 game minutes (spec 222's curve, with spec 224's guardians); at 25 and at 50 minutes each
hero has reached no lower a level than the measured baseline below; it never leaves a point
waiting while a node is open, and names when.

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
# Every node within 325 game minutes: spec 222's XP curve slows the levels, and spec 224's
# guardians keep this run (which never travels) in Mossy Hollow, where the tree is full at 298 to
# 322 minutes (about 263 before them, 180 before the curve).
RUN_MINUTES = 325
FULL_BY = RUN_MINUTES * 60
NODES = 23
# The level every hero reached, per seed, at 25 and at 50 minutes, measured under spec 222's XP
# curve and spec 224's guardians (11 and 13 to 14 before the guardians, 13 to 14 and 18 to 19
# before the curve): each hero reaches no less there.
LEVEL_AT = {25: {1: 9, 2: 9, 3: 10}, 50: {1: 12, 2: 13, 3: 13}}


def _run(seed: int, minutes: int) -> dict:
    return run_sim(
        f"--seed={seed}",
        f"--minutes={minutes}",
        "--spend-talents",
        "--buy-upgrades",
        "--winding",
    )


class WholeTreeInFairTimeTest(unittest.TestCase):
    runs: dict[int, dict] = {}

    @classmethod
    def setUpClass(cls) -> None:
        with ThreadPoolExecutor(len(SEEDS)) as pool:
            cls.runs = dict(zip(SEEDS, pool.map(lambda seed: _run(seed, RUN_MINUTES), SEEDS)))

    def test_r7_whole_tree_in_fair_time(self) -> None:
        for seed, summary in self.runs.items():
            for hero in summary["heroes"]:
                where = f"seed {seed}, {hero['class']}"
                at = hero["full_at"]
                self.assertIsNotNone(at, f"{where}: not every node in {RUN_MINUTES} minutes")
                self.assertGreaterEqual(at, FULL_FROM, f"{where}: whole tree too soon, {at} s")
                self.assertLessEqual(at, FULL_BY, f"{where}: whole tree too late, {at} s")
                self.assertEqual(len(hero["talents"]), NODES, where)

    def test_r7_levels_at_25_and_50_minutes(self) -> None:
        jobs = [(seed, minutes) for seed in SEEDS for minutes in LEVEL_AT]
        with ThreadPoolExecutor(len(jobs)) as pool:
            runs = list(pool.map(lambda job: (job, _run(*job)), jobs))
        for (seed, minutes), summary in runs:
            for hero in summary["heroes"]:
                where = f"seed {seed}, {minutes} minutes, {hero['class']}"
                self.assertGreaterEqual(hero["level"], LEVEL_AT[minutes][seed], where)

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
