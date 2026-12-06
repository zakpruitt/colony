"""Acceptance test for spec 178 (the frame of the screen in Deepglow): the `harness` step fails
on a script of the frame of the screen that asks the master palette for a colour.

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

# A piece of the frame that asks the UI's colours: the palette is named only in comments.
ASKS_THE_UI = (
    "class_name Purse\n"
    "extends FramePiece\n"
    "## Never Palette.color(name).\n"
    "\n"
    "\n"
    "func _draw() -> void:\n"
    '\tdraw_rect(Rect2(), UiColours.colour(&"gold"))  # not Palette.color\n'
)
# One that asks the master palette, on line 6.
ASKS_THE_PALETTE = (
    "class_name Purse\n"
    "extends FramePiece\n"
    "\n"
    "\n"
    "func _draw() -> void:\n"
    '\tdraw_rect(Rect2(), Palette.color(&"yellow"))\n'
)


class FramePaletteRule(TempTree):
    def test_a_piece_of_the_frame_that_asks_the_palette_fails(self) -> None:
        for script in dev.UI_FRAME:
            self.assertTrue((dev.ROOT / script).is_file(), f"{script} exists")
        self.assertTrue((dev.ROOT / dev.UI_FRAME_FOLDER).is_dir(), "the frame's folder exists")
        self.write("game/ui/frame/purse.gd", ASKS_THE_UI)
        self.write("game/hud/hud.gd", ASKS_THE_UI)
        # The world's effects are not the frame's.
        self.write("game/effects/combat_effects.gd", ASKS_THE_PALETTE)
        self.assertEqual(dev.rule_problems(self.root), [], "the UI's colours, and others' code")

        # Any script under the frame's folder, a new one too.
        self.write("game/ui/frame/purse.gd", ASKS_THE_PALETTE)
        self.write("game/ui/frame/a_new_piece.gd", ASKS_THE_PALETTE)
        problems = sorted(dev.rule_problems(self.root))
        self.assertEqual(len(problems), 2, problems)
        self.assertIn("game/ui/frame/a_new_piece.gd:6:", problems[0])
        self.assertIn("game/ui/frame/purse.gd:6:", problems[1])
        self.assertIn("the frame of the screen", problems[1])
        self.assertIn("UiColours.colour", problems[1], "it says what to ask instead")

        # And each listed script outside it.
        self.write("game/ui/frame/purse.gd", ASKS_THE_UI)
        self.write("game/ui/frame/a_new_piece.gd", ASKS_THE_UI)
        for script in ("game/hud/hud.gd", "game/ui/speech_bubble.gd", "game/hud/monster_thumb.gd"):
            self.write(script, ASKS_THE_PALETTE)
            problems = dev.rule_problems(self.root)
            self.assertEqual(len(problems), 1, problems)
            self.assertIn(f"{script}:6:", problems[0])
            self.write(script, ASKS_THE_UI)

    def test_the_games_frame_passes(self) -> None:
        problems = [p for p in dev.rule_problems() if "the frame of the screen" in p]
        self.assertEqual(problems, [])
