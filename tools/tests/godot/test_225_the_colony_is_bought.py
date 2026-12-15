"""Acceptance test for spec 225, R7: the Colony's shelf is bought, and runs long.

A player who buys, spends and follows the areas on winding stages, after 600 game minutes (the
Old Crypt opens near 160 and Ember Deep near 500 on seed 1), has War Banner above rank 5 and Deep
Lore below rank 15.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest

from test_sim_command import run_sim

PLAYER = (
    "--seed=1",
    "--minutes=600",
    "--travel",
    "--buy-upgrades",
    "--spend-talents",
    "--winding",
)
BANNER_ABOVE = 5
LORE_BELOW = 15


class ColonyIsBoughtTest(unittest.TestCase):
    def test_r7_the_colony_is_bought(self) -> None:
        summary = run_sim(*PLAYER)
        ranks: dict[str, int] = summary["upgrades"]
        self.assertGreater(ranks["colony_banner"], BANNER_ABOVE, f"War Banner is bought: {ranks}")
        self.assertLess(ranks["deep_lore"], LORE_BELOW, f"Deep Lore runs long: {ranks}")
        self.assertIn("colony_maxed", summary["milestones"])
        self.assertIsNone(summary["milestones"]["colony_maxed"], "the Colony is far from done")


if __name__ == "__main__":
    unittest.main()
