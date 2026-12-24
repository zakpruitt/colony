"""Acceptance test for spec 298, R5: guardians with a signature fall about when they did.

A player who buys, spends and follows the areas on winding stages, over seeds 1 to 3, each run
until the Deep Maw falls: the hour each guardian is beaten, and so each area opened, against the
hours of the code before guardians had abilities; the later milestones those runs reach, against
the same; and how much of what the heroes take in the guardian fights they win comes from the
signature and what it leaves. The three runs go side by side: one is about a minute and a half.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest
from concurrent.futures import ThreadPoolExecutor

from test_sim_command import run_sim

PLAYER = (
    "--minutes=1500",
    "--winding",
    "--travel",
    "--buy-upgrades",
    "--spend-talents",
    "--stop-beaten=ember_deep",
)
SEEDS = (1, 2, 3)
# The real hours at which each area's guardian fell before, on seeds 1, 2 and 3. Each opens the
# next area as it falls.
BEFORE = {
    "mossy_hollow": (0.38, 0.38, 0.35),
    "claypits": (2.36, 2.08, 1.93),
    "old_crypt": (6.63, 5.04, 6.01),
    "ember_deep": (13.13, 13.72, 13.06),
}
# The real hours of the other milestones these runs reach, on the same code and seeds.
LATER = {
    "tree_full": (3.39, 2.72, 2.78),
    "field_medicine": (1.12, 1.01, 1.10),
    "quick_march": (1.24, 1.12, 1.19),
}
OPENS = {"mossy_hollow": "claypits", "claypits": "old_crypt", "old_crypt": "ember_deep"}
GUARDIANS = ("slime_king", "clay_colossus", "bone_lord", "deep_maw")
# How far the mean of the seeds, and any one of them, may move.
MEAN_BAND = 0.08
SEED_BAND = 0.12
# How far the mean of the full tree may move: it comes 5.3% sooner, 1.5% of it by spec 312's
# practised skills, which work quicker and pay more.
LATER_BAND = 0.06
# And of an upgrade maxed: spec 310 gave each hero one skill, so the starting four open fewer caches
# and buy the first ranks later.
MAXED_BAND = 0.10
# The least share of the damage taken that is the signature's.
SHARE = 0.2


class GuardiansFallWhenTheyDidTest(unittest.TestCase):
    runs: list[dict]

    @classmethod
    def setUpClass(cls) -> None:
        with ThreadPoolExecutor(len(SEEDS)) as pool:
            cls.runs = list(pool.map(lambda seed: run_sim(f"--seed={seed}", *PLAYER), SEEDS))

    def test_r5_guardians_fall_when_they_did(self) -> None:
        for area, before in BEFORE.items():
            now = [run["milestones"]["guardian_beaten"][area] for run in self.runs]
            self.assertNotIn(None, now, f"{area}'s guardian falls on every seed: {now}")
            for seed, then, hour in zip(SEEDS, before, now):
                moved = hour / then - 1
                self.assertLessEqual(abs(moved), SEED_BAND, f"{area}, seed {seed}: {then} to {hour}")
            moved = sum(now) / sum(before) - 1
            self.assertLessEqual(abs(moved), MEAN_BAND, f"{area} on the mean: {before} to {now}")
            if area in OPENS:
                opened = [run["milestones"]["area_opened"][OPENS[area]] for run in self.runs]
                self.assertEqual(opened, now, f"{OPENS[area]} opens as {area}'s guardian falls")

    def test_r5_later_milestones_stay(self) -> None:
        for name, before in LATER.items():
            told = [run["milestones"] for run in self.runs]
            now = [m["tree_full"] if name == "tree_full" else m["upgrade_maxed"][name] for m in told]
            self.assertNotIn(None, now, f"{name} is reached on every seed: {now}")
            moved = sum(now) / sum(before) - 1
            band = LATER_BAND if name == "tree_full" else MAXED_BAND
            self.assertLessEqual(abs(moved), band, f"{name} on the mean: {before} to {now}")

    def test_r5_a_signature_is_worth_feeling(self) -> None:
        # Over the seeds together: each has one won fight with a guardian, and a short one can be
        # over before its signature lands.
        for guardian in GUARDIANS:
            fights = [run["guardians"][guardian] for run in self.runs]
            taken = sum(fight["taken"] for fight in fights)
            share = sum(fight["by_signature"] for fight in fights) / taken
            self.assertGreaterEqual(share, SHARE, f"{guardian}, seeds {SEEDS}: {fights}")


if __name__ == "__main__":
    unittest.main()
