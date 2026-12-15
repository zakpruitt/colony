"""Acceptance test for spec 231 (colourways), R2: under game/ only HeroLooks and the UI's colours
ask Deepglow for a class's colours (`Deepglow.of_class`), so whatever draws a hero asks HeroLooks
and a colourway reaches all of it; the `harness` step fails on any other script that asks.

The test builds a small git repository of made-up scripts in a temporary folder and runs the
harness step's rules on it.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import dev  # noqa: E402
from test_077_a_faster_check import TempTree  # noqa: E402

# A script that asks HeroLooks, and names Deepglow.of_class in a comment alone.
PLAIN = (
    "class_name Thing\n"
    "extends Node2D\n"
    "## Never asks Deepglow.of_class for a hero.\n"
    "\n"
    "\n"
    "func colour(looks: HeroLooks, class_id: StringName) -> Color:\n"
    "\treturn looks.tone_of(class_id).colour  # not Deepglow.of_class(class_id)\n"
)
# One that asks Deepglow for a class's colours on lines 6 and 7.
ASKS = (
    "class_name Thing\n"
    "extends Node2D\n"
    "\n"
    "\n"
    "func colour(class_id: StringName) -> Color:\n"
    "\tvar tone: DeepglowTone = Deepglow.of_class(class_id)\n"
    "\treturn Deepglow.of_class(&\"knight\").hot if tone == null else tone.colour\n"
)
# Scripts under game/ that draw a hero, or anything else.
DRAWERS = (
    "game/entities/character_sprite.gd",
    "game/entities/hero_cloth.gd",
    "game/effects/hit_colours.gd",
    "game/effects/classes/drawer_canvas.gd",
    "game/ui/hero_portrait.gd",
    "game/world/a_new_view.gd",
)
# Where a class's own colours are asked for as they should be, and scripts outside game/.
ELSEWHERE = (
    "game/art/hero_looks.gd",
    "game/ui/ui_colours.gd",
    "tools/godot/a_tool.gd",
    "tests/unit/a_test.gd",
)


class OneAnswerForAHerosColour(TempTree):
    def test_a_script_that_asks_deepglow_for_a_class_fails(self) -> None:
        for script in DRAWERS:
            self.write(script, PLAIN)
        for script in ELSEWHERE:
            self.write(script, ASKS)
        found = [p for p in dev.rule_problems(self.root) if "a class's colours" in p]
        self.assertEqual(found, [], "HeroLooks, the UI's colours, and scripts outside game/")

        for script in DRAWERS:
            self.write(script, ASKS)
            problems = sorted(p for p in dev.rule_problems(self.root) if "a class's colours" in p)
            self.assertEqual(len(problems), 2, problems)
            for problem, line in zip(problems, (6, 7)):
                self.assertIn(f"{script}:{line}:", problem)
                self.assertIn("HeroLooks.tone_of", problem)
            self.write(script, PLAIN)

    def test_the_askers(self) -> None:
        self.assertEqual(
            dev.CLASS_COLOUR_ASKERS, ("game/art/hero_looks.gd", "game/ui/ui_colours.gd")
        )

    def test_the_game_passes(self) -> None:
        problems = [p for p in dev.rule_problems() if "a class's colours" in p]
        self.assertEqual(problems, [])


if __name__ == "__main__":
    import unittest

    unittest.main()
