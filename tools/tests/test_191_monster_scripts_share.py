"""Acceptance test for spec 191 (monster scripts share what they copy), R2 to R4: the `harness`
step fails on a monster script that declares a helper the monster scripts once copied, now that
each has one home, naming its file and line and the home to call.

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

# The names each moved group had in the scripts that copied it.
MOVED = (
    "_mock",
    "_work_out_ring",
    "_within",
    "_draw_halo",
    "_draw_smoke",
    "_draw_strand",
    "_draw_wave",
    "_draw_bead",
    "_row",
    "_wave_runs",
    "_luck",
    "_cot",
    "_length",
)

BASE = (
    "class_name MonsterMoves\n"
    "extends RefCounted\n"
    "\n"
    "\n"
    "static func mock(u: float, leads: float, lands: float) -> float:\n"
    "\treturn u\n"
    "\n"
    "\n"
    "func _wave_runs(canvas: CanvasItem, middle: float) -> void:\n"
    "\tpass\n"
)
# A script that calls the shared helpers, and keeps its own that differ under names of their own.
CALLS_THE_BASE = (
    "class_name MireToadMoves\n"
    "extends MonsterMoves\n"
    "## Never declares _mock or _draw_wave.\n"
    "\n"
    "\n"
    "func pose(body: MonsterBody) -> void:\n"
    "\tvar u: float = mock(body.u, LEAD, LANDS)  # not func _mock(\n"
    "\n"
    "\n"
    "func _draw_wave_back(canvas: CanvasItem) -> void:\n"
    "\tpass\n"
    "\n"
    "\n"
    "func _rows(canvas: CanvasItem) -> void:\n"
    "\tpass\n"
)
# A script that copies one again: _mock on line 5.
COPIES_MOCK = (
    "class_name BogWispMoves\n"
    "extends MonsterMoves\n"
    "\n"
    "\n"
    "func _mock(u: float) -> float:\n"
    "\treturn u\n"
)


class SharedHelperRule(TempTree):
    def test_r4_a_monster_script_that_declares_mock_fails(self) -> None:
        self.write("game/entities/monsters/monster_moves.gd", BASE)
        self.write("game/entities/monsters/mire_toad_moves.gd", CALLS_THE_BASE)
        # Only the monsters' folder is held to it.
        self.write("game/world/world.gd", COPIES_MOCK)
        self.assertEqual(dev.rule_problems(self.root), [], "the base holds them, others call it")

        self.write("game/entities/monsters/bog_wisp_moves.gd", COPIES_MOCK)
        problems = dev.rule_problems(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("game/entities/monsters/bog_wisp_moves.gd:5:", problems[0])
        self.assertIn("_mock", problems[0])
        self.assertIn("MonsterMoves.mock", problems[0], "it says what to call instead")
        with self.assertRaises(dev.StepFailed), contextlib.redirect_stdout(io.StringIO()):
            dev.step_harness(self.root)

    def test_r4_every_moved_name_fails_in_a_monster_script(self) -> None:
        self.write("game/entities/monsters/monster_moves.gd", BASE)
        lines = ["class_name BogWispMoves", "extends MonsterMoves"]
        for name in MOVED:
            lines += ["", "", f"static func {name}() -> void:", "\tpass"]
        self.write("game/entities/monsters/bog_wisp_moves.gd", "\n".join(lines) + "\n")
        problems = dev.rule_problems(self.root)
        self.assertEqual(len(problems), len(MOVED), problems)
        for name, problem in zip(MOVED, problems):
            self.assertIn(f" {name},", problem)
            self.assertIn(" call ", problem, "it names the home to call")

    def test_r2_r3_no_monster_script_in_the_game_declares_a_moved_name(self) -> None:
        self.assertEqual([p for p in dev.rule_problems() if "shared helper" in p], [])


if __name__ == "__main__":
    unittest.main()
