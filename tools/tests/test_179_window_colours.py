"""Acceptance test for spec 179 (the windows in Deepglow): the `harness` step fails on a
window's script, or one of what the windows show, that asks the master palette for a colour.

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

# A window's content that asks the UI's colours: the palette is named only in comments.
ASKS_THE_UI = (
    "class_name ShopWindow\n"
    "extends WindowContent\n"
    "## Never Palette.color(name).\n"
    "\n"
    "\n"
    "func _draw() -> void:\n"
    '\tdraw_rect(Rect2(), UiColours.colour(&"gold"))  # not Palette.color\n'
)
# One that asks the master palette, on line 6.
ASKS_THE_PALETTE = (
    "class_name ShopWindow\n"
    "extends WindowContent\n"
    "\n"
    "\n"
    "func _draw() -> void:\n"
    '\tdraw_rect(Rect2(), Palette.color(&"yellow"))\n'
)


class WindowPaletteRule(TempTree):
    def test_a_window_that_asks_the_palette_fails(self) -> None:
        for script in dev.UI_WINDOWS:
            self.assertTrue((dev.ROOT / script).is_file(), f"{script} exists")
        self.assertTrue((dev.ROOT / dev.UI_WINDOWS_FOLDER).is_dir(), "the windows' folder exists")
        self.write("game/ui/windows/shop_window.gd", ASKS_THE_UI)
        self.write("game/hud/journal.gd", ASKS_THE_UI)
        # The world's effects are not a window's.
        self.write("game/effects/combat_effects.gd", ASKS_THE_PALETTE)
        self.assertEqual(dev.rule_problems(self.root), [], "the UI's colours, and others' code")

        # Any script under the windows' folder, a new one too.
        self.write("game/ui/windows/shop_window.gd", ASKS_THE_PALETTE)
        self.write("game/ui/windows/a_new_window.gd", ASKS_THE_PALETTE)
        problems = sorted(dev.rule_problems(self.root))
        self.assertEqual(len(problems), 2, problems)
        self.assertIn("game/ui/windows/a_new_window.gd:6:", problems[0])
        self.assertIn("game/ui/windows/shop_window.gd:6:", problems[1])
        self.assertIn("in a window;", problems[1])
        self.assertIn("UiColours.colour", problems[1], "it says what to ask instead")

        # And each listed script outside it.
        self.write("game/ui/windows/shop_window.gd", ASKS_THE_UI)
        self.write("game/ui/windows/a_new_window.gd", ASKS_THE_UI)
        for script in dev.UI_WINDOWS:
            self.write(script, ASKS_THE_PALETTE)
            problems = dev.rule_problems(self.root)
            self.assertEqual(len(problems), 1, problems)
            self.assertIn(f"{script}:6:", problems[0])
            self.write(script, ASKS_THE_UI)

        # The folder's one shared piece is still named as one.
        self.write("game/ui/windows/window_text.gd", ASKS_THE_PALETTE)
        problems = dev.rule_problems(self.root)
        self.assertEqual(len(problems), 1, problems)
        self.assertIn("a shared piece of the UI", problems[0])

    def test_the_games_windows_pass(self) -> None:
        problems = [p for p in dev.rule_problems() if "in a window;" in p]
        self.assertEqual(problems, [])
