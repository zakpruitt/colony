"""Acceptance test for spec 170 (monster scripts own their walk), R3: the `harness` step fails
on a monster script that declares its own copy of a helper `MonsterMoves` holds.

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

BASE = (
    "class_name MonsterMoves\n"
    "extends RefCounted\n"
    "\n"
    "\n"
    "func rect(canvas: CanvasItem, at: Vector2, size: Vector2, colour: Color) -> void:\n"
    "\tpass\n"
    "\n"
    "\n"
    "static func on_body(form: Transform2D, pixel: Vector2, pivot: Vector2) -> Vector2:\n"
    "\treturn pixel\n"
    "\n"
    "\n"
    "func _rect(at: Vector2) -> void:\n"
    "\tpass\n"
)
# A script that calls the shared helpers: its own names only look like theirs.
CALLS_THE_BASE = (
    "class_name MireToadMoves\n"
    "extends MonsterMoves\n"
    "## Never declares _rect or _on_body.\n"
    "\n"
    "\n"
    "func draw(body: MonsterBody, canvas: CanvasItem) -> void:\n"
    "\trect(canvas, on_body(body.figure(), EYE, _pivot), BAR, body.light.hot)  # not func _rect(\n"
    "\t_rectangle(canvas)\n"
    "\n"
    "\n"
    "func _rectangle(canvas: CanvasItem) -> void:\n"
    "\tpass\n"
    "\n"
    "\n"
    "static func _on_body_of(form: Transform2D) -> Vector2:\n"
    "\treturn form.origin\n"
)
# A script that copies them again: _rect on line 5, _on_body on line 9.
KEEPS_ITS_OWN = (
    "class_name BogWispMoves\n"
    "extends MonsterMoves\n"
    "\n"
    "\n"
    "func _rect(canvas: CanvasItem, at: Vector2, size: Vector2, colour: Color) -> void:\n"
    "\tpass\n"
    "\n"
    "\n"
    "static func _on_body(form: Transform2D, pixel: Vector2i) -> Vector2:\n"
    "\treturn form * Vector2(pixel)\n"
)


class HelperRule(TempTree):
    def test_r3_a_monster_script_with_its_own_copy_fails(self) -> None:
        self.write("game/entities/monsters/monster_moves.gd", BASE)
        self.write("game/entities/monsters/mire_toad_moves.gd", CALLS_THE_BASE)
        # Only the monsters' folder is held to it.
        self.write("game/world/world.gd", KEEPS_ITS_OWN)
        self.assertEqual(dev.rule_problems(self.root), [], "the base holds them, others call it")

        self.write("game/entities/monsters/bog_wisp_moves.gd", KEEPS_ITS_OWN)
        problems = dev.rule_problems(self.root)
        self.assertEqual(len(problems), 2, problems)
        self.assertIn("game/entities/monsters/bog_wisp_moves.gd:5:", problems[0])
        self.assertIn("_rect", problems[0])
        self.assertIn("MonsterMoves.rect", problems[0], "it says what to call instead")
        self.assertIn("game/entities/monsters/bog_wisp_moves.gd:9:", problems[1])
        self.assertIn("_on_body", problems[1])
        self.assertIn("MonsterMoves.on_body", problems[1])
        with self.assertRaises(dev.StepFailed), contextlib.redirect_stdout(io.StringIO()):
            dev.step_harness(self.root)

    def test_r3_no_monster_script_in_the_game_has_a_copy(self) -> None:
        self.assertEqual([p for p in dev.rule_problems() if "shared helper" in p], [])


if __name__ == "__main__":
    unittest.main()
