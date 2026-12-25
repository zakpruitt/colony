"""Acceptance test for spec 329 (said one way), its rule about source text: under game/ only
UiFormat writes a time as digits, tried on a made-up tree.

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

# The digits on line 5.
BY_HAND = (
    "extends RefCounted\n"
    "\n"
    "\n"
    "static func left(minutes: int) -> String:\n"
    '\treturn "%d:%02d" % [minutes / 60, minutes % 60]\n'
)
ASKS = (
    "extends RefCounted\n"
    '## Never "%d:%02d".\n'
    "\n"
    "\n"
    "static func left(seconds: float) -> String:\n"
    "\treturn UiFormat.duration(seconds, true)\n"
)


class ATimeInDigits(TempTree):
    def test_only_the_one_home_writes_a_times_digits(self) -> None:
        self.write("game/ui/ui_format.gd", BY_HAND)
        self.write("game/hud/goals.gd", ASKS)
        # Only game/ is held to it.
        self.write("tools/godot/shot.gd", BY_HAND)
        self.assertEqual(dev.rule_problems(self.root), [], "UiFormat writes it, the rest ask it")

        for script, text in {
            "game/hud/journal.gd": BY_HAND,
            "game/ui/windows/camp/tile.gd": BY_HAND.replace("%d:%02d", "%d:%02d:%02d"),
        }.items():
            self.write(script, text)
            problems = dev.rule_problems(self.root)
            self.assertEqual(len(problems), 1, problems)
            self.assertIn(f"{script}:5:", problems[0])
            self.assertIn("UiFormat.duration", problems[0], "it says what to do instead")
            self.write(script, ASKS)


if __name__ == "__main__":
    unittest.main()
