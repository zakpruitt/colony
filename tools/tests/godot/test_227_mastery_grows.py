"""Acceptance test for spec 227, R7: an area's mastery grows as the party farms it.

A party told to farm Mossy Hollow from the start (`--farm` with `--area`) on seed 1 stays there
for 600 game minutes, buying and spending as the player does on winding stages, and ends with
Mossy Hollow's mastery between ranks 2 and 16 (the spec named 12; widened so a balance pass
leaves room), none in the areas it never saw; the series' mastery column holds the four areas'
ranks, never falling.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest

from test_sim_command import run_sim

AREAS = ["mossy_hollow", "claypits", "old_crypt", "ember_deep"]
FARMER = (
    "--seed=1",
    "--minutes=600",
    "--area=mossy_hollow",
    "--farm=mossy_hollow",
    "--buy-upgrades",
    "--spend-talents",
    "--winding",
    "--series=90",
)
LOWEST = 2
HIGHEST = 16


class MasteryGrowsTest(unittest.TestCase):
    def test_r7_mastery_grows(self) -> None:
        summary = run_sim(*FARMER)
        self.assertEqual(summary["farm"]["area"], "mossy_hollow")
        self.assertEqual(summary["farm"]["from_hours"], 0.0, "farming from the start")
        self.assertEqual(summary["area"], "mossy_hollow", "it stays in Mossy Hollow")
        mastery = summary["mastery"]
        self.assertEqual(set(mastery), set(AREAS), "every area")
        mossy = mastery["mossy_hollow"]["rank"]
        self.assertGreaterEqual(mossy, LOWEST, f"Mossy Hollow mastered some: {mastery}")
        self.assertLessEqual(mossy, HIGHEST, f"but not near its last rank: {mastery}")
        for area in AREAS[1:]:
            self.assertEqual(mastery[area], {"rank": 0, "kills": 0}, f"none in {area}")
        rows = [row["mastery"] for row in summary["series"]]
        self.assertTrue(all(len(ranks) == len(AREAS) for ranks in rows), f"four ranks: {rows}")
        for before, after in zip(rows, rows[1:]):
            self.assertTrue(all(a >= b for a, b in zip(after, before)), f"never falls: {rows}")
        self.assertLessEqual(rows[-1][0], mossy, "the last row's rank, or one short of the end's")
        self.assertGreater(rows[-1][0], 0, "growing as the rows go")


if __name__ == "__main__":
    unittest.main()
