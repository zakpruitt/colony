"""Acceptance test for spec 177 (the UI's theme in Deepglow): the `harness` step fails on a
shared piece of the UI that asks the master palette for a colour.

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

# A shared piece that asks the UI's colours: the palette is named only in comments.
ASKS_THE_UI = (
    "class_name UiBar\n"
    "extends Control\n"
    "## Never Palette.color(name).\n"
    "\n"
    "\n"
    "func _draw() -> void:\n"
    '\tdraw_rect(Rect2(), UiColours.colour(&"mid"))  # not Palette.color\n'
)
# One that asks the master palette, on lines 6 and 7; line 8 names another class.
ASKS_THE_PALETTE = (
    "class_name UiBar\n"
    "extends Control\n"
    "\n"
    "\n"
    "func _draw() -> void:\n"
    '\tdraw_rect(Rect2(), Palette.color(&"dusk"))\n'
    "\tvar all: PackedColorArray = Palette.all()\n"
    "\tvar mine: Color = MyPalette.color()\n"
)


class PaletteRule(TempTree):
    def test_a_shared_piece_that_asks_the_palette_fails(self) -> None:
        self.assertEqual(len(dev.UI_SHARED), 12, "the spec's twelve scripts")
        for script in dev.UI_SHARED:
            self.assertTrue((dev.ROOT / script).is_file(), f"{script} exists")
        self.write("game/ui/ui_bar.gd", ASKS_THE_UI)
        # Only the shared pieces are held to it.
        self.write("game/ui/windows/shop_window.gd", ASKS_THE_PALETTE)
        self.assertEqual(dev.rule_problems(self.root), [], "the UI's colours, and others' code")

        self.write("game/ui/ui_bar.gd", ASKS_THE_PALETTE)
        problems = dev.rule_problems(self.root)
        self.assertEqual(len(problems), 2, problems)
        self.assertIn("game/ui/ui_bar.gd:6:", problems[0])
        self.assertIn("UiColours.colour", problems[0], "it says what to ask instead")
        self.assertIn("game/ui/ui_bar.gd:7:", problems[1])

    def test_the_games_shared_pieces_pass(self) -> None:
        problems = [p for p in dev.rule_problems() if "master palette" in p]
        self.assertEqual(problems, [])
