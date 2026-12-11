"""Acceptance test for spec 198 (a kill's frame fits), R2: the `harness` step fails on a script
under game/ that connects to the world's `sim_event` itself, naming the file and line; a listener
connects to `World.listeners` instead.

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

# The world: it connects its listeners' home to its own signal.
THE_WORLD = (
    "class_name World\n"
    "extends Node2D\n"
    "\n"
    "signal sim_event(event: SimEvent)\n"
    "\n"
    "var listeners: WorldListeners = WorldListeners.new()\n"
    "\n"
    "\n"
    "func _init() -> void:\n"
    "\tsim_event.connect(listeners.tell)\n"
)
# A listener that says what it hears; the signal is named only in a comment.
HEARS_ITS_KINDS = (
    "extends Node\n"
    "## Not world.sim_event.connect(_on_sim_event): the world's listeners.\n"
    "\n"
    "\n"
    "func setup(world: World) -> void:\n"
    "\tworld.listeners.hear(_on_sim_event, [SimEvent.Kind.HIT])  # not sim_event.connect(\n"
    "\tworld.sim_event.emit(SimEvent.new())\n"
    "\n"
    "\n"
    "func _on_sim_event(_event: SimEvent) -> void:\n"
    "\tpass\n"
)
# One that connects to the signal itself, on line 6, by its name on line 7, through Signal() on
# line 8, and through the signal held on line 9.
CONNECTS_ITSELF = (
    "extends Node\n"
    "\n"
    "\n"
    "func setup(world: World) -> void:\n"
    "\tif not world.sim_event.is_connected(_on_sim_event):\n"
    "\t\tworld.sim_event.connect(_on_sim_event)\n"
    '\tworld.connect(&"sim_event", _on_sim_event)\n'
    '\tSignal(world, "sim_event").connect(_on_sim_event)\n'
    "\tvar held: Signal = world.sim_event\n"
    "\theld.connect(_on_sim_event)\n"
    "\n"
    "\n"
    "func _on_sim_event(_event: SimEvent) -> void:\n"
    "\tpass\n"
)
EVERYWHERE = (
    "game/effects/combat_effects.gd",
    "game/hud/journal.gd",
    "game/ui/windows/tally_window.gd",
    "game/world/camp_view.gd",
    "game/dev/showcase.gd",
)


class ListenersRule(TempTree):
    def test_r2_a_game_script_that_connects_to_sim_event_fails(self) -> None:
        self.write(dev.LISTENER_HOME, THE_WORLD)
        for script in EVERYWHERE:
            self.write(script, HEARS_ITS_KINDS)
        # Tests and tools may connect to the signal itself.
        self.write("tests/acceptance/test_one.gd", CONNECTS_ITSELF.replace("Node", "ColonyTest"))
        self.write("tests/colony_test.gd", "class_name ColonyTest\nextends GutTest\n")
        self.write("tools/godot/perf_meter.gd", CONNECTS_ITSELF)
        self.assertEqual(dev.rule_problems(self.root), [], "the home, its listeners, tests, tools")

        for script in EVERYWHERE:
            self.write(script, CONNECTS_ITSELF)
            problems = sorted(dev.rule_problems(self.root))
            self.assertEqual(len(problems), 4, problems)
            for index, line in enumerate((6, 7, 8, 9)):
                self.assertIn(f"{script}:{line}:", problems[index])
            self.assertIn("listeners.hear", problems[0], "it says what to do instead")
            with self.assertRaises(dev.StepFailed), contextlib.redirect_stdout(io.StringIO()):
                dev.step_harness(self.root)
            self.write(script, HEARS_ITS_KINDS)

    def test_r2_the_game_passes(self) -> None:
        problems = [p for p in dev.rule_problems() if "sim_event" in p]
        self.assertEqual(problems, [])
