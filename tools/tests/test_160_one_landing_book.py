"""Acceptance test for spec 160 (one landing book for the drawers), R6.

The test builds a small git repository of made-up scripts in a temporary folder and runs the
harness step's rules on it.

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

BOOK = (
    "class_name LandingBook\n"
    "extends RefCounted\n"
    "\n"
    "\n"
    "func settle(draw: Callable) -> void:\n"
    "\t_reach()\n"
    "\n"
    "\n"
    "func _reach() -> void:\n"
    "\tpass\n"
    "\n"
    "\n"
    "func _settle() -> void:\n"
    "\tpass\n"
)
# A drawer that holds the book: its own names only look like the book's.
HOLDS_THE_BOOK = (
    "class_name MadeUpDrawer\n"
    "extends ClassDrawer\n"
    "## Never declares _settle: its book does.\n"
    "\n"
    "var _reached_count: int = 0\n"
    "\n"
    "\n"
    "func _settled() -> void:\n"
    "\t_book.settle(_hand_on)  # not func _settle\n"
)
# A drawer that keeps its own landings again: _settle on line 6, _drop_landings on line 10.
KEEPS_ITS_OWN = (
    "class_name OtherDrawer\n"
    "extends ClassDrawer\n"
    "\n"
    "\n"
    "## Hands each landing on.\n"
    "func _settle() -> void:\n"
    "\t_drop_landings()\n"
    "\n"
    "\n"
    "func _drop_landings() -> void:\n"
    "\tpass\n"
)


class LandingRule(TempTree):
    def test_r6_a_drawer_with_its_own_settle_fails(self) -> None:
        self.write("game/effects/classes/landing_book.gd", BOOK)
        self.write("game/effects/classes/made_up_drawer.gd", HOLDS_THE_BOOK)
        # Only the drawers' folder is held to it.
        self.write("game/world/world.gd", KEEPS_ITS_OWN)
        self.assertEqual(dev.rule_problems(self.root), [], "the book keeps them, others ask it")

        self.write("game/effects/classes/other_drawer.gd", KEEPS_ITS_OWN)
        problems = dev.rule_problems(self.root)
        self.assertEqual(len(problems), 2, problems)
        self.assertIn("game/effects/classes/other_drawer.gd:6:", problems[0])
        self.assertIn("_settle", problems[0])
        self.assertIn("game/effects/classes/other_drawer.gd:10:", problems[1])
        self.assertIn("_drop_landings", problems[1])
        self.assertIn("LandingBook", problems[0], "it says what to do instead")
        with self.assertRaises(dev.StepFailed), contextlib.redirect_stdout(io.StringIO()):
            dev.step_harness(self.root)


if __name__ == "__main__":
    unittest.main()
