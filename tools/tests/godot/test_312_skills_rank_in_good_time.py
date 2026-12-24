"""Acceptance test for spec 312, R6: skills rank in good time, and the game is about as long.

A player who buys, spends and follows the areas on winding stages, over seeds 1 to 3: the hour the
skill used most reaches ranks 2 and 5, and the hour of every milestone against the code before
skills had ranks. And the same with the camp works played: the kiln is built in its band.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest
from concurrent.futures import ThreadPoolExecutor

from test_sim_command import run_sim

PLAYER = ("--minutes=1200", "--winding", "--travel", "--buy-upgrades", "--spend-talents")
# Eighteen real hours of the works' player: the latest a kiln was built on these seeds is 16.
WORKS = ("--minutes=1620", *PLAYER[1:], "--recruit", "--rotate", "--gather", "--works")
SEEDS = (1, 2, 3)
# The skills of the starting four; nobody of theirs has Trapspotter.
HELD = ("lockpicker", "mender", "runereader", "strongarm")
RANK_2_BY = 40 / 60
RANK_5_BETWEEN = (8.0, 14.0)
KILN_BETWEEN = (7.0, 12.0)
# The real hours of each milestone before, on seeds 1, 2 and 3. The Deep Maw falls after the 1200
# minutes on some of them, so it has no mean here.
BEFORE = {
    "guardian_beaten.mossy_hollow": (0.36, 0.39, 0.37),
    "guardian_beaten.claypits": (2.52, 2.03, 1.86),
    "guardian_beaten.old_crypt": (7.13, 5.05, 5.74),
    "area_opened.claypits": (0.36, 0.39, 0.37),
    "area_opened.old_crypt": (2.52, 2.03, 1.86),
    "area_opened.ember_deep": (7.13, 5.05, 5.74),
    "level.10": (0.38, 0.41, 0.39),
    "level.24": (3.23, 2.64, 2.68),
    "tree_full": (3.23, 2.64, 2.68),
    "upgrade_maxed.field_medicine": (1.20, 1.17, 1.09),
    "upgrade_maxed.quick_march": (1.28, 1.25, 1.22),
}
MEAN_BAND = 0.06


def mean(hours: list[float]) -> float:
    return sum(hours) / len(hours)


class SkillsRankInGoodTimeTest(unittest.TestCase):
    runs: list[dict]
    works: list[dict]

    @classmethod
    def setUpClass(cls) -> None:
        with ThreadPoolExecutor(len(SEEDS)) as pool:
            cls.runs = list(pool.map(lambda seed: run_sim(f"--seed={seed}", *PLAYER), SEEDS))
            cls.works = list(pool.map(lambda seed: run_sim(f"--seed={seed}", *WORKS), SEEDS))

    def ranked(self, skill: str, rank: int) -> list[float]:
        """The hour [skill] reached [rank] on each seed, the end of the run and more for never."""
        hours = [run["skill_ranks"][skill][str(rank)] for run in self.runs]
        return [float("inf") if hour is None else hour for hour in hours]

    def test_r6_the_summary_tells_the_ranks(self) -> None:
        for run in self.runs:
            self.assertEqual(set(run["skill_ranks"]), {*HELD, "trapspotter"}, "every skill")
            for skill, ranks in run["skill_ranks"].items():
                self.assertEqual(list(ranks), ["2", "3", "4", "5"], skill)
                reached = [hour for hour in ranks.values() if hour is not None]
                self.assertEqual(reached, sorted(reached), f"{skill}'s, in order")
                self.assertEqual(bool(reached), skill in HELD, f"{skill} is used if it is held")

    def test_r6_the_skill_used_most_ranks_in_good_time(self) -> None:
        # Used most: the first to its last rank on the mean of the seeds.
        most = min(HELD, key=lambda skill: mean(self.ranked(skill, 5)))
        second = self.ranked(most, 2)
        self.assertLessEqual(mean(second), RANK_2_BY, f"{most}'s rank 2: {second}")
        last = self.ranked(most, 5)
        self.assertGreaterEqual(mean(last), RANK_5_BETWEEN[0], f"{most}'s rank 5: {last}")
        self.assertLessEqual(mean(last), RANK_5_BETWEEN[1], f"{most}'s rank 5: {last}")

    def test_r6_every_milestone_comes_when_it_did(self) -> None:
        for name, before in BEFORE.items():
            key, _, part = name.partition(".")
            told = [run["milestones"][key] for run in self.runs]
            now = [hours[part] if part else hours for hours in told]
            self.assertNotIn(None, now, f"{name} is reached on every seed")
            moved = abs(sum(now) / sum(before) - 1)
            self.assertLessEqual(moved, MEAN_BAND, f"{name} on the mean: {before} to {now}")

    def test_r6_the_kiln_is_built_in_its_band(self) -> None:
        built = [run["kiln_levels"][0] for run in self.works]
        self.assertNotIn(None, built, "a kiln on every seed")
        self.assertGreaterEqual(mean(built), KILN_BETWEEN[0], f"the kiln: {built}")
        self.assertLessEqual(mean(built), KILN_BETWEEN[1], f"the kiln: {built}")


if __name__ == "__main__":
    unittest.main()
