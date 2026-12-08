"""Acceptance test for spec 188 (one look, and one drawer's worth of plumbing), R4 and R5.

The test builds a small git repository of made-up scripts in a temporary folder and runs the
harness step's rules and caps on it, then runs them on the real tree.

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

# The names a look asks its drawer for, each with one home under the drawers' folder.
ASKED = (
    "world",
    "rng",
    "floor_row",
    "find",
    "keep",
    "shape_of",
    "reached",
    "reached_at",
    "height_of",
    "middle_of",
    "head_of",
    "standing",
)
MEASURES = (
    "class_name DrawerFighters\n"
    "extends Node2D\n"
    "\n"
    "\n"
    "func height_of(id: int) -> float:\n"
    "\treturn float(id)\n"
)
# A drawer that calls it, with helpers whose names only begin like it.
CALLS_IT = (
    "class_name MadeUpDrawer\n"
    "extends DrawerFighters\n"
    "## Never declares height_of: DrawerFighters does.\n"
    "\n"
    "\n"
    "func height_of_two(id: int) -> float:\n"
    "\treturn height_of(id) * 2.0  # not func height_of(\n"
)
# A drawer with its own copy again: height_of on line 6.
COPIES_IT = (
    "class_name OtherDrawer\n"
    "extends DrawerFighters\n"
    "\n"
    "\n"
    "## The height of a fighter.\n"
    "func height_of(id: int) -> float:\n"
    "\treturn 24.0\n"
)


def functions(public: int, private: int = 0, static: int = 0) -> str:
    """A drawer's script with that many public, private and static functions."""
    text = "class_name MadeUpDrawer\nextends ClassDrawer\n"
    for kind, count in (("func f", public), ("func _f", private), ("static func s", static)):
        for i in range(count):
            text += f"\n\n{kind}{i}() -> void:\n\tpass\n"
    return text


class OneHomeForWhatALookAsks(TempTree):
    def test_r4_a_second_height_of_fails(self) -> None:
        self.write("game/effects/classes/drawer_fighters.gd", MEASURES)
        self.write("game/effects/classes/made_up_drawer.gd", CALLS_IT)
        # Only the drawers' folder is held to it.
        self.write("game/world/world.gd", COPIES_IT)
        self.assertEqual(dev.rule_problems(self.root), [], "one home, others call it")

        self.write("game/effects/classes/other_drawer.gd", COPIES_IT)
        problems = dev.rule_problems(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("game/effects/classes/other_drawer.gd:6:", problems[0])
        self.assertIn("height_of", problems[0])
        self.assertIn("drawer_fighters.gd", problems[0], "it says where the one is")
        with self.assertRaises(dev.StepFailed), contextlib.redirect_stdout(io.StringIO()):
            dev.step_harness(self.root)

    def test_r4_the_real_tree_has_one_of_each(self) -> None:
        problems = [p for p in dev.rule_problems() if "declares" in p and " again;" in p]
        self.assertEqual(problems, [])
        for name in ASKED:
            self.assertIn(name, dev.DRAWER_HELPERS, f"{name} has a home")
            home = dev.DRAWER_HELPERS[name]
            self.assertTrue(home.startswith(dev.DRAWERS_FOLDER), home)
            text = (dev.ROOT / home).read_text(encoding="utf-8")
            self.assertRegex(text, r"(?m)^func\s+%s\(" % name, f"{home} has {name}")


class RoomToAdd(TempTree):
    def test_r5_a_drawer_of_thirteen_public_methods_fails(self) -> None:
        self.write("game/effects/classes/made_up_drawer.gd", functions(13))
        problems = dev.cap_problems(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("game/effects/classes/made_up_drawer.gd", problems[0])
        self.assertIn("13 public methods", problems[0])
        self.assertIn("12", problems[0], "the cap is named")
        with self.assertRaises(dev.StepFailed), contextlib.redirect_stdout(io.StringIO()):
            dev.step_harness(self.root)

    def test_r5_at_the_caps_passes(self) -> None:
        # Private and static functions are not counted; a look beside a drawer is not held.
        self.write("game/effects/classes/made_up_drawer.gd", functions(12, private=9, static=3))
        self.write("game/effects/classes/made_up_look.gd", functions(16))
        # The base drawer has a row of its own, which the pattern's does not override.
        self.write("game/effects/classes/class_drawer.gd", functions(17))
        self.assertEqual(dev.cap_problems(self.root), [])
        self.write("game/effects/classes/class_drawer.gd", functions(18))
        problems = dev.cap_problems(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("18 public methods", problems[0])
        self.assertIn("17", problems[0], "the base's own cap is named")

    def test_r5_the_real_tree_has_room(self) -> None:
        self.assertEqual(dev.cap_problems(), [])
        near = [w for w in dev.cap_warnings() if w.startswith(dev.DRAWERS_FOLDER)]
        self.assertEqual(near, [], "no script of the drawers' folder is near a lint cap")
        base = (dev.ROOT / dev.DRAWERS_FOLDER / "class_drawer.gd").read_text(encoding="utf-8")
        self.assertLessEqual(dev.public_methods(base), 17)
        drawers = sorted((dev.ROOT / dev.DRAWERS_FOLDER).glob("*_drawer.gd"))
        self.assertGreaterEqual(len(drawers), 9, "the eight classes' and the base")
        for path in drawers:
            if path.name != "class_drawer.gd":
                count = dev.public_methods(path.read_text(encoding="utf-8"))
                self.assertLessEqual(count, 12, path.name)


if __name__ == "__main__":
    unittest.main()
