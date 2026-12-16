"""Acceptance test for spec 227, R7: an area's mastery grows as the party plays there.

The travelling player of spec 226 (buys, spends, follows the areas on winding stages, recruits)
after 600 game minutes on seed 1 has left Mossy Hollow with its mastery between ranks 2 and 12,
and the series' mastery column holds the four areas' ranks, never falling. A party told to farm
an area from the start (`--farm` with `--area`) stays there.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest

from test_sim_command import run_sim

AREAS = ["mossy_hollow", "claypits", "old_crypt", "ember_deep"]
PLAYER = (
    "--seed=1",
    "--minutes=600",
    "--travel",
    "--buy-upgrades",
    "--spend-talents",
    "--winding",
    "--recruit",
    "--series=90",
)
LOWEST = 2
HIGHEST = 12


class MasteryGrowsTest(unittest.TestCase):
    def test_r7_mastery_grows(self) -> None:
        summary = run_sim(*PLAYER)
        mastery = summary["mastery"]
        self.assertEqual(set(mastery), set(AREAS), "every area")
        mossy = mastery["mossy_hollow"]["rank"]
        self.assertGreaterEqual(mossy, LOWEST, f"Mossy Hollow mastered some: {mastery}")
        self.assertLessEqual(mossy, HIGHEST, f"but not near its last rank: {mastery}")
        rows = [row["mastery"] for row in summary["series"]]
        self.assertTrue(all(len(ranks) == len(AREAS) for ranks in rows), f"four ranks: {rows}")
        for before, after in zip(rows, rows[1:]):
            self.assertTrue(all(a >= b for a, b in zip(after, before)), f"never falls: {rows}")
        end = [mastery[area]["rank"] for area in AREAS]
        self.assertTrue(all(r <= e for r, e in zip(rows[-1], end)), f"to the end's: {end}")

    def test_r7_a_farm_stays(self) -> None:
        summary = run_sim(
            "--seed=1", "--minutes=120", "--area=mossy_hollow", "--farm=mossy_hollow", "--travel"
        )
        self.assertEqual(summary["farm"]["area"], "mossy_hollow")
        self.assertEqual(summary["farm"]["from_hours"], 0.0, "farming from the start")
        self.assertEqual(summary["area"], "mossy_hollow", "it stays in Mossy Hollow")
        self.assertEqual(summary["stage"], 1, "at its safe stage when it began")
        self.assertGreater(summary["mastery"]["mossy_hollow"]["kills"], 0, "and kills there")


if __name__ == "__main__":
    unittest.main()
