"""The player who never leaves Mossy Hollow (`sim` with no --travel): how long a whole tree takes,
and how an area's mastery grows. Each run is played once."""

from __future__ import annotations

import unittest

from tests.runs.playing import AREAS, PLAYER, side_by_side, sim

SEEDS = (1, 2, 3)
SPAN = 25  # game minutes in a row of --series
# The run is longer than the latest a tree may be full, so one full late is told apart from never.
MINUTES = 600
# The earliest and the latest a whole tree may be held, in game seconds. It is at 281 to 287
# minutes on these seeds, and at 255 on seed 4, the soonest of the first six; with a kill counting
# no more on Mossy Hollow's deep stages than on its first ones it would be at 509 to 540. The Slime
# King stands on every fifth stage there, but 13% less health on him brings it only 2% sooner.
FULL_BETWEEN = (270 * 60, 350 * 60)
NODES = 23
# The least level of every hero at a game minute.
LEVEL_AT = {25: 8, 50: 10}
# The farmer stays at stage 1, where kills come fastest, and is at rank 12 after ten hours; the
# player who climbs is at 7 or 8. An area's last rank is far off for either.
FARMER = ("--seed=1", "--minutes=600", "--area=mossy_hollow", "--farm=mossy_hollow")
MASTERY_BETWEEN = (2, 16)


class AtHome(unittest.TestCase):
    runs: dict[int, dict]
    farmer: dict

    @classmethod
    def setUpClass(cls) -> None:
        jobs = [(f"--seed={seed}", f"--minutes={MINUTES}") for seed in SEEDS]
        play = lambda job: sim(*job, *PLAYER, f"--series={SPAN}")  # noqa: E731
        *climbing, cls.farmer = side_by_side(play, [*jobs, FARMER])
        cls.runs = dict(zip(SEEDS, climbing))

    def test_it_never_leaves(self) -> None:
        for seed, run in self.runs.items():
            self.assertIn("claypits", run["open_areas"], f"setup: seed {seed} could")
            self.assertEqual({row["area"] for row in run["series"]}, {"mossy_hollow"}, seed)

    def test_a_whole_tree_takes_a_fair_time(self) -> None:
        for seed, run in self.runs.items():
            for hero in run["heroes"]:
                where = f"seed {seed}, {hero['class']}"
                self.assertIsNotNone(hero["full_at"], f"{where}: not every node by the end")
                self.assertGreaterEqual(hero["full_at"], FULL_BETWEEN[0], f"{where}: too soon")
                self.assertLessEqual(hero["full_at"], FULL_BETWEEN[1], f"{where}: too late")
                self.assertEqual(len(hero["talents"]), NODES, where)

    def test_the_first_levels_come_quickly(self) -> None:
        for seed, run in self.runs.items():
            for minutes, level in LEVEL_AT.items():
                row = run["series"][minutes // SPAN - 1]
                self.assertEqual(row["game_minutes"], minutes, "setup: the row")
                self.assertGreaterEqual(row["level_lowest"], level, f"seed {seed}, {minutes} min")

    def test_mastery_grows_where_it_farms_and_nowhere_else(self) -> None:
        self.assertEqual(self.farmer["farm"]["from_hours"], 0.0)
        for run in (self.farmer, *self.runs.values()):
            ranks = [row["mastery"] for row in run["series"]]
            here = [rank[0] for rank in ranks]
            self.assertEqual(here, sorted(here), "it never falls")
            at_ten_hours = here[600 // SPAN - 1]
            self.assertGreaterEqual(at_ten_hours, MASTERY_BETWEEN[0])
            self.assertLessEqual(at_ten_hours, MASTERY_BETWEEN[1])
            self.assertLessEqual(here[-1], run["mastery"][AREAS[0]]["rank"])
            for area in AREAS[1:]:
                self.assertEqual(run["mastery"][area], {"rank": 0, "kills": 0}, area)
