"""Acceptance test for spec 140, R4: the headless run's summary (`python tools/dev.py sim`) no
longer reports path ranks or "capstone_at"; what else it reports is unchanged.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest

from test_sim_command import run_sim

# The summary's keys with every option that adds one: --timeline, --winding.
SUMMARY_KEYS = {
    "seed",
    "minutes",
    "final_depth",
    "last_stable_depth",
    "target_depth",
    "deepest_depth",
    "battles_won",
    "battles_lost",
    "wipes",
    "gold",
    "heroes",
    "kills",
    "upgrades",
    "resources",
    "area",
    "stage",
    "areas",
    "open_areas",
    "slime_king_won",
    "wipes_before_slime_king",
    "timeline",
    "caches_opened",
    "milestones",
    "level_hours",
    "mastery",
    "state_hash",
    "champions",
    "guardians",
    "quests",
    "skill_ranks",
}
# Each hero's keys.
HERO_KEYS = {"class", "level", "xp", "talents", "full_at"}


class SimSummaryTest(unittest.TestCase):
    def test_r4_no_path_ranks(self) -> None:
        summary = run_sim(
            "--seed=1", "--minutes=2", "--timeline", "--winding", "--spend-talents", "--buy-upgrades"
        )
        self.assertEqual(set(summary), SUMMARY_KEYS, "the summary's keys")
        self.assertEqual(len(summary["heroes"]), 4, "four heroes")
        for hero in summary["heroes"]:
            self.assertNotIn("ranks", hero, "no path ranks")
            self.assertNotIn("capstone_at", hero, "no capstone")
            self.assertEqual(set(hero), HERO_KEYS, f"{hero['class']}'s keys")
            self.assertGreater(len(hero["talents"]), 0, f"{hero['class']} spent its points")


if __name__ == "__main__":
    unittest.main()
