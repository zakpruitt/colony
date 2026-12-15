"""Acceptance test for spec 224, R6: the guardians hold the way, so the areas take time.

A player who buys, spends and follows the areas on winding stages, after 180 game minutes (two
hours of real time), has beaten Mossy Hollow's guardian but has not yet opened Ember Deep.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest

from test_sim_command import run_sim

PLAYER = (
    "--seed=1",
    "--minutes=180",
    "--travel",
    "--buy-upgrades",
    "--spend-talents",
    "--winding",
)


class AreasTakeTimeTest(unittest.TestCase):
    def test_r6_areas_take_time(self) -> None:
        summary = run_sim(*PLAYER)
        self.assertNotIn("ember_deep", summary["open_areas"], "Ember Deep is still shut")
        beaten = summary["milestones"]["guardian_beaten"]
        self.assertIsNotNone(beaten["mossy_hollow"], f"the Slime King is beaten: {beaten}")


if __name__ == "__main__":
    unittest.main()
