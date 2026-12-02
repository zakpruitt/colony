"""Acceptance tests for spec 161 (the old monster rig goes), R3: the `data` step fails on a
monster with no script of its own, naming it.

Each test builds a small tree of made-up monster resources and scripts in a temporary folder and
runs the step's function on it.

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


def monster(monster_id: str) -> str:
    return (
        '[gd_resource type="Resource" script_class="MonsterDef" format=3]\n'
        "\n"
        "[resource]\n"
        f'id = &"{monster_id}"\n'
        f'display_name = "{monster_id.title()}"\n'
    )


MOVES = "extends MonsterMoves\n"


class TestR3AMonsterMustHaveAScript(TempTree):
    def test_r3_a_monster_with_no_script_is_named(self) -> None:
        self.write("data/monsters/slime.tres", monster("slime"))
        self.write("game/entities/monsters/slime_moves.gd", MOVES)
        self.write("data/monsters/mire_toad.tres", monster("mire_toad"))
        problems = dev.unscripted_monsters(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("mire_toad", problems[0])
        self.assertIn("game/entities/monsters/mire_toad_moves.gd", problems[0])
        self.assertNotIn("slime", problems[0])

    def test_r3_the_id_is_read_from_the_resource(self) -> None:
        self.write("data/monsters/old_name.tres", monster("new_name"))
        self.write("game/entities/monsters/old_name_moves.gd", MOVES)
        problems = dev.unscripted_monsters(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("monster new_name has no script", problems[0])

    def test_r3_every_monster_in_the_game_has_a_script(self) -> None:
        self.assertEqual(dev.unscripted_monsters(), [])


if __name__ == "__main__":
    unittest.main()
