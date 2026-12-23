"""Acceptance tests for spec 263 (any window size), requirement R8: the tools look at any size.

`python tools/dev.py shot` and `clip` take `--window=WIDTHxHEIGHT`. The commands are checked here,
without Godot; a real shot is in tools/tests/godot/test_263_real_shot_any_window.py.

Run: python -m unittest discover tools/tests   (the `art` check step runs it too)
"""

from __future__ import annotations

import contextlib
import io
import sys
import unittest
from pathlib import Path
from unittest import mock

TOOLS = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOOLS))

import dev  # noqa: E402


class ShotAnyWindow(unittest.TestCase):
    def setUp(self) -> None:
        godot = mock.patch.object(dev, "godot_binary", return_value="godot")
        godot.start()
        self.addCleanup(godot.stop)

    def command(self, kind: str, *options: str) -> list[str]:
        args = dev.build_parser().parse_args([kind, *options])
        return dev.shot_command(args, "out/x") if kind == "shot" else dev.clip_command(args, "out/x")

    def test_r8_it_asks_for_the_window(self) -> None:
        for kind in ("shot", "clip"):
            self.assertIn("--window=1600x900", self.command(kind, "--window=1600x900"), kind)
            self.assertIn("--window=1000x1000", self.command(kind, "--window=1000x1000"), kind)
        self.assertIn("--crop=0,0,1600,900", self.command("clip", "--window=1600x900"), "all of it")

    def test_r8_without_it_the_sizes_are_as_they_were(self) -> None:
        for kind in ("shot", "clip"):
            self.assertIn("--window=1280x720", self.command(kind), kind)
            self.assertIn("--window=1920x1080", self.command(kind, "--ui-room=960x540"), kind)

    def test_r8_one_or_the_other(self) -> None:
        for kind in ("shot", "clip"):
            for room in ("960x540", "1280x720"):
                with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
                    dev.build_parser().parse_args([kind, f"--ui-room={room}", "--window=1600x900"])

    def test_r8_a_size_the_game_cannot_have_is_refused(self) -> None:
        for bad in ("1600", "big", "639x360", "640x359"):
            with self.assertRaises(dev.StepFailed, msg=bad):
                self.command("shot", f"--window={bad}")

    def test_r4_the_room_is_the_whole_window(self) -> None:
        for window, room in (
            ((800, 450), (800, 450)),
            ((1600, 900), (1600, 900)),
            ((2560, 1080), (1280, 540)),
            ((3440, 1440), (1720, 720)),
            ((1000, 1000), (1000, 1000)),
        ):
            self.assertEqual(dev.ui_room_for(window), room, f"{window}")


if __name__ == "__main__":
    unittest.main()
