"""Acceptance test for spec 181 (clean-up after the UI round), R4.

The harness rule that keeps one copy of each drawer helper names the three helpers this spec
moved: a made-up second copy of each, under the drawers' folder, fails it; a helper whose name
only begins like one passes.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import dev  # noqa: E402
from test_077_a_faster_check import TempTree  # noqa: E402

FOLDER = "game/effects/classes/"
MOVED = {
    "blinked": ("drawer_math.gd", "static func blinked(age: float) -> bool:\n\treturn true\n"),
    "floor_wave": (
        "drawer_effects.gd",
        "static func floor_wave(x: float) -> void:\n\tpass\n",
    ),
    "_run": ("class_drawer.gd", "func _run(across: bool) -> void:\n\tpass\n"),
}
HEAD = "extends RefCounted\n\n\n"
# A look whose own helper only begins like a moved one.
LOOK_OWN = HEAD + "func _run_out(y: int) -> void:\n\tpass\n"


class MovedDrawerHelpers(TempTree):
    def test_r4_the_moved_helpers_are_named(self) -> None:
        for name, (home, _body) in MOVED.items():
            self.assertEqual(dev.DRAWER_HELPERS.get(name), FOLDER + home, name)

    def test_r4_a_second_copy_of_each_fails(self) -> None:
        for name, (home, body) in MOVED.items():
            self.write(FOLDER + home, HEAD + body)
        self.write(FOLDER + "made_up_look.gd", LOOK_OWN)
        self.assertEqual(dev.rule_problems(self.root), [], "one home each")
        for name, (_home, body) in MOVED.items():
            self.write(FOLDER + "copy_look.gd", HEAD + body)
            problems = dev.rule_problems(self.root)
            self.assertEqual(len(problems), 1, problems)
            self.assertIn(FOLDER + "copy_look.gd:4:", problems[0])
            self.assertIn(name, problems[0])


if __name__ == "__main__":
    unittest.main()
