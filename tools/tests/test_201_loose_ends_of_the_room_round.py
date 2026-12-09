"""Acceptance test for spec 201 (loose ends of the room round), R1: the `harness` step fails on
a script under tests/ that ends a fight by setting a `.battle` to null, naming its file and line.

The test builds a small git repository of made-up scripts in a temporary folder and runs the
harness step's rules on it.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import contextlib
import io
import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import dev  # noqa: E402
from test_077_a_faster_check import TempTree  # noqa: E402

BASE = "class_name ColonyTest\nextends GutTest\n"
# A test that ends its fight through the helper; a battle set to null only in a comment, and a
# battle of its own that it lets go of under another name.
ENDS_IT_RIGHT = (
    "extends ColonyTest\n"
    "\n"
    "\n"
    "func test_a() -> void:\n"
    "\tend_fight(_sim)  # not _sim.expedition.battle = null\n"
    "\tvar battle_seen: Battle = null\n"
    "\tbattle_seen = null\n"
)
# One that drops the fight by hand on lines 5 and 7.
DROPS_IT = (
    "extends ColonyTest\n"
    "\n"
    "\n"
    "func test_a() -> void:\n"
    "\t_sim.expedition.battle = null\n"
    "\tvar run: Expedition = _sim.expedition\n"
    "\trun.battle=null\n"
)
# Wherever a test may stand: an acceptance test, a unit test, a fixture, a test base.
EVERYWHERE = (
    "tests/acceptance/test_900_made_up.gd",
    "tests/unit/test_made_up.gd",
    "tests/unit/made_up_test_base.gd",
    "tests/support/made_up_fixture.gd",
)


def fight_problems(root: Path) -> list[str]:
    return sorted(p for p in dev.rule_problems(root) if "ends a fight" in p)


class AFightEndsOneWay(TempTree):
    def test_a_test_that_drops_its_battle_fails(self) -> None:
        self.write("tests/colony_test.gd", BASE)
        for script in EVERYWHERE:
            self.write(script, ENDS_IT_RIGHT)
        # The simulation ends its own fights.
        self.write("sim/expedition/expedition.gd", DROPS_IT.replace("ColonyTest", "RefCounted"))
        self.assertEqual(fight_problems(self.root), [], "the helper, and the simulation's own")

        for script in EVERYWHERE:
            self.write(script, DROPS_IT)
            problems = fight_problems(self.root)
            self.assertEqual(len(problems), 2, problems)
            self.assertIn(f"{script}:5:", problems[0])
            self.assertIn(f"{script}:7:", problems[1])
            self.assertIn("ColonyTest.end_fight", problems[0], "it names what to call instead")
            self.write(script, ENDS_IT_RIGHT)

    def test_the_step_fails_on_it(self) -> None:
        self.write("tests/colony_test.gd", BASE)
        self.write(EVERYWHERE[0], DROPS_IT)
        self.commit("test: a made-up test")
        with self.assertRaises(dev.StepFailed), contextlib.redirect_stdout(io.StringIO()):
            dev.step_harness(self.root)
