"""Acceptance test for spec 230 (a wardrobe in the simulation), R5: the `harness` step fails on
any script under sim/combat/ or sim/expedition/ that reads the wardrobe or a cosmetic, so what a
hero wears never reaches a fight or the expedition.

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

# A rule that reads only the fight: the wardrobe is named in comments alone.
PLAIN = (
    "class_name Thing\n"
    "extends RefCounted\n"
    "## Never asks the wardrobe what a hero wears.\n"
    "\n"
    "\n"
    "func damage(hero: Hero) -> int:\n"
    "\treturn hero.damage()  # whatever its cosmetic\n"
)
# One that reads the wardrobe on lines 6, 7, 8 and 9, each in another way.
READS_IT = (
    "class_name Thing\n"
    "extends RefCounted\n"
    "\n"
    "\n"
    "func damage(sim: Simulation, hero: Hero) -> int:\n"
    "\tvar worn: StringName = sim.wardrobe.worn(hero.class_id, CosmeticDef.Kind.COLOURWAY)\n"
    "\tvar kept: Wardrobe = _my_wardrobe\n"
    "\tvar price: int = Content.cosmetic(worn).price\n"
    "\tvar ids: Array[StringName] = Content.cosmetic_ids()\n"
    "\treturn hero.damage()\n"
)
# Scripts all over the rules of a fight and of the expedition.
RULES = (
    "sim/combat/battle.gd",
    "sim/combat/battle_aim.gd",
    "sim/combat/a_new_rule.gd",
    "sim/expedition/expedition.gd",
    "sim/expedition/pending_orders.gd",
    "sim/expedition/deeper/a_new_rule.gd",
)
# Where the wardrobe is read as it should be: its own scripts, the save, the view.
ELSEWHERE = (
    "sim/simulation.gd",
    "sim/party/wardrobe.gd",
    "sim/wardrobe_save.gd",
    "sim/defs/cosmetic_def.gd",
    "game/ui/windows/a_wardrobe_window.gd",
)


class NoPowerInTheWardrobe(TempTree):
    def test_a_rule_that_reads_the_wardrobe_fails(self) -> None:
        for script in RULES:
            self.write(script, PLAIN)
        for script in ELSEWHERE:
            self.write(script, READS_IT)
        self.assertEqual(dev.rule_problems(self.root), [], "the rules, and the wardrobe's own")

        for script in RULES:
            self.write(script, READS_IT)
            problems = sorted(dev.rule_problems(self.root))
            self.assertEqual(len(problems), 4, problems)
            for problem, line in zip(problems, (6, 7, 8, 9)):
                self.assertIn(f"{script}:{line}:", problem)
                self.assertIn("reads the wardrobe", problem)
            self.write(script, PLAIN)

    def test_the_folders(self) -> None:
        self.assertEqual(dev.NO_WARDROBE_FOLDERS, ("sim/combat/", "sim/expedition/"))

    def test_the_game_passes(self) -> None:
        problems = [p for p in dev.rule_problems() if "reads the wardrobe" in p]
        self.assertEqual(problems, [])


if __name__ == "__main__":
    import unittest

    unittest.main()
