"""Acceptance test for spec 222, R7: with curves that have a knee, levels come slowly and together.

A player who buys, spends and follows the areas on winding stages, after 90 game minutes (an hour
of real time), has its four heroes under level 40 and within a level of one another.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest

from test_sim_command import run_sim

PLAYER = (
    "--seed=1",
    "--minutes=90",
    "--travel",
    "--buy-upgrades",
    "--spend-talents",
    "--winding",
)


class LevelsSlowDownTest(unittest.TestCase):
    def test_r7_levels_slow_down(self) -> None:
        summary = run_sim(*PLAYER)
        levels = [hero["level"] for hero in summary["heroes"]]
        self.assertEqual(len(levels), 4, "four heroes going down")
        self.assertLess(min(levels), 40, f"the lowest level after an hour: {levels}")
        self.assertLessEqual(max(levels) - min(levels), 1, f"the four stay together: {levels}")


if __name__ == "__main__":
    unittest.main()
