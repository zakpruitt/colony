"""Acceptance test for spec 180 (the old palette leaves the game), R8: the `harness` step fails
on any script under game/ that asks the master palette for a colour.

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

# A script that asks the UI's colours: the palette is named only in comments.
ASKS_THE_UI = (
    "class_name Thing\n"
    "extends Node2D\n"
    "## Never Palette.color(name).\n"
    "\n"
    "\n"
    "func _draw() -> void:\n"
    '\tdraw_rect(Rect2(), UiColours.colour(&"gold"))  # not Palette.color\n'
)
# One that asks the master palette on lines 6 and 7; line 8 names another class.
ASKS_THE_PALETTE = (
    "class_name Thing\n"
    "extends Node2D\n"
    "\n"
    "\n"
    "func _draw() -> void:\n"
    '\tdraw_rect(Rect2(), Palette.color(&"yellow"))\n'
    "\tvar all: PackedColorArray = Palette.all()\n"
    "\tvar mine: Color = MyPalette.color()\n"
)
# Scripts all over the game: the world, its effects, the UI's pieces, the HUD, a dev scene.
EVERYWHERE = (
    "game/main.gd",
    "game/effects/combat_effects.gd",
    "game/world/bolt.gd",
    "game/ui/ui_bar.gd",
    "game/ui/frame/purse.gd",
    "game/ui/windows/shop_window.gd",
    "game/hud/journal.gd",
    "game/art/gallery.gd",
    "game/somewhere/new/a_new_script.gd",
)
# The lists the one rule replaces.
REPLACED = ("UI_SHARED", "UI_FRAME", "UI_WINDOWS", "UI_FRAME_FOLDER", "UI_WINDOWS_FOLDER")


class NoPaletteRule(TempTree):
    def test_a_game_script_that_asks_the_palette_fails(self) -> None:
        for script in EVERYWHERE:
            self.write(script, ASKS_THE_UI)
        # The tools' Godot scripts and the simulation are not the game's.
        self.write("tools/godot/shot.gd", ASKS_THE_PALETTE)
        self.write("sim/thing.gd", ASKS_THE_PALETTE)
        self.assertEqual(dev.rule_problems(self.root), [], "the UI's colours, and others' code")

        for script in EVERYWHERE:
            self.write(script, ASKS_THE_PALETTE)
            problems = sorted(dev.rule_problems(self.root))
            self.assertEqual(len(problems), 2, problems)
            self.assertIn(f"{script}:6:", problems[0])
            self.assertIn(f"{script}:7:", problems[1])
            self.assertIn("asks the master palette", problems[0])
            self.assertIn("UiColours.colour", problems[0], "it says what to ask instead")
            self.write(script, ASKS_THE_UI)

    def test_one_rule_holds_the_whole_game(self) -> None:
        for gone in REPLACED:
            self.assertFalse(hasattr(dev, gone), f"{gone} is replaced by the one rule")
        self.assertEqual(dev.NO_PALETTE_FOLDER, "game/")

    def test_the_game_passes(self) -> None:
        problems = [p for p in dev.rule_problems() if "master palette" in p]
        self.assertEqual(problems, [])
        self.assertFalse((dev.ROOT / "game/art/palette.gd").exists(), "the script is deleted")
        self.assertTrue((dev.ROOT / "assets/style/palette.txt").is_file(), "the art's list stays")
