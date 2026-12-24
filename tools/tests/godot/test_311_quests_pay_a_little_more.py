"""Acceptance test for spec 311, R5: with quests of three sizes they pay a little more and the game
is as long as it was.

A player who buys, spends and follows the areas on winding stages, over seeds 1 to 3: what quests
paid in the whole run and the hour of every milestone, against the code before quests had sizes.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest
from concurrent.futures import ThreadPoolExecutor

from test_sim_command import run_sim

PLAYER = ("--minutes=1200", "--winding", "--travel", "--buy-upgrades", "--spend-talents")
SEEDS = (1, 2, 3)
# What quests paid in the whole run before they had sizes, on seeds 1, 2 and 3: the gold, and the
# XP each hero was given.
PAID_BEFORE = {"gold": (65401, 94204, 75331), "xp": (38749, 58029, 43829)}
# The real hours of each milestone before, on seeds 1, 2 and 3. The Deep Maw falls inside the run
# on seeds 2 and 3 alone, so it has no mean.
BEFORE = {
    "guardian_beaten.mossy_hollow": (0.36, 0.39, 0.37),
    "guardian_beaten.claypits": (2.28, 2.04, 1.85),
    "guardian_beaten.old_crypt": (7.12, 5.06, 5.73),
    "area_opened.claypits": (0.36, 0.39, 0.37),
    "area_opened.old_crypt": (2.28, 2.04, 1.85),
    "area_opened.ember_deep": (7.12, 5.06, 5.73),
    "level.10": (0.38, 0.41, 0.39),
    "level.24": (3.19, 2.64, 2.66),
    "tree_full": (3.19, 2.64, 2.66),
    "upgrade_maxed.field_medicine": (1.24, 1.15, 1.08),
    "upgrade_maxed.quick_march": (1.34, 1.24, 1.16),
}
# How much more quests pay, all seeds together, and how far a milestone's mean may move.
# Sizes alone gave 1.20 times the gold and 1.16 times the XP, and the most was 1.30. Spec 312's ranks
# pay up to 1.6 times that, growing over the run: with them it is 1.80 and 1.71.
LEAST_MORE = 1.15
MOST_MORE = 1.81
MEAN_BAND = 0.05


def flat(milestones: dict) -> dict:
    """Each milestone the run reached after its start, a part's name after its milestone's."""
    found = {}
    for name, hours in milestones.items():
        parts = hours if isinstance(hours, dict) else {"": hours}
        for part, hour in parts.items():
            if hour:
                found[f"{name}.{part}" if part else name] = hour
    return found


class QuestsPayALittleMoreTest(unittest.TestCase):
    runs: list[dict]

    @classmethod
    def setUpClass(cls) -> None:
        with ThreadPoolExecutor(len(SEEDS)) as pool:
            cls.runs = list(pool.map(lambda seed: run_sim(f"--seed={seed}", *PLAYER), SEEDS))

    def test_r5_quests_pay_a_little_more(self) -> None:
        for what, before in PAID_BEFORE.items():
            now = [run["quests"][what] for run in self.runs]
            more = sum(now) / sum(before)
            self.assertGreaterEqual(more, LEAST_MORE, f"{what}: {before} to {now}")
            self.assertLessEqual(more, MOST_MORE, f"{what}: {before} to {now}")

    def test_r5_every_milestone_comes_when_it_did(self) -> None:
        told = [flat(run["milestones"]) for run in self.runs]
        reached = set(told[0]) & set(told[1]) & set(told[2])
        # Since spec 312 the Deep Maw falls inside the run on every seed.
        reached.discard("guardian_beaten.ember_deep")
        self.assertEqual(reached, set(BEFORE), "the milestones reached on every seed")
        for name, before in BEFORE.items():
            now = [milestones[name] for milestones in told]
            moved = abs(sum(now) / sum(before) - 1)
            self.assertLessEqual(moved, MEAN_BAND, f"{name} on the mean: {before} to {now}")


if __name__ == "__main__":
    unittest.main()
