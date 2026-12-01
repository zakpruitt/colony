"""Acceptance test for spec 051, R11, as spec 139's R4 has it:
`python tools/dev.py sim --spend-talents` spends points, the class's later abilities first.

Run: python -m unittest discover tools/tests/godot   (the `tools` check step runs it too)
Needs Godot, found the way tools/dev.py finds it.
"""

from __future__ import annotations

import unittest

from test_sim_command import run_sim

# Each starter's three abilities after the first, in the order its class lists them.
LATER_ABILITIES = {
    "knight": ["skyfall", "ember_guard", "whirl_of_coals"],
    "rogue": ["fan_of_knives", "shadowstep", "red_thread"],
    "mage": ["comet_fall", "orbit_darts", "eventide_rift"],
    "cleric": ["mend", "consecrate", "sunburst"],
}
NODES = 23


class SimTalentsTest(unittest.TestCase):
    def test_r11_spend_talents(self) -> None:
        plain = run_sim("--seed=1", "--minutes=4")
        for hero in plain["heroes"]:
            self.assertEqual(hero["talents"], [], "without the option nothing is spent")
        self.assertIn("slime_king_won", plain)
        self.assertIn("wipes_before_slime_king", plain)

        spent = run_sim("--seed=1", "--minutes=4", "--spend-talents")
        for hero in spent["heroes"]:
            self.assertGreaterEqual(hero["level"], 2, "four minutes earn a talent point")
            earned = min(hero["level"] - 1, NODES)
            # Points are spent before each step, so one earned on the last step is still unspent.
            self.assertIn(len(hero["talents"]), (earned, earned - 1), hero)
            self.assertGreaterEqual(len(hero["talents"]), 1, hero)
            taken = hero["talents"][:3]
            later = LATER_ABILITIES[hero["class"]]
            self.assertEqual(taken, later[: len(taken)], "the abilities first")


if __name__ == "__main__":
    unittest.main()
