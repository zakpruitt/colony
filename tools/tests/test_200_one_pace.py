"""Acceptance tests for spec 200 (one pace), R1 and R2: the `harness` step fails on a script
under game/ that names a game speed, and on one that holds the pace's number, or a pace of its
own, anywhere but the pace's home.

The tests build a small git repository of made-up scripts in a temporary folder and run the
harness step's rules on it; the last ones run them on the game itself.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))
sys.path.insert(0, str(Path(__file__).resolve().parent))

import dev  # noqa: E402
from test_077_a_faster_check import TempTree  # noqa: E402

# The pace's home as the game has it, with a number of this test's own.
HOME = (
    "class_name GamePace\n"
    "extends RefCounted\n"
    "\n"
    "## Seconds of game time that pass in a second of real time.\n"
    "const RATE: float = 2.5\n"
)
# A script that plays along with the simulation by asking the home.
ASKS_THE_HOME = (
    "extends Node2D\n"
    "\n"
    "const BOB: float = 2.5\n"
    "const WALK_SPEED: float = 40.0\n"
    "\n"
    "\n"
    "func step(delta: float, world: Node) -> void:\n"
    "\tposition.x += WALK_SPEED * delta * GamePace.RATE\n"
    "\tposition.y = sin(position.x * 2.5)\n"
    "\tworld.speedy = true\n"
)
# One that reads the world's speed on lines 5, 8 and 9 and sets the game's on lines 6 and 7.
NAMES_A_SPEED = (
    "extends Node2D\n"
    "\n"
    "\n"
    "func step(delta: float, world: Node, main: Node) -> void:\n"
    "\tposition.x += delta * maxi(world.speed, 1)\n"
    "\tmain.set_speed(2)\n"
    "\tmain.cycle_speed()  # as World.speed was\n"
    "\tposition.y += delta * maxi(_world.speed, 1)\n"
    "\tposition.y += delta * self._world.speed\n"
    "\tposition.y += underworld.speed\n"
)
# One that works the pace out for itself on line 5, and one that keeps a pace of its own (line 3).
HOLDS_THE_NUMBER = (
    "extends Node2D\n"
    "\n"
    "\n"
    "func step(delta: float) -> void:\n"
    "\tposition.x += delta * 2.5\n"
)
A_PACE_OF_ITS_OWN = "extends Node2D\n\nconst GAME_PACE: float = 2.0\n"


class NoSpeedRule(TempTree):
    def test_r1_a_game_script_that_names_a_speed_fails(self) -> None:
        self.write(dev.PACE_HOME, HOME)
        self.write("game/world/thing.gd", ASKS_THE_HOME)
        # The simulation and the tests are not the game's.
        self.write("sim/thing.gd", NAMES_A_SPEED)
        self.write("tests/unit/test_thing.gd", NAMES_A_SPEED.replace("Node2D", "ColonyTest"))
        self.write("tests/colony_test.gd", "class_name ColonyTest\nextends GutTest\n")
        self.assertEqual(dev.rule_problems(self.root), [], "asking the home is the way")

        for script in ("game/world/thing.gd", "game/main.gd", "game/effects/classes/a_look.gd"):
            self.write(script, NAMES_A_SPEED)
            problems = sorted(dev.rule_problems(self.root))
            self.assertEqual(len(problems), 5, problems)
            for number, problem in zip((5, 6, 7, 8, 9), problems):
                self.assertIn(f"{script}:{number}:", problem)
                self.assertIn("speed", problem)
                self.assertIn("GamePace", problem, "it says what to ask instead")
            self.write(script, ASKS_THE_HOME)

    def test_r1_the_game_names_no_speed(self) -> None:
        problems = [p for p in dev.rule_problems() if "GamePace" in p]
        self.assertEqual(problems, [])


class ThePaceIsSaidOnce(TempTree):
    def test_r2_the_pace_is_said_once(self) -> None:
        self.write(dev.PACE_HOME, HOME)
        self.write("game/world/thing.gd", ASKS_THE_HOME)
        self.assertEqual(dev.rule_problems(self.root), [], "the number alone means no pace")

        self.write("game/world/thing.gd", HOLDS_THE_NUMBER)
        problems = dev.rule_problems(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("game/world/thing.gd:5:", problems[0])
        self.assertIn("2.5", problems[0])
        self.assertIn("GamePace", problems[0])

        self.write("game/world/thing.gd", A_PACE_OF_ITS_OWN)
        problems = dev.rule_problems(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("game/world/thing.gd:3:", problems[0])
        self.assertIn("GamePace", problems[0])

        # The home itself may say it, and a tool's script is not the game's.
        self.write("game/world/thing.gd", ASKS_THE_HOME)
        self.write("tools/godot/thing.gd", HOLDS_THE_NUMBER)
        self.assertEqual(dev.rule_problems(self.root), [])

    def test_r2_the_game_says_its_pace_once(self) -> None:
        home = (dev.ROOT / dev.PACE_HOME).read_text(encoding="utf-8")
        said = re.findall(r"^const RATE: float = ([\d.]+)$", home, re.MULTILINE)
        self.assertEqual(said, ["1.5"], "one number, in the pace's home")
        self.assertEqual(dev.pace_number(dev.ROOT), "1.5")
        problems = [p for p in dev.rule_problems() if "GamePace" in p]
        self.assertEqual(problems, [])
