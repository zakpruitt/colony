"""Acceptance tests for spec 110, R7 and R10, as spec 139 has them: the headless run's spending
fills each hero's whole tree in a fair stretch of play, between 510 and 690 game minutes (spec
229's curve, with spec 224's guardians); at 25 and at 50 minutes each hero has reached no lower a
level than the measured baseline below; it never leaves a point waiting while a node is open, and
names when. The same runs never leave Mossy Hollow: spec 221's R2, a player without `--travel`.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest
from concurrent.futures import ThreadPoolExecutor

from test_sim_command import run_sim

SEEDS = (1, 2, 3)
# The earliest and the latest a whole tree may be held, in game seconds. Spec 229's XP curve slows
# the levels, and spec 224's guardians keep this run (which never travels) in Mossy Hollow, where
# the tree is full at 553 to 584 minutes, and at 596 to 652 on seeds 4 to 6.
FULL_FROM = 510 * 60
FULL_BY = 690 * 60
# The run is longer than the latest allowed, so a tree full late is told apart from one never full.
RUN_MINUTES = 720
SPAN = 25  # game minutes in a row of --series
NODES = 23
# The level every hero reached, per seed, at 25 and at 50 minutes, measured under spec 229's XP
# curve and spec 224's guardians (9 to 10 and 12 to 13 under spec 222's curve): each hero reaches
# no less there.
LEVEL_AT = {25: {1: 8, 2: 8, 3: 8}, 50: {1: 10, 2: 10, 3: 10}}


def _run(seed: int, minutes: int, *more: str) -> dict:
    return run_sim(
        f"--seed={seed}",
        f"--minutes={minutes}",
        "--spend-talents",
        "--buy-upgrades",
        "--winding",
        *more,
    )


class WholeTreeInFairTimeTest(unittest.TestCase):
    runs: dict[int, dict] = {}

    @classmethod
    def setUpClass(cls) -> None:
        with ThreadPoolExecutor(len(SEEDS)) as pool:
            runs = pool.map(lambda seed: _run(seed, RUN_MINUTES, f"--series={SPAN}"), SEEDS)
            cls.runs = dict(zip(SEEDS, runs))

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
        for seed, summary in self.runs.items():
            for minutes, levels in LEVEL_AT.items():
                where = f"seed {seed}, {minutes} minutes"
                row = summary["series"][minutes // SPAN - 1]
                self.assertEqual(row["game_minutes"], minutes, f"setup: the row, {where}")
                self.assertGreaterEqual(row["level_lowest"], levels[seed], where)

    def test_221_r2_without_travel_it_never_leaves(self) -> None:
        for seed, summary in self.runs.items():
            self.assertIn("claypits", summary["open_areas"], f"setup: seed {seed} could leave")
            areas = {row["area"] for row in summary["series"]}
            self.assertEqual(areas, {"mossy_hollow"}, f"seed {seed} stays")

    def test_r10_spender_and_summary(self) -> None:
        for seed, summary in self.runs.items():
            for hero in summary["heroes"]:
                self.assertIsInstance(hero["full_at"], (int, float), f"seed {seed}, {hero['class']}")
        # Twenty minutes in, no point waits while a node is open.
        early = _run(4, 20)
        for hero in early["heroes"]:
            where = f"20 minutes, {hero['class']}"
            earned = min(hero["level"] - 1, NODES)
            # Points are spent before each step, so one earned on the last step is still unspent.
            self.assertIn(len(hero["talents"]), (earned, earned - 1), where)
            self.assertIsNone(hero["full_at"], where)
        bare = run_sim("--seed=5", "--minutes=2")
        for hero in bare["heroes"]:
            self.assertEqual(hero["talents"], [], "a run that takes no talents holds no node")
            self.assertIsNone(hero["full_at"])


if __name__ == "__main__":
    unittest.main()
