"""Acceptance test for spec 175 (the class drawers share their helpers), R5.

The test builds a small git repository of made-up scripts in a temporary folder and runs the
harness step's rules on it, then runs them on the real tree.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import contextlib
import io
import sys
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import dev  # noqa: E402
from test_077_a_faster_check import TempTree  # noqa: E402

SHARED = (
    "class_name DrawerEffects\n"
    "extends RefCounted\n"
    "\n"
    "\n"
    "static func last_landing(effect: AbilityEffect, from: int) -> int:\n"
    "\treturn from\n"
)
# A look that calls the shared one, and has helpers whose names only begin like it.
CALLS_IT = (
    "class_name MadeUpLook\n"
    "extends RefCounted\n"
    "## Never declares last_landing: DrawerEffects does.\n"
    "\n"
    "\n"
    "static func last_landings(effect: AbilityEffect) -> int:\n"
    "\treturn DrawerEffects.last_landing(effect, 0)  # not func last_landing(\n"
)
# A look with its own copy again: last_landing on line 6.
COPIES_IT = (
    "class_name OtherLook\n"
    "extends RefCounted\n"
    "\n"
    "\n"
    "## The tick of the last landing.\n"
    "static func last_landing(effect: AbilityEffect, from: int) -> int:\n"
    "\treturn from\n"
)


class DrawerHelperRule(TempTree):
    def test_r5_a_second_last_landing_fails(self) -> None:
        self.write("game/effects/classes/drawer_effects.gd", SHARED)
        self.write("game/effects/classes/made_up_look.gd", CALLS_IT)
        # Only the drawers' folder is held to it.
        self.write("game/world/world.gd", COPIES_IT)
        self.assertEqual(dev.rule_problems(self.root), [], "one home, others call it")

        self.write("game/effects/classes/other_look.gd", COPIES_IT)
        problems = dev.rule_problems(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("game/effects/classes/other_look.gd:6:", problems[0])
        self.assertIn("last_landing", problems[0])
        self.assertIn("drawer_effects.gd", problems[0], "it says where the one is")
        with self.assertRaises(dev.StepFailed), contextlib.redirect_stdout(io.StringIO()):
            dev.step_harness(self.root)

    def test_r5_the_real_tree_has_one_of_each(self) -> None:
        problems = [p for p in dev.rule_problems() if "declares" in p and " again;" in p]
        self.assertEqual(problems, [])
        for name, home in dev.DRAWER_HELPERS.items():
            text = (dev.ROOT / home).read_text(encoding="utf-8")
            self.assertRegex(text, r"(?m)^(?:static\s+)?func\s+%s\(" % name, f"{home} has {name}")


if __name__ == "__main__":
    unittest.main()
